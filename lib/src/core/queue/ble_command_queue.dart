import 'dart:async';
import 'dart:collection';

import 'package:alloop_blue/src/config/priority_queue_config.dart';
import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/queue/ble_command.dart';
import 'package:alloop_blue/src/core/queue/command_priority.dart';
import 'package:alloop_blue/src/models/protocol/packet.dart';
import 'package:alloop_blue/src/utils/ble_logger.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 发送命令函数类型
typedef SendCommandFunction =
    Future<void> Function(List<int> data, {bool withoutResponse});

/// 队列命令项（内部使用）
class _QueuedCommand {
  final BleCommand command;
  final Completer<List<int>?> completer;
  final DateTime timestamp;

  _QueuedCommand(this.command)
    : completer = Completer<List<int>?>(),
      timestamp = DateTime.now();
}

/// 蓝牙命令队列管理器
///
/// 职责：
/// - 管理指令的排队、发送、重试和响应匹配
/// - 使用优先级队列确保关键命令优先执行
/// - 支持智能中断机制，提高响应性能
/// - 确保命令按优先级和顺序发送，支持重试机制
/// - 处理超时和错误情况
/// - 返回 Future 供调用者 await
class BleCommandQueue {
  /// 优先级队列配置
  final PriorityQueueConfig _config;

  /// 优先级队列映射
  final Map<CommandPriority, Queue<_QueuedCommand>> _priorityQueues = {};

  /// 当前命令的响应等待器
  Completer<List<int>?>? _responseCompleter;

  /// 是否正在发送中
  bool _running = false;

  /// 当前正在处理的命令
  _QueuedCommand? _currentItem;

  /// 下一个命令的延时定时器
  Timer? _nextTimer;

  /// 等待中断的命令（高优先级命令等待中断当前命令）
  _QueuedCommand? _pendingInterruptCommand;

  /// 发送命令函数（由外部注入）
  SendCommandFunction? _sendFunction;

  /// 日志标签
  static const String _tag = 'BleCommandQueue';

  /// 统计信息
  final Map<CommandPriority, int> _commandCounts = {};
  int _totalCommandsProcessed = 0;
  int _totalInterruptions = 0;

  // ==================== 构造函数 ====================

  /// 创建命令队列
  ///
  /// [config] 优先级队列配置，为 null 时使用默认配置
  BleCommandQueue({PriorityQueueConfig? config})
    : _config = config ?? const PriorityQueueConfig.defaultConfig() {
    // 初始化优先级队列
    for (final priority in CommandPriority.values) {
      _priorityQueues[priority] = Queue<_QueuedCommand>();
      _commandCounts[priority] = 0;
    }
  }

  // ==================== 公开属性 ====================

  /// 是否正在运行
  bool get isRunning => _running;

  /// 当前命令
  BleCommand? get currentCommand => _currentItem?.command;

  /// 队列总长度（包括所有优先级）
  int get length =>
      _priorityQueues.values.fold(0, (total, queue) => total + queue.length);

  /// 队列是否为空
  bool get isEmpty => length == 0;

  /// 获取指定优先级的队列长度
  int getLength(CommandPriority priority) {
    return _priorityQueues[priority]?.length ?? 0;
  }

  /// 是否启用中断机制
  bool get isInterruptEnabled => _config.enableInterrupt;

  /// 获取队列统计信息
  Map<String, dynamic> get statistics {
    final Map<String, dynamic> stats = {
      'totalProcessed': _totalCommandsProcessed,
      'totalInterruptions': _totalInterruptions,
      'interruptEnabled': _config.enableInterrupt,
      'currentCommand': _currentItem?.command.toString(),
    };

    stats['priorityQueues'] = {};
    for (final priority in CommandPriority.values) {
      stats['priorityQueues'][priority.name] = {
        'length': _priorityQueues[priority]?.length ?? 0,
        'processed': _commandCounts[priority] ?? 0,
      };
    }

    return stats;
  }

  // ==================== 初始化 ====================

  /// 设置发送函数
  void setSendFunction(SendCommandFunction sendFunction) {
    _sendFunction = sendFunction;
  }

