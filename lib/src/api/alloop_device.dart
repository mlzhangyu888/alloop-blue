import 'dart:async';

import 'package:alloop_blue/src/core/auth/auth_manager.dart';
import 'package:alloop_blue/src/core/device/ble_device_manager.dart';
import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/auth_response.dart';
import 'package:alloop_blue/src/models/config.dart';

/// Alloop 设备实例
///
/// 代表一个 Alloop 蓝牙设备，提供所有设备级别的操作
///
/// 注意：此类的实例由 AlloopBlue SDK 管理，不应直接创建
class AlloopDevice {
  final String _deviceId;
  final String _deviceName;
  final BleDeviceManager _deviceManager;
  final AlloopProtocolHandler _protocolHandler;
  final AuthManager _authManager;

  /// 设备 RSSI（信号强度）
  int _rssi;

  AlloopDevice({
    required String deviceId,
    required String deviceName,
    required int rssi,
    required BleDeviceManager deviceManager,
    required AlloopProtocolHandler protocolHandler,
    required AuthManager authManager,
  }) : _deviceId = deviceId,
       _deviceName = deviceName,
       _rssi = rssi,
       _deviceManager = deviceManager,
       _protocolHandler = protocolHandler,
       _authManager = authManager;

  // ==================== 设备信息 ====================

  /// 设备 ID（通常是 MAC 地址）
  String get id => _deviceId;

  /// 设备名称
  String get name => _deviceName;

  /// 设备 RSSI（信号强度）
  int get rssi => _rssi;

  /// 更新 RSSI
  void updateRssi(int rssi) {
    _rssi = rssi;
  }

  // ==================== 连接状态 ====================

  /// 连接状态
  BleConnectionState get connectionState =>
      _deviceManager.getConnectionState(_deviceId);

  /// 连接状态流
  Stream<BleConnectionState>? get connectionStateStream =>
      _deviceManager.connectionStateStream(_deviceId);

  /// 是否已连接
  bool get isConnected => _deviceManager.isConnected(_deviceId);

  /// 是否已授权
  bool get isAuthorized => _authManager.isAuthorized(_deviceId);

  // ==================== 连接管理 ====================

  /// 连接设备
  ///
  /// [config] 连接配置（可选）
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// await device.connect(
  ///   BleConnectionConfig(
  ///     timeout: Duration(seconds: 15),
  ///     autoReconnect: true,
  ///   ),
  /// );
  /// ```
  Future<void> connect([BleConnectionConfig? config]) async {
    // 1. 连接设备
    await _deviceManager.connect(_deviceId, config);

    // 2. 初始化协议通知监听
    await _protocolHandler.initDeviceNotifications(_deviceId);
  }

  /// 断开连接
  Future<void> disconnect() async {
    // 1. 取消协议通知监听
    await _protocolHandler.cancelDeviceNotifications(_deviceId);

    // 2. 断开设备
    await _deviceManager.disconnect(_deviceId);

    // 3. 清除授权状态
    _authManager.clearAuthStatus(_deviceId);
  }

  // ==================== 授权 ====================

  /// 授权设备
  ///
  /// [macAddress] 设备 MAC 地址（用于计算公钥）
  ///
  /// 根据协议 5.7 节，设备连接后必须先授权才能进行后续操作
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await device.authorize('AA:BB:CC:DD:EE:FF');
  /// print('电量: ${authResponse.batteryLevel}%');
  /// print('步数: ${authResponse.steps}');
  /// ```
  Future<AuthResponse> authorize(String macAddress) async {
    if (!isConnected) {
      throw StateError('Device not connected');
    }

    return await _authManager.authorize(_deviceId, macAddress);
  }

  // ==================== 组合便捷方法 ====================

  /// 连接并授权（组合方法）
  ///
  /// [macAddress] 设备 MAC 地址（用于授权）
  /// [config] 连接配置（可选）
  ///
  /// 这是最常用的操作序列：
  /// 1. 连接设备
  /// 2. 授权设备
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// final authResponse = await device.connectAndAuthorize(macAddress);
  /// print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
  /// ```
  Future<AuthResponse> connectAndAuthorize(
    String macAddress, {
    BleConnectionConfig? config,
  }) async {
    await connect(config);
    return await authorize(macAddress);
  }

  // ==================== 辅助方法 ====================

  @override
  String toString() {
    return 'AlloopDevice('
        'id: $_deviceId, '
        'name: $_deviceName, '
        'rssi: $_rssi, '
        'connected: $isConnected, '
        'authorized: $isAuthorized'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlloopDevice && other._deviceId == _deviceId;
  }

  @override
  int get hashCode => _deviceId.hashCode;
}
