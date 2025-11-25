import 'dart:async';

import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/core/managers/business/session_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/auth.dart';
import 'package:alloop_blue/src/models/config.dart';
import 'package:alloop_blue/src/models/work_mode.dart';

/// Alloop 设备实例
///
/// 代表一个 Alloop 蓝牙设备，提供所有设备级别的操作
///
/// 注意：此类的实例由 AlloopBlue SDK 管理，不应直接创建
class AlloopDevice {
  /// 底层蓝牙设备信息
  ///
  /// 连接成功后会更新（可能包含新读取的 MAC 地址）
  BleDevice _device;

  final BleDeviceManager _deviceManager;
  final AlloopProtocolHandler _protocolHandler;
  final SessionManager _sessionManager;

  AlloopDevice({
    required BleDevice device,
    required BleDeviceManager deviceManager,
    required AlloopProtocolHandler protocolHandler,
    required SessionManager sessionManager,
  }) : _device = device,
       _deviceManager = deviceManager,
       _protocolHandler = protocolHandler,
       _sessionManager = sessionManager;

  // ==================== 设备信息 ====================

  /// 底层蓝牙设备
  BleDevice get device => _device;

  /// 设备 ID（通常是 MAC 地址）
  String get id => _device.id;

  /// 设备名称
  String get name => _device.name;

  /// 设备 RSSI（信号强度）
  int get rssi => _device.rssi;

  /// MAC 地址
  ///
  /// - Android: 始终可用（等于 deviceId）
  /// - iOS: 连接后可用（从设备特征读取）
  String? get macAddress => _device.resolvedMacAddress;

  /// 更新设备信息
  void updateDevice(BleDevice device) {
    _device = device;
  }

  // ==================== 连接状态 ====================

  /// 连接状态
  BleConnectionState get connectionState =>
      _deviceManager.getConnectionState(_device.id);

  /// 连接状态流
  Stream<BleConnectionState>? get connectionStateStream =>
      _deviceManager.connectionStateStream(_device.id);

  /// 是否已连接
  bool get isConnected => _deviceManager.isConnected(_device.id);

  /// 是否已授权
  bool get isAuthorized => _sessionManager.isAuthorized(_device.id);

  // ==================== 连接管理 ====================

  /// 连接设备
  ///
  /// [config] 连接配置（可选）
  ///
  /// 连接成功后会自动：
  /// 1. 发现服务
  /// 2. 读取 MAC 地址（iOS）
  /// 3. 初始化协议通知监听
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
    // 1. 连接设备并获取更新后的设备信息（可能包含 MAC）
    final updatedDevice = await _deviceManager.connect(_device, config);
    _device = updatedDevice;

