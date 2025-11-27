import 'dart:async';

import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/device_status.dart';
import 'package:alloop_blue/src/models/event_status.dart';
import 'package:alloop_blue/src/models/protocol/packet.dart';
import 'package:alloop_blue/src/utils/ble_logger.dart';

/// 设备状态管理器
///
/// 管理设备状态查询和监听，提供：
/// - 主动查询设备状态（指令 0x07）
/// - 被动接收设备状态同步（指令 0x10）
/// - 被动接收事件状态同步（指令 0x11）
/// - 响应式状态流（Stream）
/// - 自动协议应答机制（0x90, 0x91）
///
/// ## 协议应答机制
///
/// 当设备主动推送状态同步（0x10）或事件同步（0x11）消息时，
/// 管理器会自动发送应答包（0x90, 0x91）告知设备 APP 已收到数据。
///
/// **关键特性**：
/// - **容错性**：即使数据解析失败，也会发送应答，避免设备重复推送
/// - **非阻塞**：使用 fire-and-forget 模式，不等待应答响应，不影响主流程
/// - **超时控制**：应答包使用较短的 3 秒超时，避免长时间阻塞
///
/// 使用示例：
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
class DeviceStatusManager {
  final AlloopProtocolHandler _protocolHandler;

  /// 设备状态流控制器 (deviceId -> StreamController)
  final Map<String, StreamController<DeviceStatus>> _deviceStatusControllers =
      {};

  /// 事件状态流控制器 (deviceId -> StreamController)
  final Map<String, StreamController<EventStatus>> _eventStatusControllers = {};

  /// 通知订阅 (deviceId -> List\<StreamSubscription\>)
  final Map<String, List<StreamSubscription>> _subscriptions = {};

  DeviceStatusManager(this._protocolHandler);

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
    try {
      _log('Querying device status for: $deviceId');

      // 构建查询命令数据包 (Type: 0x07, Content: [0x00])
      final packet = AlloopPacket(type: AlloopCommand.deviceStatusRequest);

      // 发送命令并等待响应 (0x87)
      final response = await _protocolHandler.sendCommand(
        deviceId,
        packet,
        timeout: const Duration(seconds: 5),
      );

      // 验证响应类型
      if (response.type != AlloopCommand.deviceStatusResponse) {
        throw AlloopProtocolException(
          'Unexpected response type: 0x${response.type.toRadixString(16)}',
          commandType: AlloopCommand.deviceStatusRequest,
        );
      }

      // 解析设备状态
      final status = DeviceStatus.fromBytes(response.content);

      _log('Device status queried successfully: $status');

      // 将查询结果也发送到状态流
      _deviceStatusControllers[deviceId]?.add(status);

      return status;
    } catch (e) {
      _log('Failed to query device status: $e');
      rethrow;
    }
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
  ///
  /// 使用示例：
  /// ```dart
  /// manager.getDeviceStatusStream(deviceId).listen((status) {
  ///   print('Battery: ${status.batteryLevel}%');
  ///   print('State: ${status.deviceState}');
  /// });
  /// ```
  Stream<DeviceStatus> getDeviceStatusStream(String deviceId) {
    // 如果尚未初始化，创建控制器并注册监听
    if (!_deviceStatusControllers.containsKey(deviceId)) {
      _initDeviceStatusStream(deviceId);
    }

    return _deviceStatusControllers[deviceId]!.stream;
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
  ///
  /// 使用示例：
  /// ```dart
  /// manager.getEventStatusStream(deviceId).listen((event) {
  ///   if (event.isHardwareFault) {
  ///     showAlert('硬件故障：${event.errorDescription}');
  ///   }
  ///   if (event.isBatteryNotification) {
  ///     showNotification(event.notificationDescription);
  ///   }
  /// });
  /// ```
  Stream<EventStatus> getEventStatusStream(String deviceId) {
    // 如果尚未初始化，创建控制器并注册监听
    if (!_eventStatusControllers.containsKey(deviceId)) {
      _initEventStatusStream(deviceId);
    }

    return _eventStatusControllers[deviceId]!.stream;
  }

  /// 初始化设备状态流
  ///
  /// 创建流控制器并监听设备状态同步消息（0x10）
  void _initDeviceStatusStream(String deviceId) {
    // 创建广播流控制器
    final controller = StreamController<DeviceStatus>.broadcast();
    _deviceStatusControllers[deviceId] = controller;

    // 监听设备状态同步消息 (0x10)
    final subscription = _protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.deviceStatusSync)
        .listen(
          (response) {
            _handleDeviceStatusSync(deviceId, response.content);
          },
          onError: (error) {
            _log('Device status sync stream error for $deviceId: $error');
          },
        );

    // 保存订阅
    _subscriptions.putIfAbsent(deviceId, () => []).add(subscription);
  }

  /// 初始化事件状态流
  ///
  /// 创建流控制器并监听事件状态同步消息（0x11）
  void _initEventStatusStream(String deviceId) {
    // 创建广播流控制器
    final controller = StreamController<EventStatus>.broadcast();
    _eventStatusControllers[deviceId] = controller;

    // 监听事件状态同步消息 (0x11)
    final subscription = _protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.eventStatusSync)
        .listen(
          (response) {
            _handleEventStatusSync(deviceId, response.content);
          },
          onError: (error) {
            _log('Event status sync stream error for $deviceId: $error');
          },
        );

