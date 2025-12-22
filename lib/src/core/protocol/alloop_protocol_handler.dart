import 'dart:async';

import 'package:alloop_blue/src/core/queue/ble_command.dart';
import 'package:alloop_blue/src/core/queue/ble_command_queue.dart';
import 'package:alloop_blue/src/core/queue/command_priority.dart';
import 'package:alloop_blue/src/models/protocol/packet.dart';
import 'package:alloop_blue/src/models/protocol/raw_response.dart';

import '../../../alloop_blue.dart';

/// Alloop 协议处理器
///
/// 职责：
/// - 协议数据包的编解码
/// - 发送指令并等待响应（优先级队列模式）
/// - 管理通知数据流
/// - 响应与通知的分发
///
/// 支持优先级队列模式发送指令，支持：
/// - 命令优先级：critical/high/normal/low/background
/// - 智能中断：critical 命令可中断 low/background 命令
/// - 命令排队：同优先级内按顺序执行
/// - 自动重试：超时或失败时自动重试
/// - 间隔控制：命令之间自动添加间隔
class AlloopProtocolHandler {
  final BleAdapter _adapter;
  final AlloopBlueConfig _config;

  /// 优先级队列配置
  final PriorityQueueConfig? _priorityQueueConfig;

  /// 设备通知订阅 (deviceId -> StreamSubscription)
  final Map<String, StreamSubscription<List<int>>> _notificationSubscriptions =
      {};

  /// 通知数据控制器 (deviceId -> StreamController)
  ///
  /// 用于分发设备主动上报的数据
  final Map<String, StreamController<RawResponse>> _notificationControllers =
      {};

  /// 命令队列 (deviceId -> BleCommandQueue)
  ///
  /// 每个设备一个独立的命令队列
  final Map<String, BleCommandQueue> _commandQueues = {};

  AlloopProtocolHandler(this._adapter, this._config)
    : _priorityQueueConfig = _config.priorityQueueConfig;

  // ==================== 初始化与订阅 ====================

  /// 初始化设备通知监听
  ///
  /// 在设备连接成功后必须调用此方法，订阅设备的通知特征值
  Future<void> initDeviceNotifications(String deviceId) async {
    // 如果已经订阅，先取消
    if (_notificationSubscriptions.containsKey(deviceId)) {
      await _notificationSubscriptions[deviceId]?.cancel();
      _notificationSubscriptions.remove(deviceId);
    }

    // 创建通知数据控制器
    _notificationControllers[deviceId] =
        StreamController<RawResponse>.broadcast();

    // 创建命令队列
    _initCommandQueue(deviceId);

    try {
      // 订阅通知特征值
      final notificationStream = _adapter.subscribeToCharacteristic(
        deviceId,
        AlloopUuids.ringService,
        AlloopUuids.notifyCharacteristic,
      );

      // 监听通知数据
      _notificationSubscriptions[deviceId] = notificationStream.listen(
        (bytes) {
          _handleReceivedData(deviceId, bytes);
        },
        onError: (error) {
          // 处理订阅错误
          _log('Notification subscription error for device $deviceId: $error');
        },
      );
    } catch (e) {
      throw AlloopProtocolException(
        'Failed to init device notifications: $e',
        originalError: e,
      );
    }
  }

  /// 初始化设备的命令队列
  void _initCommandQueue(String deviceId) {
    // 如果已存在，先清理
    _commandQueues[deviceId]?.dispose();

    // 创建新的命令队列（支持优先级配置）
    final queue = BleCommandQueue(config: _priorityQueueConfig);

    // 设置发送函数
    queue.setSendFunction((data, {withoutResponse = false}) async {
      await _adapter.writeCharacteristic(
        deviceId,
        AlloopUuids.ringService,
        AlloopUuids.writeCharacteristic,
        data,
        withoutResponse: withoutResponse,
      );
    });

    _commandQueues[deviceId] = queue;
  }

  /// 取消设备通知监听
  Future<void> cancelDeviceNotifications(String deviceId) async {
    await _notificationSubscriptions[deviceId]?.cancel();
    _notificationSubscriptions.remove(deviceId);

    await _notificationControllers[deviceId]?.close();
    _notificationControllers.remove(deviceId);

    // 清理命令队列
    _commandQueues[deviceId]?.cancel();
    _commandQueues[deviceId]?.dispose();
    _commandQueues.remove(deviceId);
  }

  // ==================== 发送指令 ====================