    // 2. 初始化协议通知监听
    await _protocolHandler.initDeviceNotifications(_device.id);
  }

  /// 断开连接
  Future<void> disconnect() async {
    // 1. 取消协议通知监听
    await _protocolHandler.cancelDeviceNotifications(_device.id);

    // 2. 断开设备
    await _deviceManager.disconnect(_device.id);

    // 3. 清除授权状态
    _sessionManager.clearAuthStatus(_device.id);
  }

  // ==================== 授权 ====================

  /// 授权设备
  ///
  /// 根据协议 5.7 节，设备连接后必须先授权才能进行后续操作
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await device.authorize();
  ///
  /// print('电量: ${authResponse.batteryLevel}%');
  /// print('步数: ${authResponse.steps}');
  /// ```
  Future<AuthResponse> authorize() async {
    if (!isConnected) {
      throw StateError('Device not connected');
    }

    final mac = macAddress;
    if (mac == null) {
      throw StateError(
        'MAC address not available. '
        'Please ensure the device is connected and MAC address is resolved.',
      );
    }

    return await _sessionManager.authorize(_device.id, mac);
  }

  // ==================== 设备绑定 ====================

  /// 绑定设备
  ///
  /// 根据协议 7.3 节，当设备处于"待绑定"状态时需要发送绑定请求
  ///
  /// [userId] 用户 ID（服务器分配的用户标识）
  /// [gender] 性别：1=男, 2=女, 3=其他
  /// [age] 年龄
  /// [weight] 体重（kg）
  /// [height] 身高（cm）
  ///
  /// 返回 true 表示绑定成功
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await device.authorize();
  /// if (authResponse.needBind) {
  ///   final success = await device.bindDevice(
  ///     userId: 12345,
  ///     gender: 1,
  ///     age: 30,
  ///     weight: 70.5,
  ///     height: 175,
  ///   );
  /// }
  /// ```
  Future<bool> bindDevice({
    required int userId,
    required int gender,
    required int age,
    required double weight,
    required int height,
  }) async {
    if (!isConnected) {
      throw StateError('Device not connected');
    }
    if (!isAuthorized) {
      throw StateError('Device not authorized');
    }

    return await _sessionManager.bindDevice(
      _device.id,
      userId: userId,
      gender: gender,
      age: age,
      weight: weight,
      height: height,
    );
  }

  // ==================== 工作模式 ====================

  /// 设置工作模式
  ///
  /// 根据协议 7.2 节，授权成功后应设置工作模式以同步时间
  ///
  /// [mode] 工作模式，默认正常模式
  /// [heartbeatInterval] 心跳间隔（单位 30 秒），0 表示无心跳
  ///
  /// 返回工作模式设置响应
  Future<WorkModeResponse> setWorkMode({
    WorkMode mode = WorkMode.normal,
    int heartbeatInterval = 0,
  }) async {
    if (!isConnected) {
      throw StateError('Device not connected');
    }
    if (!isAuthorized) {
      throw StateError('Device not authorized');
    }

    return await _sessionManager.setWorkMode(
      _device.id,
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );
  }

  // ==================== 组合便捷方法 ====================

  /// 连接并授权（组合方法）
  ///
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
  /// final authResponse = await device.connectAndAuthorize();
  ///
  /// print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
  /// ```
  Future<AuthResponse> connectAndAuthorize({
    BleConnectionConfig? config,
  }) async {
    await connect(config);
    return await authorize();
  }

  /// 连接、授权并设置工作模式（完整初始化）
  ///
  /// [config] 连接配置（可选）
  /// [mode] 工作模式，默认正常模式
  /// [heartbeatInterval] 心跳间隔（单位 30 秒），0 表示无心跳
  ///
  /// 完整的设备初始化流程：
  /// 1. 连接设备
  /// 2. 授权设备
  /// 3. 设置工作模式（同步时间）
  ///
  /// 返回 (授权响应, 工作模式响应) 元组
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// final (authResponse, workModeResponse) = await device.connectAndSetup();
  ///
  /// print('电量: ${authResponse.batteryLevel}%');
  /// print('时间同步: ${workModeResponse.isSyncSuccess ? "成功" : "失败"}');
  /// ```
  Future<(AuthResponse, WorkModeResponse)> connectAndSetup({
    BleConnectionConfig? config,
    WorkMode mode = WorkMode.normal,
    int heartbeatInterval = 0,
  }) async {
    // 1. 连接
    await connect(config);

    // 2. 授权
    final authResponse = await authorize();

    // 3. 设置工作模式（同步时间）
    final workModeResponse = await setWorkMode(
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );

    return (authResponse, workModeResponse);
  }

  // ==================== 辅助方法 ====================

  @override
  String toString() {
    return 'AlloopDevice('
        'id: ${_device.id}, '
        'name: ${_device.name}, '
        'rssi: ${_device.rssi}, '
        'mac: $macAddress, '
        'connected: $isConnected, '
        'authorized: $isAuthorized'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlloopDevice && other._device.id == _device.id;
  }

  @override
  int get hashCode => _device.id.hashCode;
}
