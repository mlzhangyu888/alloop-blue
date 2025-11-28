import 'dart:async';

import 'package:alloop_blue/src/adapters/flutter_blue_plus_adapter.dart';
import 'package:alloop_blue/src/core/managers/business/device_status_manager.dart';
import 'package:alloop_blue/src/core/managers/business/session_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_scanner.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_state_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';

import '../../alloop_blue.dart';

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
  SessionManager? _sessionManager;

  /// 设备状态管理器
  DeviceStatusManager? _deviceStatusManager;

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

    // 0. 应用日志配置
    BleLogger.setInstance(BleLogger(_config!.loggerConfig));

    // 1. 创建适配器
    _adapter = FlutterBluePlusAdapter();

    // 2. 创建核心组件（传入配置）
    _stateManager = BleStateManager(_adapter!);
    _scanner = BleDeviceScanner(_adapter!);
    _deviceManager = BleDeviceManager(_adapter!, _config!);
    _protocolHandler = AlloopProtocolHandler(_adapter!, _config!);
    _sessionManager = SessionManager(_protocolHandler!);
    _deviceStatusManager = DeviceStatusManager(_protocolHandler!);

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
    await _deviceStatusManager?.dispose();
    await _deviceManager?.dispose();
    await _protocolHandler?.dispose();
    await _stateManager?.dispose();
    await _adapter?.dispose();

    // 4. 清理授权管理器
    _sessionManager?.dispose();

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
      // 更新设备信息
      _devices[bleDevice.id]!.updateDevice(bleDevice);
      return _devices[bleDevice.id]!;
    }

    // 创建新设备实例
    final device = AlloopDevice(
      device: bleDevice,
      deviceManager: _deviceManager!,
      protocolHandler: _protocolHandler!,
      sessionManager: _sessionManager!,
      deviceStatusManager: _deviceStatusManager!,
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
  Future<AuthResponse> connectDevice(
    String deviceId, [
    BleConnectionConfig? config,
  ]) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return await device.connect(config: config);
  }

  /// 断开设备（便捷方法）
  ///
  /// 等价于：`getDevice(deviceId).disconnect()`
  Future<void> disconnectDevice(String deviceId) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    await device.disconnect();
  }

  // ==================== 组合便捷方法 ====================

  /// 连接并设置设备（组合方法）
  ///
  /// [deviceId] 设备 ID
  /// [config] 连接配置（可选）
  ///
  /// 这是最常用的操作序列：
  /// 1. 连接设备
  /// 2. 授权设备
  ///
  /// 返回授权响应，包含设备完整状态信息
  Future<(AuthResponse, WorkModeResponse)> connectAndSetup(
    String deviceId, {
    BleConnectionConfig? config,
    WorkMode mode = WorkMode.normal,
    int heartbeatInterval = 0,
  }) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return await device.connectAndSetup(
      config: config,
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );
  }

  // ==================== 设备状态管理 ====================

  /// 查询设备状态（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 主动查询设备的当前状态，包括电量、步数、温度等信息
  ///
  /// 等价于：`getDevice(deviceId).deviceStatusManager.queryDeviceStatus()`
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await AlloopBlue.instance.queryDeviceStatus(deviceId);
  /// print('电量: ${status.batteryLevel}%');
  /// print('步数: ${status.steps}');
  /// print('温度A: ${status.tempA}°C');
  /// ```
  Future<DeviceStatus> queryDeviceStatus(String deviceId) async {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return await device.queryDeviceStatus();
  }

  /// 获取设备状态流（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动上报的状态信息（协议 0x10）
  ///
  /// 等价于：`getDevice(deviceId).deviceStatusStream`
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getDeviceStatusStream(deviceId).listen((status) {
  ///   print('设备状态更新: 电量=${status.batteryLevel}%, 步数=${status.steps}');
  /// });
  /// ```
  Stream<DeviceStatus> getDeviceStatusStream(String deviceId) {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return device.deviceStatusStream;
  }

  /// 获取事件状态流（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动上报的事件信息（协议 0x11），包括：
  /// - 充电事件
  /// - 硬件故障
  /// - 久坐提醒
  /// - 低电量提醒等
  ///
  /// 等价于：`getDevice(deviceId).eventStatusStream`
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getEventStatusStream(deviceId).listen((event) {
  ///   if (event.errorCode != 0) {
  ///     print('设备错误: ${event.errorCode}');
  ///   }
  ///   if (event.events != 0) {
  ///     print('设备事件: ${event.events}');
  ///   }
  /// });
  /// ```
  Stream<EventStatus> getEventStatusStream(String deviceId) {
    _ensureInitialized();
    final device = getDevice(deviceId);
    return device.eventStatusStream;
  }
}