  /// 发送指令并等待响应
  ///
  /// 使用队列模式发送，支持：
  /// - 命令排队：多个命令按顺序执行
  /// - 自动重试：超时或失败时自动重试
  /// - 间隔控制：命令之间自动添加间隔
  ///
  /// [deviceId] 设备 ID
  /// [packet] 协议数据包
  /// [timeout] 超时时间，如果不提供则使用配置的默认值
  /// [maxRetry] 最大重试次数，默认 3
  ///
  /// 返回设备响应
  ///
  /// 抛出异常：
  /// - [BleCommandError] 命令执行错误（超时、断开等）
  /// - [AlloopProtocolException] 协议错误
  Future<RawResponse> sendCommand(
    String deviceId,
    AlloopPacket packet, {
    Duration? timeout,
    int maxRetry = 3,
    CommandPriority? priority,
    bool? interruptible,
  }) async {
    // 使用配置的命令超时作为默认值
    final effectiveTimeout = timeout ?? _config.commandTimeout;
    final queue = _commandQueues[deviceId];
    if (queue == null) {
      throw AlloopProtocolException(
        'Command queue not initialized for device: $deviceId. '
        'Please ensure initDeviceNotifications is called first.',
      );
    }

    _log('Sending command: 0x${packet.type.toRadixString(16)}');

    try {
      // 创建命令
      final command = BleCommand(
        frameType: packet.type,
        content: packet.content,
        maxRetryCount: maxRetry,
        timeoutMs: effectiveTimeout.inMilliseconds,
        priority: priority ?? _getCommandPriority(packet.type),
        interruptible: interruptible ?? _isCommandInterruptible(packet.type),
      );

      // 发送命令并等待响应
      final responseBytes = await queue.send(command);

      // 解析响应
      if (responseBytes == null || responseBytes.isEmpty) {
        // 无响应的命令（如某些控制命令）
        return RawResponse(
          type: AlloopCommand.getResponseCommand(packet.type),
          content: [],
          timestamp: DateTime.now(),
        );
      }

      // 解析响应数据包
      final responsePacket = AlloopPacket.fromBytes(responseBytes);
      if (responsePacket == null) {
        throw AlloopProtocolException(
          'Invalid response packet for command: 0x${packet.type.toRadixString(16)}',
          commandType: packet.type,
        );
      }

      return RawResponse.fromPacket(responsePacket);
    } on BleCommandError catch (e) {
      throw AlloopProtocolException(
        'Command failed: ${e.message}',
        commandType: packet.type,
        originalError: e,
      );
    }
  }

  /// 发送指令（不等待响应）
  ///
  /// 用于发送无需响应的指令，如心跳等
  ///
  /// [deviceId] 设备 ID
  /// [packet] 协议数据包
  Future<void> sendCommandNoResponse(
    String deviceId,
    AlloopPacket packet,
  ) async {
    final queue = _commandQueues[deviceId];
    if (queue == null) {
      throw AlloopProtocolException(
        'Command queue not initialized for device: $deviceId',
      );
    }

    _log('Sending command (no response): 0x${packet.type.toRadixString(16)}');

    try {
      // 创建不等待协议响应的命令
      // 注意：withoutResponse: false 表示需要 BLE 层写入确认，但不等待协议层响应
      final command = BleCommand(
        frameType: packet.type,
        content: packet.content,
        maxRetryCount: 0,
        timeoutMs: 1000,
        priority: _getCommandPriority(packet.type),
        interruptible: _isCommandInterruptible(packet.type),
      );

      await queue.send(command);
    } on BleCommandError catch (e) {
      throw AlloopProtocolException(
        'Command failed: ${e.message}',
        commandType: packet.type,
        originalError: e,
      );
    }
  }

