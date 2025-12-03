import 'dart:async';

import 'package:alloop_blue/src/core/constants/alloop_uuids.dart';
import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/models/config/config.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';
import 'package:alloop_blue/src/utils/ble_logger.dart';

/// 蓝牙设备连接管理器
///
/// 职责：
/// - 设备连接/断开
/// - 连接状态流管理
/// - 已连接设备列表维护
/// - 连接超时处理
/// - 服务发现和缓存
class BleDeviceManager {
  final BleAdapter _adapter;
  final AlloopBlueConfig _config;

  /// 连接状态订阅 (deviceId -> StreamSubscription)
  final Map<String, StreamSubscription<BleConnectionState>>
  _connectionSubscriptions = {};

  /// 连接状态控制器 (deviceId -> StreamController)
  final Map<String, StreamController<BleConnectionState>>
  _connectionStateControllers = {};

  /// 当前连接状态 (deviceId -> BleConnectionState)
  final Map<String, BleConnectionState> _connectionStates = {};

  /// 已连接设备列表流控制器
  final _connectedDevicesController =
      StreamController<List<String>>.broadcast();

  /// 服务缓存 (deviceId -> List of BleService)
  final Map<String, List<BleService>> _servicesCache = {};

  BleDeviceManager(this._adapter, this._config);

  // ==================== 连接管理 ====================

  /// 连接设备
  ///
  /// [device] 要连接的设备
  /// [config] 连接配置
  ///
  /// 连接成功后会自动：
  /// 1. 发现服务并缓存
  /// 2. 读取 MAC 地址（iOS 需要从特征读取）
  ///
  /// 返回更新后的 BleDevice（可能包含新读取的 MAC 地址）
  Future<BleDevice> connect(
    BleDevice device, [
    BleConnectionConfig? config,
  ]) async {
    // 使用配置的连接超时作为默认值
    final timeout = config?.timeout ?? _config.connectionTimeout;

    // 连接设备
    await _adapter.connect(device.id, timeout: timeout);

    // 初始化连接状态监听
    _initConnectionStateListener(device.id);

    // 发现服务并缓存
    final services = await _adapter.discoverServices(device.id);
    _servicesCache[device.id] = services;

    // 读取 MAC 地址（iOS）并返回更新后的设备
    final updatedDevice = await _readMacAddressIfNeeded(device);

    BleLogger.i("BleDeviceManager", "connect device: $device");

    // 更新已连接设备列表
    _updateConnectedDevicesList();

    return updatedDevice;
  }

  /// 断开设备
  Future<void> disconnect(String deviceId) async {
    await _adapter.disconnect(deviceId);

    // 清理资源
    await _cleanupDevice(deviceId);

    // 更新已连接设备列表
    _updateConnectedDevicesList();
  }

  /// 初始化连接状态监听
  void _initConnectionStateListener(String deviceId) {
    // 如果已经有监听器，先取消
    _connectionSubscriptions[deviceId]?.cancel();

    // 创建状态控制器
    if (!_connectionStateControllers.containsKey(deviceId)) {
      _connectionStateControllers[deviceId] =
          StreamController<BleConnectionState>.broadcast();
    }

    // 监听连接状态变化
    _connectionSubscriptions[deviceId] = _adapter
        .connectionStateStream(deviceId)
        .listen((state) {
          _connectionStates[deviceId] = state;
          _connectionStateControllers[deviceId]?.add(state);

          // 如果断开连接，清理资源
          if (state == BleConnectionState.disconnected) {
            _cleanupDevice(deviceId);
            _updateConnectedDevicesList();
          }
        });

    // 获取当前状态
    _connectionStates[deviceId] = _adapter.getConnectionState(deviceId);
  }

  // ==================== 连接状态 ====================

  /// 获取设备连接状态流
  Stream<BleConnectionState>? connectionStateStream(String deviceId) {
    return _connectionStateControllers[deviceId]?.stream;
  }

  /// 获取设备当前连接状态
  BleConnectionState getConnectionState(String deviceId) {
    return _connectionStates[deviceId] ?? BleConnectionState.disconnected;
  }

  /// 设备是否已连接
  bool isConnected(String deviceId) {
    return getConnectionState(deviceId) == BleConnectionState.connected;
  }

  // ==================== 设备绑定 ====================