  // ==================== 发送命令 ====================

  /// 发送命令并等待响应
  ///
  /// [command] 命令对象
  ///
  /// 返回响应数据（原始字节），如果命令不需要响应则返回 null
  ///
  /// 抛出 [BleCommandError] 如果发送失败或超时
  Future<List<int>?> send(BleCommand command) {
    // 检查队列是否已满
    if (_config.isQueueFull(length)) {
      _log('Queue is full, discarding command: ${command.hexFrameType}');
      return Future.error(BleCommandError.timeout('Queue is full'));
    }

    // 如果开启了相同指令丢弃，检查队列中是否已存在相同指令
    if (command.sameDiscard && _hasSameCommand(command)) {
      _log('Discard duplicate command: ${command.hexFrameType}');
      return Future.value(null);
    }

    // 创建队列项
    final item = _QueuedCommand(command);

    // 添加到优先级队列
    _priorityQueues[command.priority]!.addLast(item);
    _log(
      'Command added to priority queue: ${command.hexFrameType}, '
      'priority: ${command.priority.name}, '
      'queue length: ${_priorityQueues[command.priority]!.length}',
    );

    // 更新统计信息
    _commandCounts[command.priority] =
        (_commandCounts[command.priority] ?? 0) + 1;

    // 检查是否需要中断当前命令
    if (_config.enableInterrupt && _shouldInterruptCurrentCommand(command)) {
      _handleInterruptRequest(item);
    } else {
      // 触发队列处理
      _processNext();
    }

    // 返回 Future 供调用者 await
    return item.completer.future;
  }

  /// 检查队列中是否已存在相同类型的命令
  bool _hasSameCommand(BleCommand command) {
    // 检查所有优先级队列
    for (final queue in _priorityQueues.values) {
      for (final item in queue) {
        if (item.command.frameType == command.frameType) {
          return true;
        }
      }
    }
    return false;
  }

  /// 判断是否应该中断当前命令
  bool _shouldInterruptCurrentCommand(BleCommand newCommand) {
    // 只有启用中断且新命令为 critical 优先级时才考虑中断
    if (!_config.enableInterrupt || !newCommand.isCritical) {
      return false;
    }

    final current = _currentItem?.command;
    if (current == null) {
      return false;
    }

    // 只有可中断的命令才能被中断
    return current.isInterruptibleCommand;
  }

  /// 处理中断请求
  void _handleInterruptRequest(_QueuedCommand interruptCommand) {
    final current = _currentItem;
    if (current == null) {
      // 当前没有命令在执行，直接处理
      _processNext();
      return;
    }

    _log(
      'Critical command interrupt requested: ${interruptCommand.command.hexFrameType} '
      'interrupting ${current.command.hexFrameType}',
    );

    // 设置等待中断的命令
    _pendingInterruptCommand = interruptCommand;

    // 如果当前命令支持快速中断，立即中断
    if (current.command.isQuickCmd) {
      _interruptCurrentCommand();
    } else {
      // 等待当前命令自然完成或超时
      Timer(_config.maxInterruptDelay, () {
        if (_pendingInterruptCommand != null) {
          _interruptCurrentCommand();
        }
      });
    }
  }

  /// 立即中断当前命令
  void _interruptCurrentCommand() {
    final current = _currentItem;
    final pending = _pendingInterruptCommand;

    if (current != null && pending != null) {
      _log('Interrupting current command: ${current.command.hexFrameType}');

      // 完成当前命令（带中断标记）
      _finishWithError(
        current,
        BleCommandError.timeout(
          'Command interrupted by higher priority command',
        ),
      );

      // 清理等待中断的命令
      _pendingInterruptCommand = null;
      _totalInterruptions++;

      // 立即处理高优先级命令
      _running = false;
      _processNext();
    }
  }

  // ==================== 队列处理 ====================