  /// 发送通用应答包
  ///
  /// 当设备主动上报数据（如状态同步、事件同步、历史数据等）时，
  /// APP 需要发送应答包告知设备已收到数据。
  ///
  /// ## 应答机制说明
  ///
  /// 根据 Alloop 协议规范，设备主动上报数据时，APP 应发送应答包（ACK）：
  /// - 设备状态同步（0x10）→ 应答（0x90）
  /// - 事件状态同步（0x11）→ 应答（0x91）
  /// - 历史数据同步（0x40/0x41/0x43）→ 应答（0xC0/0xC1/0xC3）
  ///
  /// ## 重要特性
  ///
  /// - **Fire-and-forget**: 不等待设备响应，避免阻塞主流程
  /// - **容错性**: 发送失败仅记录日志，不抛出异常
  /// - **默认内容**: 应答内容默认为 `[0x00]`，表示成功接收
  ///
  /// [deviceId] 设备 ID
  /// [ackCommandType] 应答命令类型（如 0x90, 0x91, 0xC0 等）
  /// [content] 应答内容，默认 `[0x00]` 表示成功
  ///
  /// 使用示例：
  /// ```dart
  /// // 设备状态同步应答
  /// await protocolHandler.sendAck(deviceId, AlloopCommand.deviceStatusSyncConfirm);
  ///
  /// // 事件状态同步应答
  /// await protocolHandler.sendAck(deviceId, AlloopCommand.eventStatusSyncConfirm);
  ///
  /// // 历史数据同步应答（自定义内容）
  /// await protocolHandler.sendAck(
  ///   deviceId,
  ///   AlloopCommand.historyMeasurementsSyncConfirm,
  ///   content: [0x00], // 自定义应答内容
  /// );
  /// ```
  Future<void> sendAck(
    String deviceId,
    int ackCommandType, {
    List<int>? content,
  }) async {
    try {
      final packet = AlloopPacket(
        type: ackCommandType,
        content: content ?? [0x00],
      );

      await sendCommandNoResponse(deviceId, packet);

      _log('ACK sent: 0x${ackCommandType.toRadixString(16).padLeft(2, '0')}');
    } catch (e) {
      _log(
        'Failed to send ACK 0x${ackCommandType.toRadixString(16).padLeft(2, '0')}: $e',
      );
    }
  }

  // ==================== 接收数据处理 ====================

  /// 处理接收到的数据
  ///
  /// 从设备接收到通知数据后，进行解码和分发
  void _handleReceivedData(String deviceId, List<int> bytes) {
    try {
      // 调试日志：显示原始接收数据
      _log(
        'Received raw data: ${bytes.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(' ')} (${bytes.length} bytes)',
      );

      // 1. 解码数据包
      final packet = AlloopPacket.fromBytes(bytes);
      if (packet == null) {
        // BCC 校验失败 - 显示详细信息
        if (bytes.isNotEmpty) {
          final content = bytes.sublist(0, bytes.length - 1);
          final receivedBcc = bytes.last;
          int calculatedBcc = 0x00;
          for (final b in content) {
            calculatedBcc ^= b;
          }
          _log('BCC check failed for device $deviceId:');
          _log(
            '  Received BCC: 0x${receivedBcc.toRadixString(16).padLeft(2, '0')}',
          );
          _log(
            '  Calculated BCC: 0x${calculatedBcc.toRadixString(16).padLeft(2, '0')}',
          );
          _log(
            '  Raw data: ${bytes.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(' ')}',
          );
        }
        return;
      }

      _log(
        'Received packet: type=0x${packet.type.toRadixString(16)}, content=${packet.content.length} bytes',
      );

      // 2. 通知命令队列（用于响应匹配）
      _commandQueues[deviceId]?.onResponseReceived(bytes);

      // 3. 判断是响应还是主动上报
      if (AlloopCommand.isResponseCommand(packet.type)) {
        // 响应指令：已由命令队列处理
        _log('Response command received: 0x${packet.type.toRadixString(16)}');
      } else {
        // 主动上报：分发到通知流
        final response = RawResponse.fromPacket(packet);
        _notificationControllers[deviceId]?.add(response);
      }
    } catch (e) {
      _log('Failed to handle received data for device $deviceId: $e');
    }
  }

  // ==================== 监听设备通知 ====================

  /// 监听设备的通知数据流
  ///
  /// 返回设备主动上报的数据流（不包含命令响应）
  ///
  /// 使用示例：
  /// ```dart
  /// handler.listenToDevice(deviceId).listen((response) {
  ///   if (response.type == AlloopCommand.realTimePpgDataSync) {
  ///     // 处理实时 PPG 数据
  ///   }
  /// });
  /// ```
  Stream<RawResponse> listenToDevice(String deviceId) {
    if (!_notificationControllers.containsKey(deviceId)) {
      return const Stream.empty();
    }
    return _notificationControllers[deviceId]!.stream;
  }

  /// 监听特定类型的通知
  ///
  /// [deviceId] 设备 ID
  /// [commandType] 命令类型
  ///
  /// 返回过滤后的数据流
  ///
  /// 使用示例：
  /// ```dart
  /// handler.listenToCommandType(deviceId, AlloopCommand.deviceStatusSync)
  ///   .listen((response) {
  ///     // 处理设备状态同步
  ///   });
  /// ```
  Stream<RawResponse> listenToCommandType(String deviceId, int commandType) {
    return listenToDevice(
      deviceId,
    ).where((response) => response.type == commandType);
  }

