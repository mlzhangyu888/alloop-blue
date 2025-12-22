import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/core/queue/command_priority.dart';
import 'package:alloop_blue/src/models/protocol/packet.dart';
import 'package:alloop_blue/src/models/protocol/raw_response.dart';
import 'package:alloop_blue/src/utils/ble_logger.dart';

/// 业务管理器基类
///
/// 提供所有业务管理器共享的基础功能，包括：
/// - 依赖注入（AlloopProtocolHandler）
/// - 通用命令发送方法
/// - 日志记录
/// - 资源释放接口
///
/// 所有业务管理器应继承此类，避免重复代码。
///
/// ## 使用示例
///
/// ```dart
/// class MyManager extends BaseBusinessManager {
///   MyManager(AlloopProtocolHandler protocolHandler)
///       : super(protocolHandler, 'MyManager');
///
///   Future<void> doSomething(String deviceId) async {
///     final response = await sendCommand(
///       deviceId,
///       AlloopCommand.someCommand,
///       content: [0x01, 0x02],
///       expectedResponseType: AlloopCommand.someCommandResponse,
///     );
///
///     // 处理响应...
///   }
/// }
/// ```
abstract class BaseBusinessManager {
  /// 协议处理器（用于发送命令和监听响应）
  final AlloopProtocolHandler protocolHandler;

  /// 日志标签（子类名称）
  final String _tag;

  /// 构造函数
  ///
  /// [protocolHandler] 协议处理器实例
  /// [tag] 日志标签，通常是子类的类名
  BaseBusinessManager(this.protocolHandler, this._tag);

  // ==================== 通用命令发送 ====================

  /// 发送命令并等待响应
  ///
  /// 自动处理以下逻辑：
  /// - 数据包构建
  /// - 超时设置
  /// - 响应类型验证
  /// - 异常处理和日志记录
  ///
  /// [deviceId] 设备 ID
  /// [commandType] 命令类型（如 AlloopCommand.authorization）
  /// [content] 命令内容（可选）
  /// [timeout] 超时时间，默认 5 秒
  /// [expectedResponseType] 期望的响应类型，如果指定则自动验证
  ///
  /// 返回 [RawResponse] 响应对象
  ///
  /// 抛出异常：
  /// - [AlloopProtocolException] 响应类型不匹配
  /// - [BleCommandError] 命令执行错误（超时、断开等）
  ///
  /// 使用示例：
  /// ```dart
  /// final response = await sendCommand(
  ///   deviceId,
  ///   AlloopCommand.deviceStatusRequest,
  ///   expectedResponseType: AlloopCommand.deviceStatusResponse,
  /// );
  /// ```
  Future<RawResponse> sendCommand(
    String deviceId,
    int commandType, {
    List<int> content = const [0x00],
    Duration timeout = const Duration(seconds: 5),
    int? expectedResponseType,
    CommandPriority? priority,
    bool? interruptible,
  }) async {
    try {
      _log(
        'Sending command 0x${commandType.toRadixString(16).padLeft(2, '0')} '
        'to device: $deviceId',
      );

      // 构建数据包
      final packet = AlloopPacket(type: commandType, content: content);

      // 发送命令并等待响应
      final response = await protocolHandler.sendCommand(
        deviceId,
        packet,
        timeout: timeout,
        priority: priority,
        interruptible: interruptible,
      );

      // 验证响应类型（如果指定）
      if (expectedResponseType != null &&
          response.type != expectedResponseType) {
        throw AlloopProtocolException(
          'Unexpected response type: '
          'expected 0x${expectedResponseType.toRadixString(16).padLeft(2, '0')}, '
          'got 0x${response.type.toRadixString(16).padLeft(2, '0')}',
          commandType: commandType,
        );
      }

      _log(
        'Command 0x${commandType.toRadixString(16).padLeft(2, '0')} '
        'completed successfully',
      );

      return response;
    } catch (e) {
      _log(
        'Command 0x${commandType.toRadixString(16).padLeft(2, '0')} failed: $e',
      );
      rethrow;
    }
  }

  /// 发送命令，无需等待响应
  ///
  /// 用于发送无需响应的命令（如应答包、通知包等）。
  /// 使用 fire-and-forget 模式，发送后立即返回，不等待设备响应。
  ///
  /// [deviceId] 设备 ID
  /// [commandType] 命令类型
  /// [content] 命令内容（可选）
  ///
  /// 发送失败仅记录日志，不抛出异常。
  ///
  /// 使用示例：
  /// ```dart
  /// // 发送应答包
  /// await sendCommandNoResponse(
  ///   deviceId,
  ///   AlloopCommand.deviceStatusSyncConfirm,
  ///   content: [0x00],
  /// );
  /// ```
  Future<void> sendCommandNoResponse(
    String deviceId,
    int commandType, {
    List<int>? content,
  }) async {
    try {
      _log(
        'Sending command (no response) '
        '0x${commandType.toRadixString(16).padLeft(2, '0')} '
        'to device: $deviceId',
      );

      final packet = AlloopPacket(type: commandType, content: content ?? []);

      await protocolHandler.sendCommandNoResponse(deviceId, packet);

      _log('Command 0x${commandType.toRadixString(16).padLeft(2, '0')} sent');
    } catch (e) {
      _log(
        'Failed to send command '
        '0x${commandType.toRadixString(16).padLeft(2, '0')}: $e',
      );
    }
  }

  // ==================== 日志 ====================

  /// 记录日志
  ///
  /// [message] 日志消息
  void log(String message) {
    _log(message);
  }

  /// 内部日志方法
  void _log(String message) {
    BleLogger.i(_tag, message);
  }

  // ==================== 资源释放 ====================

  /// 释放资源
  ///
  /// 子类可重写此方法以释放自己的资源（如流控制器、订阅等）。
  /// 释放资源时应调用 `super.dispose()` 以确保基类资源也被释放。
  ///
  /// 使用示例：
  /// ```dart
  /// @override
  /// Future<void> dispose() async {
  ///   await _streamManager.dispose();
  ///   super.dispose();
  /// }
  /// ```
  void dispose() {
    _log('Disposing resources');
  }
}