    // 保存订阅
    _subscriptions.putIfAbsent(deviceId, () => []).add(subscription);
  }

  /// 处理设备状态同步消息
  ///
  /// 解析设备状态同步消息（0x10）并发送到状态流，同时发送应答（0x90）。
  ///
  /// **应答逻辑**：
  /// - 成功解析：发送应答包（0x90, [0x00]）告知设备数据已接收
  /// - 解析失败：仍发送应答包，避免设备因未收到确认而重复推送
  /// - 使用 fire-and-forget 模式，不等待应答响应，确保不阻塞主流程
  ///
  /// 这种设计保证了即使在异常情况下，设备也能收到确认，避免不必要的重传。
  void _handleDeviceStatusSync(String deviceId, List<int> content) {
    try {
      _log('Received device status sync for: $deviceId');

      // 解析设备状态
      final status = DeviceStatus.fromBytes(content);

      _log('Device status sync parsed: $status');

      // 发送到状态流
      _deviceStatusControllers[deviceId]?.add(status);

      // 发送应答（0x90）
      _sendDeviceStatusSyncAck(deviceId);
    } catch (e) {
      _log('Failed to parse device status sync: $e');
      // 即使解析失败，也应发送应答，避免设备重发
      _sendDeviceStatusSyncAck(deviceId);
    }
  }

  /// 发送设备状态同步应答（0x90）
  ///
  /// 向设备发送确认消息，表示已成功接收状态同步数据
  /// 发送失败仅记录日志，不影响主流程
  void _sendDeviceStatusSyncAck(String deviceId) {
    try {
      final packet = AlloopPacket(type: AlloopCommand.deviceStatusSyncConfirm);

      // 不需要等待响应
      _protocolHandler.sendCommandNoResponse(deviceId, packet).catchError((
        error,
      ) {
        _log('Failed to send device status sync ACK: $error');
      });

      _log('Device status sync ACK sent (0x90)');
    } catch (e) {
      _log('Error sending device status sync ACK: $e');
    }
  }

  /// 处理事件状态同步消息
  ///
  /// 解析事件状态同步消息（0x11）并发送到事件流，同时发送应答（0x91）。
  ///
  /// **应答逻辑**：
  /// - 成功解析：发送应答包（0x91, [0x00]）告知设备事件已接收
  /// - 解析失败：仍发送应答包，避免设备因未收到确认而重复推送
  /// - 使用 fire-and-forget 模式，不等待应答响应，确保不阻塞主流程
  ///
  /// 这种设计保证了即使在异常情况下，设备也能收到确认，避免不必要的重传。
  void _handleEventStatusSync(String deviceId, List<int> content) {
    try {
      _log('Received event status sync for: $deviceId');

      // 解析设备事件
      final event = EventStatus.fromBytes(content);

      _log('Event status sync parsed: $event');

      // 发送到事件流
      _eventStatusControllers[deviceId]?.add(event);

      // 发送应答（0x91）
      _sendEventStatusSyncAck(deviceId);
    } catch (e) {
      _log('Failed to parse event status sync: $e');
      // 即使解析失败，也应发送应答，避免设备重发
      _sendEventStatusSyncAck(deviceId);
    }
  }

  /// 发送事件状态同步应答（0x91）
  ///
  /// 向设备发送确认消息，表示已成功接收事件同步数据
  /// 发送失败仅记录日志，不影响主流程
  void _sendEventStatusSyncAck(String deviceId) {
    try {
      final packet = AlloopPacket(type: AlloopCommand.eventStatusSyncConfirm);

      _protocolHandler.sendCommandNoResponse(deviceId, packet).catchError((
        error,
      ) {
        _log('Failed to send event status sync ACK: $error');
      });

      _log('Event status sync ACK sent (0x91)');
    } catch (e) {
      _log('Error sending event status sync ACK: $e');
    }
  }

  // ==================== 设备管理 ====================

  /// 清除设备的状态流
  ///
  /// 当设备断开连接时，清除相关资源
  ///
  /// [deviceId] 设备 ID
  Future<void> clearDevice(String deviceId) async {
    _log('Clearing device status manager for: $deviceId');

    // 取消所有订阅
    if (_subscriptions.containsKey(deviceId)) {
      for (final subscription in _subscriptions[deviceId]!) {
        await subscription.cancel();
      }
      _subscriptions.remove(deviceId);
    }

    // 关闭流控制器
    await _deviceStatusControllers[deviceId]?.close();
    _deviceStatusControllers.remove(deviceId);

    await _eventStatusControllers[deviceId]?.close();
    _eventStatusControllers.remove(deviceId);
  }

  // ==================== 资源清理 ====================

  /// 释放所有资源
  ///
  /// 关闭所有流控制器和订阅
  Future<void> dispose() async {
    _log('Disposing DeviceStatusManager');

    // 取消所有订阅
    for (final subscriptionList in _subscriptions.values) {
      for (final subscription in subscriptionList) {
        await subscription.cancel();
      }
    }
    _subscriptions.clear();

    // 关闭所有流控制器
    for (final controller in _deviceStatusControllers.values) {
      await controller.close();
    }
    _deviceStatusControllers.clear();

    for (final controller in _eventStatusControllers.values) {
      await controller.close();
    }
    _eventStatusControllers.clear();
  }

  // ==================== 日志 ====================

  void _log(String message) {
    BleLogger.i('DeviceStatusManager', message);
  }
}