  // ==================== 资源释放 ====================

  /// 释放所有资源
  Future<void> dispose() async {
    // 取消所有通知订阅
    for (final subscription in _notificationSubscriptions.values) {
      await subscription.cancel();
    }
    _notificationSubscriptions.clear();

    // 关闭所有通知控制器
    for (final controller in _notificationControllers.values) {
      await controller.close();
    }
    _notificationControllers.clear();

    // 清理所有命令队列
    for (final queue in _commandQueues.values) {
      queue.dispose();
    }
    _commandQueues.clear();
  }

  /// 释放特定设备的资源
  Future<void> disposeDevice(String deviceId) async {
    await cancelDeviceNotifications(deviceId);
  }

  // ==================== 辅助方法 ====================

  static const String _tag = 'ProtocolHandler';

  /// 根据命令类型获取优先级
  CommandPriority _getCommandPriority(int commandType) {
    // Critical 优先级 - 系统关键操作
    switch (commandType) {
      case AlloopCommand.authorization:
      case AlloopCommand.systemControl:
      case AlloopCommand.otaUpgradeRequest:
        return CommandPriority.critical;
    }

    // High 优先级 - 用户主动操作和重要业务
    switch (commandType) {
      case AlloopCommand.userBinding:
      case AlloopCommand.workModeSet:
      case AlloopCommand.parameterRequest:
      case AlloopCommand.parameterSet:
      case AlloopCommand.deviceStatusRequest:
      case AlloopCommand.startMeasurement: // 测量命令
        return CommandPriority.high;
    }

    // Normal 优先级 - 默认配置操作
    switch (commandType) {
      case AlloopCommand.historyMeasurementsSync:
      case AlloopCommand.historySportsRecordsSync:
      case AlloopCommand.historyActivitiesSync:
      case AlloopCommand.historyActivitiesV2Sync:
        return CommandPriority.normal;
    }

    // Low 优先级 - 数据确认和响应
    switch (commandType) {
      case AlloopCommand.realTimePpgDataSyncConfirm: // 0x92
      case AlloopCommand.realTimeAccDataSyncConfirm: // 0x93
      case AlloopCommand.realTimeGyroDataSyncConfirm: // 0x94
      case AlloopCommand.realTimeMeasurementSyncConfirm: // 0x95
      case AlloopCommand.historyMeasurementsSyncResponse: // 0xC0
      case AlloopCommand.historySportsRecordsSyncResponse: // 0xC1
      case AlloopCommand.historyActivitiesSyncResponse: // 0xC3
      case AlloopCommand.historyActivitiesV2SyncConfirm: // 0xC7
        return CommandPriority.low;
    }

    // Background 优先级 - 工厂测试和调试
    switch (commandType) {
      case FactoryTestCommands.exitFactoryMode:
      case FactoryTestCommands.enterShippingMode:
      case FactoryTestCommands.ppgTest:
      case FactoryTestCommands.accelerometerTest:
      case FactoryTestCommands.gyroscopeTest:
      case FactoryTestCommands.batteryTest:
      case FactoryTestCommands.ledTest:
      case FactoryTestCommands.burnCode:
      case FactoryTestCommands.verifyCode:
      case FactoryTestCommands.temperatureTest:
      case FactoryTestCommands.bluetoothCarrierTest:
      case FactoryTestCommands.chargeDischargeTest:
      case FactoryTestCommands.quaternionTest:
      case FactoryTestCommands.deviceStatusSet:
        return CommandPriority.background;
    }

    // 默认为普通优先级
    return CommandPriority.normal;
  }

  /// 判断命令是否可被中断
  bool _isCommandInterruptible(int commandType) {
    // 不可中断的命令（关键业务流程）
    const nonInterruptibleCommands = {
      AlloopCommand.authorization, // 授权流程
      AlloopCommand.workModeSet, // 工作模式设置
      AlloopCommand.parameterSet, // 参数设置
      AlloopCommand.systemControl, // 系统控制
      AlloopCommand.otaUpgradeRequest, // OTA升级
    };

    return !nonInterruptibleCommands.contains(commandType);
  }

  /// 日志输出
  void _log(String message) {
    BleLogger.d(_tag, message);
  }
}
