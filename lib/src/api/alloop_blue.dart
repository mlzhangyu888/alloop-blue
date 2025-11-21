import 'dart:async';

import 'package:alloop_blue/src/adapters/flutter_blue_plus_adapter.dart';
import 'package:alloop_blue/src/api/alloop_device.dart';
import 'package:alloop_blue/src/core/auth/auth_manager.dart';
import 'package:alloop_blue/src/core/device/ble_device_manager.dart';
import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/core/scanner/ble_device_scanner.dart';
import 'package:alloop_blue/src/core/state/ble_state_manager.dart';
import 'package:alloop_blue/src/models/auth_response.dart';
import 'package:alloop_blue/src/models/config.dart';

/// AlloopBlue SDK 主入口（单例）
///
/// 提供 SDK 全局功能和设备管理
///
/// 使用示例：
/// ```dart
/// // 初始化 SDK
/// await AlloopBlue.instance.initialize();
///
/// // 开始扫描
/// await AlloopBlue.instance.startScan();
///
/// // 监听发现的设备
/// AlloopBlue.instance.deviceDiscoveredStream.listen((device) {
///   print('发现设备: ${device.name}');
/// });
/// ```
class AlloopBlue {
  /// 单例实例
  static AlloopBlue? _instance;

  /// 获取单例实例
  static AlloopBlue get instance {
    _instance ??= AlloopBlue._();
    return _instance!;
  }

  /// 私有构造函数
  AlloopBlue._();

  // ==================== 核心组件 ====================

  /// 蓝牙适配器
  BleAdapter? _adapter;

  /// 状态管理器
  BleStateManager? _stateManager;

  /// 扫描管理器
  BleDeviceScanner? _scanner;

  /// 设备管理器
  BleDeviceManager? _deviceManager;

  /// 协议处理器
  AlloopProtocolHandler? _protocolHandler;

  /// 授权管理器
  AuthManager? _authManager;

  /// SDK 配置
  AlloopBlueConfig? _config;

  /// 是否已初始化
  bool _initialized = false;

  /// 设备实例缓存 (deviceId -> AlloopDevice)
  final Map<String, AlloopDevice> _devices = {};

  /// 已连接设备列表控制器
  final _connectedDevicesController =
      StreamController<List<AlloopDevice>>.broadcast();

  // ==================== SDK 生命周期 ====================

  /// 初始化 SDK
  ///
  /// [config] SDK 配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.initialize(
  ///   AlloopBlueConfig.debug(),
  /// );
  /// ```
  Future<void> initialize([AlloopBlueConfig? config]) async {
    if (_initialized) {
      return; // 已经初始化
    }

    _config = config ?? const AlloopBlueConfig();

    // 1. 创建适配器
    _adapter = FlutterBluePlusAdapter();

    // 2. 创建核心组件
    _stateManager = BleStateManager(_adapter!);
    _scanner = BleDeviceScanner(_adapter!);
    _deviceManager = BleDeviceManager(_adapter!);
    _protocolHandler = AlloopProtocolHandler(_adapter!);
    _authManager = AuthManager(_protocolHandler!);

    // 3. 监听连接状态变化
    _deviceManager!.connectedDevicesStream.listen((_) {
      _updateConnectedDevicesList();
    });

    _initialized = true;
  }

  /// 释放 SDK 资源
  ///
  /// 会断开所有连接，停止扫描，释放内部资源
  Future<void> dispose() async {
    if (!_initialized) {
      return;
    }

    // 1. 停止扫描
    await _scanner?.dispose();

    // 2. 断开所有设备
    for (final deviceId in _deviceManager?.connectedDevices ?? <String>[]) {
      final device = getDevice(deviceId);
      await device.disconnect();
    }

    // 3. 释放核心组件
    await _deviceManager?.dispose();
    await _protocolHandler?.dispose();
    await _stateManager?.dispose();
    await _adapter?.dispose();

    // 4. 清理授权管理器
    _authManager?.dispose();

    // 5. 关闭流控制器
    await _connectedDevicesController.close();

    // 6. 清理缓存
    _devices.clear();

    _initialized = false;
  }

