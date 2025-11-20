import 'dart:async';

import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/constants/alloop_uuids.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/models/alloop_packet.dart';
import 'package:alloop_blue/src/models/alloop_response.dart';

/// Alloop 协议处理器
///
/// 职责：
/// - 协议数据包的编解码
/// - 发送指令并等待响应
/// - 管理通知数据流
/// - 响应与通知的分发
class AlloopProtocolHandler {
  final BleAdapter _adapter;

  /// 设备通知订阅 (deviceId -> StreamSubscription)
  final Map<String, StreamSubscription<List<int>>> _notificationSubscriptions =
      {};

  /// 响应等待器 (commandType -> Completer)
  ///
  /// 用于存储等待响应的 Future
  final Map<String, Completer<AlloopResponse>> _responseCompleters = {};

  /// 通知数据控制器 (deviceId -> StreamController)
  ///
  /// 用于分发设备主动上报的数据
  final Map<String, StreamController<AlloopResponse>> _notificationControllers =
      {};

  AlloopProtocolHandler(this._adapter);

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
        StreamController<AlloopResponse>.broadcast();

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
          print('Notification subscription error for device $deviceId: $error');
        },
      );
    } catch (e) {
      throw AlloopProtocolException(
        'Failed to init device notifications: $e',
        originalError: e,
      );
    }
  }

  /// 取消设备通知监听
  Future<void> cancelDeviceNotifications(String deviceId) async {
    await _notificationSubscriptions[deviceId]?.cancel();
    _notificationSubscriptions.remove(deviceId);

    await _notificationControllers[deviceId]?.close();
    _notificationControllers.remove(deviceId);

    // 清理该设备的响应等待器
    _responseCompleters.removeWhere((key, _) => key.startsWith(deviceId));
  }

  // ==================== 发送指令 ====================

  /// 发送指令并等待响应
  ///
  /// [deviceId] 设备 ID
  /// [packet] 协议数据包
  /// [timeout] 超时时间，默认 5 秒
  ///
  /// 返回设备响应
  ///
  /// 抛出异常：
  /// - [BleTimeoutException] 响应超时
  /// - [AlloopProtocolException] 协议错误
  Future<AlloopResponse> sendCommand(
    String deviceId,
    AlloopPacket packet, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    try {
      // 1. 编码数据包
      final bytes = packet.toBytes();

      // 2. 创建响应等待器
      final responseCommand = AlloopCommand.getResponseCommand(packet.type);
      final completerKey = '${deviceId}_${responseCommand}';

      final completer = Completer<AlloopResponse>();
      _responseCompleters[completerKey] = completer;

      // 3. 发送数据
      await _adapter.writeCharacteristic(
        deviceId,
        AlloopUuids.ringService,
        AlloopUuids.writeCharacteristic,
        bytes,
        withoutResponse: false, // 需要响应确认
      );

      // 4. 等待响应（带超时）
      final response = await completer.future.timeout(
        timeout,
        onTimeout: () {
          _responseCompleters.remove(completerKey);
          throw BleTimeoutException('Command response', timeout);
        },
      );

      // 5. 清理等待器
      _responseCompleters.remove(completerKey);

      return response;
    } on BleTimeoutException {
      rethrow;
    } on AlloopProtocolException {
      rethrow;
    } catch (e) {
      throw AlloopProtocolException(
        'Failed to send command: $e',
        commandType: packet.type,
        originalError: e,
      );
    }
  }

  /// 发送指令（不等待响应）
  ///
  /// 用于发送无需响应的指令
  Future<void> sendCommandNoResponse(
    String deviceId,
    AlloopPacket packet,
  ) async {
    try {
      final bytes = packet.toBytes();
      await _adapter.writeCharacteristic(
        deviceId,
        AlloopUuids.ringService,
        AlloopUuids.writeCharacteristic,
        bytes,
        withoutResponse: true, // 不需要响应
      );
    } catch (e) {
      throw AlloopProtocolException(
        'Failed to send command (no response): $e',
        commandType: packet.type,
        originalError: e,
      );
    }
  }

  // ==================== 接收数据处理 ====================

  /// 处理接收到的数据
  ///
  /// 从设备接收到通知数据后，进行解码和分发
  void _handleReceivedData(String deviceId, List<int> bytes) {
    try {
      // 1. 解码数据包
      final packet = AlloopPacket.fromBytes(bytes);
      if (packet == null) {
        // BCC 校验失败
        print('BCC check failed for device $deviceId, discarding packet');
        return;
      }

      // 2. 创建响应对象
      final response = AlloopResponse.fromPacket(packet);

      // 3. 判断是响应还是主动上报
      if (AlloopCommand.isResponseCommand(packet.type)) {
        // 响应指令：触发等待的 Future
        final completerKey = '${deviceId}_${packet.type}';
        final completer = _responseCompleters[completerKey];

        if (completer != null && !completer.isCompleted) {
          completer.complete(response);
        }
      } else {
        // 主动上报：分发到通知流
        _notificationControllers[deviceId]?.add(response);
      }
    } catch (e) {
      print('Failed to handle received data for device $deviceId: $e');
    }
  }

  // ==================== 监听设备通知 ====================

  /// 监听设备的通知数据流
  ///
  /// 返回设备主动上报的数据流
  ///
  /// 使用示例：
  /// ```dart
  /// handler.listenToDevice(deviceId).listen((response) {
  ///   if (response.type == AlloopCommand.realTimePpgDataSync) {
  ///     // 处理实时 PPG 数据
  ///   }
  /// });
  /// ```
  Stream<AlloopResponse> listenToDevice(String deviceId) {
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
  Stream<AlloopResponse> listenToCommandType(String deviceId, int commandType) {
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

    // 清理所有响应等待器
    for (final completer in _responseCompleters.values) {
      if (!completer.isCompleted) {
        completer.completeError(
          AlloopProtocolException('Protocol handler disposed'),
        );
      }
    }
    _responseCompleters.clear();
  }

  /// 释放特定设备的资源
  Future<void> disposeDevice(String deviceId) async {
    await cancelDeviceNotifications(deviceId);
  }
}