  /// 创建设备绑定
  ///
  /// [deviceId] 设备 ID
  ///
  /// 在 Android 上，订阅需要加密的特征时会自动触发配对流程。
  /// 为避免配对过程中断授权流程，建议在订阅通知之前先调用此方法完成绑定。
  ///
  /// 返回 true 表示绑定成功或已绑定
  Future<bool> createBond(String deviceId) async {
    return await _adapter.createBond(deviceId);
  }

  /// 获取设备绑定状态
  ///
  /// [deviceId] 设备 ID
  Future<BleBondState> getBondState(String deviceId) async {
    return await _adapter.getBondState(deviceId);
  }

  // ==================== 设备列表 ====================

  /// 已连接设备列表流
  Stream<List<String>> get connectedDevicesStream =>
      _connectedDevicesController.stream;

  /// 当前已连接设备列表
  List<String> get connectedDevices {
    return _connectionStates.entries
        .where((entry) => entry.value == BleConnectionState.connected)
        .map((entry) => entry.key)
        .toList();
  }

  /// 更新已连接设备列表
  void _updateConnectedDevicesList() {
    _connectedDevicesController.add(connectedDevices);
  }

  // ==================== 服务管理 ====================

  /// 获取设备服务列表
  ///
  /// 优先从缓存获取，如果缓存不存在则重新发现
  Future<List<BleService>> getServices(String deviceId) async {
    if (_servicesCache.containsKey(deviceId)) {
      return _servicesCache[deviceId]!;
    }

    final services = await _adapter.discoverServices(deviceId);
    _servicesCache[deviceId] = services;
    return services;
  }

  /// 查找特定的服务
  Future<BleService?> findService(String deviceId, String serviceUuid) async {
    final services = await getServices(deviceId);
    try {
      return services.firstWhere(
        (service) => service.uuid.toLowerCase() == serviceUuid.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// 查找特定的特征值
  Future<BleCharacteristic?> findCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final service = await findService(deviceId, serviceUuid);
    if (service == null) {
      return null;
    }

    try {
      return service.characteristics.firstWhere(
        (char) => char.uuid.toLowerCase() == characteristicUuid.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  // ==================== MAC 地址读取 ====================

  /// 读取 MAC 地址（如果需要）
  ///
  /// - Android: deviceId 本身就是 MAC，直接返回原设备
  /// - iOS: 从 System ID 特征 (0x2A23) 读取并返回更新后的设备
  ///
  /// 返回更新后的 BleDevice（可能包含新读取的 MAC 地址）
  Future<BleDevice> _readMacAddressIfNeeded(BleDevice device) async {
    // Android: deviceId 就是 MAC，无需额外处理
    if (!ByteUtils.isIosUuidFormat(device.id)) {
      return device;
    }

    // 已有 MAC 地址则跳过
    if (device.macAddress != null) {
      return device;
    }

    // iOS: 从特征读取
    try {
      final bytes = await _adapter.readCharacteristic(
        device.id,
        AlloopUuids.deviceInformationService,
        AlloopUuids.systemIdCharacteristic,
      );

      if (bytes.length >= 6) {
        final macAddress = ByteUtils.bytesToMacAddress(bytes.sublist(0, 6));
        BleLogger.i("BleDeviceManager", "read mac address: $macAddress");
        return device.copyWith(macAddress: macAddress);
      }
    } catch (e) {
      // 读取失败不影响连接流程，只是没有 MAC 地址
      BleLogger.i("BleDeviceManager", "read mac address failed: $e");
    }

    return device;
  }

  // ==================== 资源清理 ====================

  /// 清理设备资源
  Future<void> _cleanupDevice(String deviceId) async {
    await _connectionSubscriptions[deviceId]?.cancel();
    _connectionSubscriptions.remove(deviceId);
    _connectionStates.remove(deviceId);
    _servicesCache.remove(deviceId);

    // 注意：不关闭状态控制器，因为可能还有监听者
  }

  /// 释放所有资源
  Future<void> dispose() async {
    // 取消所有连接状态订阅
    for (final subscription in _connectionSubscriptions.values) {
      await subscription.cancel();
    }
    _connectionSubscriptions.clear();

    // 关闭所有状态控制器
    for (final controller in _connectionStateControllers.values) {
      await controller.close();
    }
    _connectionStateControllers.clear();

    // 关闭已连接设备列表控制器
    await _connectedDevicesController.close();

    // 清理状态和缓存
    _connectionStates.clear();
    _servicesCache.clear();
  }
}