  /// 处理下一个命令
  Future<void> _processNext() async {
    if (_running) return;

    _QueuedCommand? item;

    // 优先级队列模式：按优先级顺序查找命令
    item = _getNextPriorityCommand();
    if (item == null) return;

    final cmd = item.command;
    _running = true;
    _currentItem = item;

    // 检查重试次数（在递增之前检查）
    if (cmd.retryCount > cmd.maxRetryCount) {
      _log('Command exceeded max retry count: ${cmd.hexFrameType}');
      _finishWithError(
        item,
        BleCommandError.timeout('Exceeded max retry count'),
      );
      return;
    }

    cmd.retryCount++;

    _log(
      'Processing command: ${cmd.hexFrameType}, '
      'priority: ${cmd.priority.name}, '
      'retry: ${cmd.retryCount}/${cmd.maxRetryCount}',
    );

    // 处理命令
    await _processCommand(item);
  }

  /// 从优先级队列中获取下一个命令
  _QueuedCommand? _getNextPriorityCommand() {
    // 按优先级顺序查找队列（critical -> high -> normal -> low -> background）
    for (final priority in CommandPriority.values) {
      final queue = _priorityQueues[priority]!;
      if (queue.isNotEmpty) {
        return queue.removeFirst();
      }
    }
    return null;
  }

  /// 处理单个命令
  Future<void> _processCommand(_QueuedCommand item) async {
    final cmd = item.command;
    _responseCompleter = Completer<List<int>?>();

    try {
      // 发送命令并等待响应
      final response = await _sendAndWaitResponse(cmd).timeout(
        Duration(milliseconds: cmd.timeoutMs),
        onTimeout: () {
          throw BleCommandError.timeout('Command timeout: ${cmd.hexFrameType}');
        },
      );

      // 发送成功
      _finishWithSuccess(item, response);
    } on BleCommandError catch (e) {
      _handleError(item, e);
    } catch (e) {
      _handleError(item, BleCommandError.unhoped(e.toString()));
    }
  }

  /// 发送命令并等待响应
  Future<List<int>?> _sendAndWaitResponse(BleCommand cmd) async {
    if (_sendFunction == null) {
      throw BleCommandError.unhoped('Send function not set');
    }

    // 组装数据帧
    List<int> data;
    if (cmd.onlyContent) {
      data = [...cmd.content];
    } else {
      final packet = AlloopPacket(type: cmd.frameType, content: cmd.content);
      data = packet.toBytes();
    }

    _log('Sending data: ${ByteUtils.bytesToHex(data)}');

    // 写入蓝牙特征
    await _sendFunction!(data, withoutResponse: cmd.withoutResponse);

    if (cmd.isWaitForResponse) {
      // 需要等待响应的指令
      return _responseCompleter?.future;
    } else {
      // 不需要等待响应的指令
      return null;
    }
  }

  /// 处理错误
  void _handleError(_QueuedCommand item, BleCommandError error) {
    final cmd = item.command;
    _log('Command failed: ${cmd.hexFrameType}, error: $error');

    _cancelNextTimer();

    // 检查是否还能重试
    if (cmd.retryCount >= cmd.maxRetryCount) {
      // 重试次数用尽，完成并返回错误
      _finishWithError(item, error);
    } else {
      // 延时后重试
      _nextTimer = Timer(Duration(milliseconds: cmd.intervalMs), () {
        _running = false;
        _processNext();
      });
    }
  }

  /// 成功完成命令
  void _finishWithSuccess(_QueuedCommand item, List<int>? response) {
    final cmd = item.command;
    _log(
      'Command success: ${cmd.hexFrameType}, priority: ${cmd.priority.name}',
    );

    _cancelNextTimer();
    _removeCurrentItem();

    // 更新统计信息
    _totalCommandsProcessed++;

    // 完成 Future
    if (!item.completer.isCompleted) {
      item.completer.complete(response);
    }

    // 处理下一个命令
    _scheduleNext(cmd);
  }

  /// 错误完成命令
  void _finishWithError(_QueuedCommand item, BleCommandError error) {
    final cmd = item.command;
    _log(
      'Command error: ${cmd.hexFrameType}, priority: ${cmd.priority.name}, error: $error',
    );

    _cancelNextTimer();
    _removeCurrentItem();

    // 更新统计信息
    _totalCommandsProcessed++;

    // 完成 Future（带错误）
    if (!item.completer.isCompleted) {
      item.completer.completeError(error);
    }

    // 处理下一个命令
    _running = false;
    _processNext();
  }

