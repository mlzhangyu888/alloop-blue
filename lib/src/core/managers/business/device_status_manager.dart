import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/managers/business/base/stream_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/status/device_status.dart';
import 'package:alloop_blue/src/models/status/event_status.dart';

/// 设备状态管理器
///
/// 管理设备状态查询和监听，提供：
/// - 主动查询设备状态（指令 0x07）
/// - 被动接收设备状态同步（指令 0x10）
/// - 被动接收事件状态同步（指令 0x11）
/// - 响应式状态流（Stream）
/// - 自动协议应答机制（0x90, 0x91）
///
/// ## 架构说明
///
/// - 继承 [BaseBusinessManager] 获得通用命令发送能力
/// - 使用 [StreamManager] 管理设备状态流和事件流
/// - 使用 [AlloopProtocolHandler.sendAck()] 发送应答包
///
/// ## 协议应答机制
///
/// 当设备主动推送状态同步（0x10）或事件同步（0x11）消息时，
/// 管理器会自动发送应答包（0x90, 0x91）告知设备 APP 已收到数据。
///
/// **关键特性**：
/// - **容错性**：即使数据解析失败，也会发送应答，避免设备重复推送
/// - **非阻塞**：使用 fire-and-forget 模式，不等待应答响应，不影响主流程
/// - **超时控制**：应答包使用较短的超时，避免长时间阻塞
///
/// ## 使用示例
///
/// ```dart
/// final manager = DeviceStatusManager(protocolHandler);
///
/// // 主动查询设备状态
/// final status = await manager.queryDeviceStatus(deviceId);
/// print('Battery: ${status.batteryLevel}%');
///
/// // 监听设备状态变化
/// manager.getDeviceStatusStream(deviceId).listen((status) {
///   print('Status updated: ${status.deviceState}');
/// });
///
/// // 监听事件通知
/// manager.getEventStatusStream(deviceId).listen((event) {
///   if (event.hasError) {
///     print('Error: ${event.errorDescription}');
///   }
/// });
/// ```
class DeviceStatusManager extends BaseBusinessManager {
  /// 设备状态流管理器
  late final StreamManager<DeviceStatus> _deviceStatusStreamManager;

  /// 事件状态流管理器
  late final StreamManager<EventStatus> _eventStatusStreamManager;