  /// 确保已初始化
  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('AlloopBlue SDK not initialized. Call initialize first');
    }
  }

  // ==================== 蓝牙状态 ====================

  /// 蓝牙是否可用
  ///
  /// 返回 true 表示蓝牙已开启且可用
  Future<bool> get isBluetoothAvailable async {
    _ensureInitialized();
    return await _stateManager!.isAvailable;
  }

  /// 蓝牙状态流
  ///
  /// 监听蓝牙开关状态变化
  Stream<BleAdapterState> get bluetoothStateStream {
    _ensureInitialized();
    return _stateManager!.stateStream;
  }

  /// 当前蓝牙状态
  BleAdapterState get bluetoothState {
    _ensureInitialized();
    return _stateManager!.currentState;
  }

  // ==================== 设备扫描 ====================

  /// 开始扫描设备
  ///
  /// [config] 扫描配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startScan(
  ///   BleScanConfig(
  ///     serviceUuids: [AlloopUuids.ringService],
  ///     timeout: Duration(seconds: 10),
  ///     rssiThreshold: -80,
  ///   ),
  /// );
  /// ```
  Future<void> startScan([BleScanConfig? config]) async {
    _ensureInitialized();
    await _scanner!.startScan(config);
  }

  /// 停止扫描
  Future<void> stopScan() async {
    _ensureInitialized();
    await _scanner!.stopScan();
  }

  /// 设备发现流
  ///
  /// 每发现一个设备就会触发一次
  Stream<AlloopDevice> get deviceDiscoveredStream {
    _ensureInitialized();
    return _scanner!.deviceDiscoveredStream.map((bleDevice) {
      return _getOrCreateDevice(bleDevice);
    });
  }

  /// 扫描到的设备列表流
  ///
  /// 返回累积的设备列表
  Stream<List<AlloopDevice>> get scannedDevicesStream {
    _ensureInitialized();
    return _scanner!.scannedDevicesStream.map((bleDevices) {
      return bleDevices
          .map((bleDevice) => _getOrCreateDevice(bleDevice))
          .toList();
    });
  }

  /// 扫描状态流
  ///
  /// 监听扫描状态变化
  /// - true: 正在扫描
  /// - false: 已停止
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.isScanningStream.listen((isScanning) {
  ///   print(isScanning ? '正在扫描...' : '扫描已停止');
  /// });
  /// ```
  Stream<bool> get isScanningStream {
    _ensureInitialized();
    return _scanner!.isScanningStream;
  }

  /// 是否正在扫描（同步获取）
  bool get isScanning {
    _ensureInitialized();
    return _scanner!.isScanning;
  }

  // ==================== 设备管理 ====================

  /// 获取设备实例
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回设备实例，如果设备不存在则创建新实例
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// await device.connect();
  /// ```
  AlloopDevice getDevice(String deviceId) {
    _ensureInitialized();

    if (_devices.containsKey(deviceId)) {
      return _devices[deviceId]!;
    }

    // 从扫描结果中查找设备信息
    final bleDevice = _scanner!.getDeviceById(deviceId);

    return _getOrCreateDevice(
      bleDevice ?? BleDevice(id: deviceId, name: 'Unknown', rssi: -100),
    );
  }

  /// 获取或创建设备实例
  AlloopDevice _getOrCreateDevice(BleDevice bleDevice) {
    if (_devices.containsKey(bleDevice.id)) {
      // 更新 RSSI
      _devices[bleDevice.id]!.updateRssi(bleDevice.rssi);
      return _devices[bleDevice.id]!;
    }

    // 创建新设备实例
    final device = AlloopDevice(
      deviceId: bleDevice.id,
      deviceName: bleDevice.name,
      rssi: bleDevice.rssi,
      deviceManager: _deviceManager!,
      protocolHandler: _protocolHandler!,
      authManager: _authManager!,
    );

    _devices[bleDevice.id] = device;
    return device;
  }

  /// 已连接设备列表
  ///
  /// 返回所有已连接的设备
  List<AlloopDevice> get connectedDevices {
    _ensureInitialized();
    final deviceIds = _deviceManager!.connectedDevices;
    return deviceIds.map((id) => getDevice(id)).toList();
  }

  /// 已连接设备流
  ///
  /// 监听已连接设备列表的变化
  Stream<List<AlloopDevice>> get connectedDevicesStream {
    _ensureInitialized();
    return _connectedDevicesController.stream;
  }

  /// 更新已连接设备列表
  void _updateConnectedDevicesList() {
    _connectedDevicesController.add(connectedDevices);
  }

  // ==================== 便捷方法 ====================
  // 以下方法内部会调用 getDevice(deviceId).method() 执行

  /// 连接设备（便捷方法）
  ///
  /// 等价于：`getDevice(deviceId).connect(config)`
  Future<void> connectDevice(
    String deviceId, [
    BleConnectionConfig? config,
  ]) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    await device.connect(config);
  }

  /// 断开设备（便捷方法）
  ///
  /// 等价于：`getDevice(deviceId).disconnect()`
  Future<void> disconnectDevice(String deviceId) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    await device.disconnect();
  }

  /// 授权设备（便捷方法）
  ///
  /// 等价于：`getDevice(deviceId).authorize(macAddress)`
  Future<AuthResponse> authorizeDevice(
    String deviceId,
    String macAddress,
  ) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return await device.authorize(macAddress);
  }

  // ==================== 组合便捷方法 ====================

  /// 连接并授权设备（组合方法）
  ///
  /// 这是最常用的操作序列：
  /// 1. 连接设备
  /// 2. 授权设备
  ///
  /// 返回授权响应，包含设备完整状态信息
  Future<AuthResponse> connectAndAuthorizeDevice(
    String deviceId,
    String macAddress, {
    BleConnectionConfig? config,
  }) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return await device.connectAndAuthorize(macAddress, config: config);
  }

  /// 扫描并连接第一个设备（组合方法）
  ///
  /// 快速测试场景：
  /// 1. 开始扫描
  /// 2. 等待发现第一个匹配的设备
  /// 3. 连接该设备
  /// 4. 授权设备
  ///
  /// 返回已连接并授权的设备实例
  Future<AlloopDevice> scanAndConnectFirst(
    String macAddress, {
    BleScanConfig? scanConfig,
    BleConnectionConfig? connectionConfig,
    bool Function(AlloopDevice device)? deviceFilter,
  }) async {
    _ensureInitialized();

    // 开始扫描
    await startScan(scanConfig);

    // 等待发现第一个匹配的设备
    final completer = Completer<AlloopDevice>();

    final subscription = deviceDiscoveredStream.listen((device) {
      if (deviceFilter == null || deviceFilter(device)) {
        if (!completer.isCompleted) {
          completer.complete(device);
        }
      }
    });

    final device = await completer.future;
    await subscription.cancel();
    await stopScan();

    // 连接并授权
    await device.connectAndAuthorize(macAddress, config: connectionConfig);

    return device;
  }

  // ==================== 高级功能（可选）====================

  /// 获取底层状态管理器（高级用户）
  BleStateManager get stateManager {
    _ensureInitialized();
    return _stateManager!;
  }

  /// 获取底层扫描管理器（高级用户）
  BleDeviceScanner get scanner {
    _ensureInitialized();
    return _scanner!;
  }

  /// 获取底层设备管理器（高级用户）
  BleDeviceManager get deviceManager {
    _ensureInitialized();
    return _deviceManager!;
  }
}