  /// 移除当前正在处理的命令项
  void _removeCurrentItem() {
    _currentItem = null;
    _responseCompleter = null;
  }

  /// 调度处理下一个命令
  void _scheduleNext(BleCommand cmd) {
    if (cmd.isWaitForResponse) {
      // 有响应的指令，立即处理下一个
      _running = false;
      _processNext();
    } else {
      // 无响应的指令，检查是否为快速指令
      _QueuedCommand? next;

      // 优先级队列模式：检查下一个命令
      next = _peekNextPriorityCommand();

      if (next == null || next.command.isQuickCmd) {
        _running = false;
        _processNext();
      } else {
        // 非快速指令，延时后发送
        _nextTimer = Timer(Duration(milliseconds: cmd.intervalMs), () {
          _running = false;
          _processNext();
        });
      }
    }
  }

  /// 查看下一个优先级命令（不移除）
  _QueuedCommand? _peekNextPriorityCommand() {
    for (final priority in CommandPriority.values) {
      final queue = _priorityQueues[priority]!;
      if (queue.isNotEmpty) {
        return queue.first;
      }
    }
    return null;
  }

  // ==================== 响应处理 ====================

  /// 收到响应数据
  ///
  /// 由 AlloopProtocolHandler 在收到通知时调用
  void onResponseReceived(List<int> event) {
    if (_currentItem == null || event.length < 2) return;

    final responseType = event[0];

    // 过滤实时数据
    if (_isRealTimeData(responseType)) return;

    final cmd = _currentItem!.command;

    // 匹配响应帧类型
    if (responseType == cmd.responseFrameType) {
      _log('Response received for: ${cmd.hexFrameType}');
      _completeResponse([...event]);
    } else {
      _log(
        'Response mismatch: got0x${responseType.toRadixString(16)}, expected ${cmd.responseFrameType?.toRadixString(16)}',
      );
    }
  }

  /// 检查是否为实时数据
  bool _isRealTimeData(int responseType) {
    return responseType == AlloopCommand.realTimePpgDataSync ||
        responseType == AlloopCommand.realTimeAccDataSync ||
        responseType == AlloopCommand.realTimeMeasurementSync;
  }

  /// 完成响应等待
  void _completeResponse(List<int>? event) {
    if (_responseCompleter != null && !_responseCompleter!.isCompleted) {
      _responseCompleter!.complete(event);
    }
  }

  // ==================== 辅助方法 ====================

  /// 移除队列第一个命令

  /// 取消延时定时器
  void _cancelNextTimer() {
    _nextTimer?.cancel();
    _nextTimer = null;
  }

  /// 日志输出
  void _log(String message) {
    BleLogger.d(_tag, message);
  }

  // ==================== 取消与清理 ====================

  /// 取消所有命令
  ///
  /// 断开连接时调用，所有等待中的 Future 会收到错误
  void cancel() {
    final queueLength = length;
    _log('Cancelling all commands, queue length: $queueLength');

    // 完成所有等待中的 Future（带取消错误）
    final error = BleCommandError.disconnect('Queue cancelled');
    if (_currentItem != null && !_currentItem!.completer.isCompleted) {
      _currentItem!.completer.completeError(error);
    }

    // 取消所有优先级队列中的命令
    for (final queue in _priorityQueues.values) {
      for (final item in queue) {
        if (!item.completer.isCompleted) {
          item.completer.completeError(error);
        }
      }
      queue.clear();
    }

    _cancelNextTimer();
    _completeResponse(null);
    _responseCompleter = null;
    _currentItem = null;
    _pendingInterruptCommand = null;
    _running = false;
  }

  /// 释放资源
  void dispose() {
    cancel();
    _sendFunction = null;
  }
}

/// Queue 扩展
extension QueueExtension<T> on Queue<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