  /// 构造函数：初始化设备状态管理器
  /// [protocolHandler] 协议处理器实例
  DeviceStatusManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'DeviceStatusManager') {
    // 初始化流管理器
    _deviceStatusStreamManager = StreamManager<DeviceStatus>('DeviceStatus');
    _eventStatusStreamManager = StreamManager<EventStatus>('EventStatus');
  }

  // ==================== 主动查询 ====================

  /// 查询设备状态
  ///
  /// 发送设备状态请求指令（0x07），获取设备的实时状态信息，包括：
  /// - 电量、步数、温度、电压等硬件信息
  /// - 设备状态（绑定、空闲、佩戴、测量、在仓等）
  /// - 历史数据标志位
  /// - 充电仓状态
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回 [DeviceStatus] 对象
  ///
  /// 抛出异常：
  /// - [AlloopAuthException] 设备未授权
  /// - [AlloopProtocolException] 协议错误
  /// - [BleCommandError] 命令执行错误（超时、断开等）
  Future<DeviceStatus> queryDeviceStatus(String deviceId) async {
    // 使用基类的 sendCommand 方法，自动验证响应类型
    final response = await sendCommand(
      deviceId,
      AlloopCommand.deviceStatusRequest,
      expectedResponseType: AlloopCommand.deviceStatusResponse,
    );

    // 解析设备状态
    final status = DeviceStatus.fromBytes(response.content);

    log('Device status queried successfully: $status');

    // 将查询结果也发送到状态流
    _deviceStatusStreamManager.add(deviceId, status);

    return status;
  }

  // ==================== 被动同步监听 ====================

  /// 获取设备状态流
  ///
  /// 返回设备状态的响应式流，包含：
  /// - 主动查询的响应
  /// - 设备主动上报的状态同步（0x10）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回 Stream\<DeviceStatus\>
  Stream<DeviceStatus> getDeviceStatusStream(String deviceId) {
    return _deviceStatusStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (deviceId) => _subscribeToDeviceStatus(deviceId),
    );
  }

  /// 获取事件状态流
  ///
  /// 返回设备事件的响应式流，包含：
  /// - 错误/警告事件（充电错误、硬件故障等）
  /// - 通知事件（久坐提醒、电量不足等）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回 Stream\<EventStatus\>
  Stream<EventStatus> getEventStatusStream(String deviceId) {
    return _eventStatusStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (deviceId) => _subscribeToEventStatus(deviceId),
    );
  }

  /// 订阅设备状态同步消息
  ///
  /// 监听设备主动上报的状态同步消息（0x10）
  void _subscribeToDeviceStatus(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.deviceStatusSync)
        .listen(
          (response) => _handleDeviceStatusSync(deviceId, response.content),
          onError: (error) => log('Device status sync stream error: $error'),
        );

    _deviceStatusStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅事件状态同步消息
  ///
  /// 监听设备主动上报的事件同步消息（0x11）
  void _subscribeToEventStatus(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.eventStatusSync)
        .listen(
          (response) => _handleEventStatusSync(deviceId, response.content),
          onError: (error) => log('Event status sync stream error: $error'),
        );

    _eventStatusStreamManager.addSubscription(deviceId, subscription);
  }

  /// 处理设备状态同步消息
  ///
  /// 解析设备状态同步消息（0x10）并发送到状态流，同时发送应答（0x90）。
  ///
  /// **应答逻辑**：
  /// - 成功解析：发送应答包（0x90）告知设备数据已接收
  /// - 解析失败：仍发送应答包，避免设备因未收到确认而重复推送
  /// - 使用 fire-and-forget 模式，不等待应答响应，确保不阻塞主流程
  void _handleDeviceStatusSync(String deviceId, List<int> content) {
    try {
      log('Received device status sync for: $deviceId');

      // 解析设备状态
      final status = DeviceStatus.fromBytes(content);

      log('Device status sync parsed: $status');

      // 发送到状态流
      _deviceStatusStreamManager.add(deviceId, status);
    } catch (e) {
      log('Failed to parse device status sync: $e');
    } finally {
      // 发送应答（0x90）
      protocolHandler.sendAck(deviceId, AlloopCommand.deviceStatusSyncConfirm);
    }
  }

  /// 处理事件状态同步消息
  ///
  /// 解析事件状态同步消息（0x11）并发送到事件流，同时发送应答（0x91）。
  ///
  /// 应答逻辑：
  /// - 成功解析：发送应答包（0x91）告知设备事件已接收
  /// - 解析失败：仍发送应答包，避免设备因未收到确认而重复推送
  /// - 不等待应答响应，确保不阻塞主流程
  void _handleEventStatusSync(String deviceId, List<int> content) {
    try {
      log('Received event status sync for: $deviceId');

      // 解析设备事件
      final event = EventStatus.fromBytes(content);

      log('Event status sync parsed: $event');

      // 发送到事件流
      _eventStatusStreamManager.add(deviceId, event);
    } catch (e) {
      log('Failed to parse event status sync: $e');
    } finally {
      // 发送应答（0x91）
      protocolHandler.sendAck(deviceId, AlloopCommand.eventStatusSyncConfirm);
    }
  }

  // ==================== 设备管理 ====================

  /// 清除设备的状态流
  ///
  /// 当设备断开连接时，清除相关资源
  ///
  /// [deviceId] 设备 ID
  Future<void> clearDevice(String deviceId) async {
    log('Clearing device status manager for: $deviceId');
    await _deviceStatusStreamManager.clearDevice(deviceId);
    await _eventStatusStreamManager.clearDevice(deviceId);
  }

  // ==================== 资源清理 ====================

  /// 释放所有资源
  ///
  /// 关闭所有流控制器和订阅
  @override
  Future<void> dispose() async {
    log('Disposing DeviceStatusManager');
    await _deviceStatusStreamManager.dispose();
    await _eventStatusStreamManager.dispose();
    super.dispose();
  }
}
