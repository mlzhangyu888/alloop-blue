import 'dart:async';

import 'package:alloop_blue/src/adapters/flutter_blue_plus_adapter.dart';
import 'package:alloop_blue/src/core/managers/business/device_config_manager.dart';
import 'package:alloop_blue/src/core/managers/business/device_status_manager.dart';
import 'package:alloop_blue/src/core/managers/business/factory_test_manager.dart';
import 'package:alloop_blue/src/core/managers/business/history_data_manager.dart';
import 'package:alloop_blue/src/core/managers/business/measurement_manager.dart';
import 'package:alloop_blue/src/core/managers/business/realtime_data_manager.dart';
import 'package:alloop_blue/src/core/managers/business/session_manager.dart';
import 'package:alloop_blue/src/core/managers/business/system_control_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_scanner.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_state_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';

import '../../alloop_blue.dart';

/// AlloopBlue SDK 主入口（单例）
///
/// 提供 SDK 全局功能和设备管理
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

  // ================================= 核心组件 =================================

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

  /// 设备配置管理器
  DeviceConfigManager? _deviceConfigManager;

  /// 测量控制管理器
  MeasurementManager? _measurementManager;

  /// 实时数据管理器
  RealtimeDataManager? _realtimeDataManager;

  /// 工厂测试管理器
  FactoryTestManager? _factoryTestManager;

  /// 系统控制管理器
  SystemControlManager? _systemControlManager;

  /// 历史数据管理器
  HistoryDataManager? _historyDataManager;

  /// SDK 配置
  AlloopBlueConfig? _config;

  /// 是否已初始化
  bool _initialized = false;

  /// 设备实例缓存 (deviceId -> AlloopDevice)
  final Map<String, AlloopDevice> _devices = {};

  /// 已连接设备列表控制器
  final _connectedDevicesController =
      StreamController<List<AlloopDevice>>.broadcast();

  // ============================= SDK 生命周期 =================================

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
    _deviceConfigManager = DeviceConfigManager(_protocolHandler!);
    _measurementManager = MeasurementManager(_protocolHandler!);
    _realtimeDataManager = RealtimeDataManager(_protocolHandler!);
    _factoryTestManager = FactoryTestManager(_protocolHandler!);
    _systemControlManager = SystemControlManager(_protocolHandler!);
    _historyDataManager = HistoryDataManager(_protocolHandler!);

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
    await _deviceConfigManager?.dispose();
    await _measurementManager?.dispose();
    await _realtimeDataManager?.dispose();
    await _deviceStatusManager?.dispose();
    await _deviceManager?.dispose();
    await _protocolHandler?.dispose();
    await _stateManager?.dispose();
    await _adapter?.dispose();

    // 4. 清理授权管理器
    _sessionManager?.dispose();

    // 5. 清理系统控制管理器
    _systemControlManager?.dispose();

    // 6. 清理历史数据管理器
    await _historyDataManager?.dispose();

    // 7. 关闭流控制器
    await _connectedDevicesController.close();

    // 7. 清理缓存
    _devices.clear();

    _initialized = false;
  }

  /// 确保已初始化
  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('AlloopBlue SDK not initialized. Call initialize first');
    }
  }

  // ============================= 蓝牙状态 =====================================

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

  // ================================ 设备扫描 ==================================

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

  // ============================== 设备管理 ====================================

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
      return _devices[bleDevice.id]!;
    }

    // 创建新设备实例
    final device = AlloopDevice(
      device: bleDevice,
      deviceManager: _deviceManager!,
      protocolHandler: _protocolHandler!,
      sessionManager: _sessionManager!,
      deviceStatusManager: _deviceStatusManager!,
      deviceConfigManager: _deviceConfigManager!,
      measurementManager: _measurementManager!,
      realtimeDataManager: _realtimeDataManager!,
      factoryTestManager: _factoryTestManager!,
      systemControlManager: _systemControlManager!,
      historyDataManager: _historyDataManager!,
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
    String deviceId, {
    Duration? timeout,
    bool? autoConnect,
  }) async {
    return await getDevice(
      deviceId,
    ).connect(timeout: timeout, autoConnect: autoConnect);
  }

  /// 断开设备（便捷方法）
  ///
  /// 等价于：`getDevice(deviceId).disconnect()`
  Future<void> disconnectDevice(String deviceId) async {
    await getDevice(deviceId).disconnect();
  }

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

    Duration? timeout,
    bool? autoConnect,

    WorkMode mode = WorkMode.normal,
    int heartbeatInterval = 0,
  }) async {
    return await getDevice(deviceId).connectAndSetup(
      timeout: timeout,
      autoConnect: autoConnect,
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );
  }

  // =============================== 设备信息 ===================================

  /// 读取设备信息
  Future<DeviceInfo> getDeviceInfo(String deviceId) async {
    return await getDevice(deviceId).getDeviceInfo();
  }

  // =============================== 设备状态管理 ================================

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
    return await getDevice(deviceId).queryDeviceStatus();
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
    return getDevice(deviceId).deviceStatusStream;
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
    return getDevice(deviceId).eventStatusStream;
  }

  // ============================= 测量控制管理 ==================================

  /// 启动心率测量
  ///
  /// **注意**：
  /// - 如果当前处于运动模式，则点测不生效
  /// - 蓝牙断开后会自动停止点测模式
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startHeartRateMeasurement(deviceId);
  /// print('心率测量已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败（设备在仓、已在运动模式等）
  /// - [StateError] 设备未连接或未授权
  Future<void> startHeartRateMeasurement(String deviceId) async {
    await getDevice(deviceId).startHeartRateMeasurement();
  }

  /// 启动血氧测量
  ///
  /// **注意**：
  /// - 如果当前处于运动模式，则点测不生效
  /// - 蓝牙断开后会自动停止点测模式
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startBloodOxygenMeasurement(deviceId);
  /// print('血氧测量已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startBloodOxygenMeasurement(String deviceId) async {
    await getDevice(deviceId).startBloodOxygenMeasurement();
  }

  /// 启动运动模式
  ///
  /// **参数说明**：
  /// - [type] 运动类型（户外跑步、户外步行、室内跑步、户外骑行、室内动感单车）
  /// - [timeoutHours] 断连超时时间（小时），范围 0.5-8h，默认 4h
  ///
  /// **注意**：
  /// - 运动模式期间，点测模式不生效
  /// - 停止测量会退出运动模式
  ///
  /// [deviceId] 设备 ID
  /// [type] 运动类型
  /// [timeoutHours] 断连超时时间（小时），默认 4h
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startSportMode(
  ///   deviceId,
  ///   SportType.outdoorRunning,
  ///   timeoutHours: 4,
  /// );
  /// print('运动模式已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败（已在运动模式、历史数据未上传等）
  /// - [StateError] 设备未连接或未授权
  Future<void> startSportMode(
    String deviceId,
    SportType type, {
    double timeoutHours = 4.0,
  }) async {
    await getDevice(deviceId).startSportMode(type, timeoutHours: timeoutHours);
  }

  /// 启动 OSAS 监测模式
  ///
  /// **注意**：
  /// - 蓝牙断开后会自动停止 OSAS 监测
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startOsasMonitoring(deviceId);
  /// print('OSAS 监测已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败（低电量、存储已满等）
  /// - [StateError] 设备未连接或未授权
  Future<void> startOsasMonitoring(String deviceId) async {
    await getDevice(deviceId).startOsasMonitoring();
  }

  /// 停止测量
  ///
  /// **注意**：如果当前处于运动模式，停止测量会退出运动模式。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.stopMeasurement(deviceId);
  /// print('测量已停止');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 停止失败
  /// - [StateError] 设备未连接或未授权
  Future<void> stopMeasurement(String deviceId) async {
    await getDevice(deviceId).stopMeasurement();
  }

  // ======================== 测量控制管理 -- 工厂模式 ============================

  /// 启动工厂血氧验证测量(工厂模式专用)
  ///
  /// 工厂模式专用，用于血氧算法验证，会实时上传 PPG 和三轴数据以及测量结果。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startFactoryBloodOxygenVerification(deviceId);
  /// print('工厂血氧验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryBloodOxygenVerification(String deviceId) async {
    await getDevice(deviceId).startFactoryBloodOxygenVerification();
  }

  /// 启动工厂心率验证测量(工厂模式专用)
  ///
  /// 工厂模式专用，用于心率算法验证。
  ///
  /// [deviceId] 设备 ID
  /// [activityType] 活动类型（正常睡眠、户外跑步、户外步行、室内跑步、户外骑行）
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startFactoryHeartRateVerification(
  ///   deviceId,
  ///   ActivityType.outdoorRunning,
  /// );
  /// print('工厂心率验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryHeartRateVerification(
    String deviceId,
    ActivityType activityType,
  ) async {
    await getDevice(deviceId).startFactoryHeartRateVerification(activityType);
  }

  /// 启动工厂血氧免心率验证测量(工厂模式专用)
  ///
  /// 工厂模式专用，用于血氧算法验证（不包含心率测量）。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startFactoryBloodOxygenWithoutHR(deviceId);
  /// print('工厂血氧（免心率）验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryBloodOxygenWithoutHR(String deviceId) async {
    await getDevice(deviceId).startFactoryBloodOxygenWithoutHR();
  }

  /// 启动工厂 OSA 验证测量(工厂模式专用)
  ///
  /// 工厂模式专用，用于 OSA（阻塞性睡眠呼吸暂停）算法验证。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startFactoryOsaVerification(deviceId);
  /// print('工厂 OSA 验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryOsaVerification(String deviceId) async {
    await getDevice(deviceId).startFactoryOsaVerification();
  }

  // ============================== 实时数据管理 =================================

  /// 获取实时测量结果流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时测量结果（心率、血氧）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getMeasurementResultStream(deviceId).listen((result) {
  ///   if (result.type == 0x00) {
  ///     print('心率: ${result.hr} bpm');
  ///   } else if (result.type == 0x01) {
  ///     print('血氧: ${result.spo2}%');
  ///   }
  /// });
  /// ```
  Stream<MeasurementResult> getMeasurementResultStream(String deviceId) {
    return getDevice(deviceId).getMeasurementResultStream();
  }

  /// 获取实时运动记录流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时运动记录（运动模式下）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getSportRecordStream(deviceId).listen((record) {
  ///   print('心率: ${record.hr}, 步数: ${record.steps}');
  /// });
  /// ```
  Stream<SportRecord> getSportRecordStream(String deviceId) {
    return getDevice(deviceId).getSportRecordStream();
  }

  /// 获取离线OSA数据流
  Stream<OfflineOsaData> getOfflineOsaDataStream(String deviceId) {
    return getDevice(deviceId).getOfflineOsaDataStream();
  }

  /// 获取实时 PPG 数据流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时 PPG 原始数据（分帧传输，SDK 自动重组）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getPpgDataStream(deviceId).listen((ppgData) {
  ///   print('PPG 样本数: ${ppgData.samples.length}');
  ///   for (var sample in ppgData.samples) {
  ///     print('绿光: ${sample.ledG}, 红外: ${sample.ledIr}');
  ///   }
  /// });
  /// ```
  Stream<PpgData> getPpgDataStream(String deviceId) {
    return getDevice(deviceId).getPpgDataStream();
  }

  /// 获取实时 ACC 数据流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时加速度数据（分帧传输，SDK 自动重组）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getAccDataStream(deviceId).listen((accData) {
  ///   print('ACC 样本数: ${accData.samples.length}');
  ///   for (var sample in accData.samples) {
  ///     print('X: ${sample.accelX}, Y: ${sample.accelY}, Z: ${sample.accelZ}');
  ///   }
  /// });
  /// ```
  Stream<AccData> getAccDataStream(String deviceId) {
    return getDevice(deviceId).getAccDataStream();
  }

  /// 获取算法验证心率流（工厂模式）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的算法验证心率数据（工厂模式专用）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getVerificationHrStream(deviceId).listen((data) {
  ///   print('心率: ${data.hr}, HRV: ${data.hrv}');
  /// });
  /// ```
  Stream<VerificationHrData> getVerificationHrStream(String deviceId) {
    return getDevice(deviceId).getVerificationHrStream();
  }

  /// 获取算法验证血氧流（工厂模式）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的算法验证血氧数据（工厂模式专用）
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getVerificationSpo2Stream(deviceId).listen((data) {
  ///   print('血氧: ${data.spo2}%');
  /// });
  /// ```
  Stream<VerificationSpo2Data> getVerificationSpo2Stream(String deviceId) {
    return getDevice(deviceId).getVerificationSpo2Stream();
  }

  /// 获取实时陀螺仪数据流（工厂模式）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时陀螺仪数据（分帧传输，SDK 自动重组）
  ///
  /// **注意**: Gyro 数据仅在工厂模式下有效
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getGyroDataStream(deviceId).listen((gyroData) {
  ///   print('Gyro 样本数: ${gyroData.samples.length}');
  ///   for (var sample in gyroData.samples) {
  ///     print('X: ${sample.gyroX}, Y: ${sample.gyroY}, Z: ${sample.gyroZ}');
  ///   }
  /// });
  /// ```
  Stream<GyroData> getGyroDataStream(String deviceId) {
    return getDevice(deviceId).getGyroDataStream();
  }

  /// 获取实时四元数数据流（工厂模式）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 监听设备主动推送的实时四元数姿态数据（分帧传输，SDK 自动重组）
  ///
  /// **注意**: SFLP 数据仅在工厂模式下有效
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.getSflpDataStream(deviceId).listen((sflpData) {
  ///   print('SFLP 样本数: ${sflpData.samples.length}');
  ///   for (var sample in sflpData.samples) {
  ///     print('X: ${sample.sflpX}, Y: ${sample.sflpY}, Z: ${sample.sflpZ}, W: ${sample.sflpW}');
  ///   }
  /// });
  /// ```
  Stream<SflpData> getSflpDataStream(String deviceId) {
    return getDevice(deviceId).getSflpDataStream();
  }

  // ============================= 历史数据同步 ==================================
  Stream<HistoryMeasurement> syncHistoryMeasurements(String deviceId) {
    return getDevice(deviceId).syncHistoryMeasurements();
  }

  Stream<HistorySport> syncHistorySportsRecords(String deviceId) {
    return getDevice(deviceId).syncHistorySportsRecords();
  }

  Stream<HistoryActivity> syncHistoryActivities(String deviceId) {
    return getDevice(deviceId).syncHistoryActivities();
  }

  // =============================== 系统控制 ===================================

  /// 重启设备
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.rebootDevice(deviceId);
  /// ```
  Future<void> rebootDevice(String deviceId) async {
    return getDevice(deviceId).rebootDevice();
  }

  /// 恢复出厂设置
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.factoryReset(deviceId);
  /// ```
  Future<void> factoryReset(String deviceId) async {
    return getDevice(deviceId).factoryReset();
  }

  /// 进入飞行模式
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// AlloopBlue.instance.enterFlightMode(deviceId);
  /// ```
  Future<void> enterFlightMode(String deviceId) async {
    return getDevice(deviceId).enterFlightMode();
  }

  // ============================== 工厂测试 =====================================

  /// 退出工厂模式
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.factoryExit(deviceId);
  /// print('已退出工厂模式');
  /// ```
  Future<FactoryCommandResult> factoryExit(String deviceId) async {
    return await getDevice(deviceId).factoryExit();
  }

  /// 进入船运模式
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.factoryEnterShipping(deviceId);
  /// print('已进入船运模式');
  /// ```
  Future<FactoryCommandResult> factoryEnterShipping(String deviceId) async {
    return await getDevice(deviceId).factoryEnterShipping();
  }

  /// 设置设备状态（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 设备状态设置请求
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.factorySetDeviceStatus(
  ///   deviceId,
  ///   FactoryStatusRequest.idle(), // 进入空闲状态
  /// );
  /// ```
  Future<FactoryCommandResult> factorySetDeviceStatus(
    String deviceId,
    FactoryStatusRequest request,
  ) async {
    return await getDevice(deviceId).factorySetDeviceStatus(request);
  }

  /// PPG 传感器测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] PPG 测试请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动 PPG 数据上传（100Hz，心率模式）
  /// await AlloopBlue.instance.factoryTestPpg(
  ///   deviceId,
  ///   FactoryPpgRequest.hrData100Hz(),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestPpg(
    String deviceId,
    FactoryPpgRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestPpg(request);
  }

  /// 加速度传感器测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 加速度测试请求
  /// [factor] XYZ三轴校准值（仅在设置校准参数时需要）
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动加速度数据上传
  /// await AlloopBlue.instance.factoryTestAcc(
  ///   deviceId,
  ///   FactoryAccRequest.dataUpload(),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestAcc(
    String deviceId,
    FactoryAccRequest request, {
    List<int>? factor,
  }) async {
    return await getDevice(deviceId).factoryTestAcc(request, factor: factor);
  }

  /// 陀螺仪传感器测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 陀螺仪测试请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 关闭陀螺仪模块
  /// await AlloopBlue.instance.factoryTestGyro(
  ///   deviceId,
  ///   FactoryGyroRequest.close(),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestGyro(
    String deviceId,
    FactoryGyroRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestGyro(request);
  }

  /// 四元数传感器测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 四元数测试请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动四元数数据上传
  /// await AlloopBlue.instance.factoryTestQuaternion(
  ///   deviceId,
  ///   FactoryQuaternionRequest.dataUpload(),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestQuaternion(
    String deviceId,
    FactoryQuaternionRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestQuaternion(request);
  }

  /// LED 灯测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] LED 测试请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 第0个灯常亮
  /// await AlloopBlue.instance.factoryTestLed(
  ///   deviceId,
  ///   FactoryLedRequest(ledIndex: 0, status: FactoryLedStatus.on),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestLed(
    String deviceId,
    FactoryLedRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestLed(request);
  }

  /// 电量测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 电量测试请求（可选，默认查询当前电量）
  ///
  /// **注意**：
  /// - 默认查询电量信息（testCommand=0x00）是**安全的**，不会损坏设备
  /// - ADC 校准（0x01）和充电电流设置（0x02）是**危险指令**，请谨慎使用
  /// - 危险指令仅供生产线或实验室环境使用
  ///
  /// 使用示例：
  /// ```dart
  /// // 安全查询（默认）
  /// final result = await AlloopBlue.instance.factoryTestBattery(deviceId);
  /// print('电压: ${result.voltage} mV');
  /// print('电量: ${result.batteryLevel}%');
  /// ```
  Future<BatteryTestResponse> factoryTestBattery(
    String deviceId, [
    FactoryBatteryRequest? request,
  ]) async {
    return await getDevice(deviceId).factoryTestBattery(request);
  }

  /// 充放电测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 充放电测试请求
  ///
  /// **注意**：强制充放电指令需要设备处于对应状态才能生效
  ///
  /// 使用示例：
  /// ```dart
  /// // 强制启动充电
  /// await AlloopBlue.instance.factoryTestCharge(
  ///   deviceId,
  ///   FactoryChargeRequest.forceStart(),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestCharge(
    String deviceId,
    FactoryChargeRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestCharge(request);
  }

  /// 查询设备温度（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// final temp = await AlloopBlue.instance.factoryQueryTemperature(deviceId);
  /// print('温度A: ${temp.tempA}°C');
  /// print('温度B: ${temp.tempB}°C');
  /// ```
  Future<FactoryTemperatureResponse> factoryQueryTemperature(
    String deviceId,
  ) async {
    return await getDevice(deviceId).factoryQueryTemperature();
  }

  /// 烧录设备信息（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 烧录请求
  ///
  /// **注意**：仅供生产线使用
  ///
  /// 使用示例：
  /// ```dart
  /// // 烧录 SN 码
  /// await AlloopBlue.instance.factoryBurnInfo(
  ///   deviceId,
  ///   FactoryBurnRequest.sn('SN123456789'),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryBurnInfo(
    String deviceId,
    FactoryBurnRequest request,
  ) async {
    return await getDevice(deviceId).factoryBurnInfo(request);
  }

  /// 验证设备信息（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 验证请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 验证 MAC 码
  /// final result = await AlloopBlue.instance.factoryVerifyInfo(
  ///   deviceId,
  ///   FactoryVerifyRequest.mac(),
  /// );
  /// print('验证状态: ${result.isSuccess}');
  /// ```
  Future<FactoryCommandResult> factoryVerifyInfo(
    String deviceId,
    FactoryVerifyRequest request,
  ) async {
    return await getDevice(deviceId).factoryVerifyInfo(request);
  }

  /// 蓝牙载波测试（工厂模式专用）
  ///
  /// [deviceId] 设备 ID
  /// [request] 蓝牙载波测试请求
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动载波测试（频段20，持续30秒）
  /// await AlloopBlue.instance.factoryTestBluetoothCarrier(
  ///   deviceId,
  ///   FactoryBluetoothCarrierRequest(
  ///     channel: 20,
  ///     stayTime: 30,
  ///   ),
  /// );
  /// ```
  Future<FactoryCommandResult> factoryTestBluetoothCarrier(
    String deviceId,
    FactoryBluetoothCarrierRequest request,
  ) async {
    return await getDevice(deviceId).factoryTestBluetoothCarrier(request);
  }

  // ============================== 设备配置参数 =================================

  /// 查询测量间隔
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [MeasurementInterval.normal] 正常模式（2.5min心率 + 5min血氧，3-5天续航）
  /// - [MeasurementInterval.eco] 节能模式（15min心率 + 30min血氧，7-10天续航）
  ///
  /// 使用示例：
  /// ```dart
  /// final interval = await AlloopBlue.instance.getMeasurementInterval(deviceId);
  /// print('当前测量间隔: ${interval.getModeName()}');
  /// ```
  Future<MeasurementInterval> getMeasurementInterval(String deviceId) async {
    return getDevice(deviceId).getMeasurementInterval();
  }

  /// 设置测量间隔
  ///
  /// [deviceId] 设备 ID
  /// [interval] 测量间隔模式
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setMeasurementInterval(deviceId, interval: MeasurementInterval.eco);
  /// ```
  Future<void> setMeasurementInterval(
    String deviceId, {
    required MeasurementInterval interval,
  }) async {
    return getDevice(deviceId).setMeasurementInterval(interval);
  }

  /// 查询用户信息
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [UserInfo] 用户信息
  ///
  /// 使用示例：
  /// ```dart
  /// final userInfo = await AlloopBlue.instance.getUserInfo(deviceId);
  /// print('用户信息: $userInfo');
  /// ```
  Future<UserInfo> getUserInfo(String deviceId) async {
    return getDevice(deviceId).getUserInfo();
  }

  /// 设置用户信息
  ///
  /// [deviceId] 设备 ID
  /// [userInfo] 用户信息请求
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setUserInfo(
  ///   deviceId,
  ///   userInfo: UserInfoRequest(
  ///     name: '新用户名',
  ///     age: 30,
  ///     gender: Gender.male,
  ///   ),
  /// );
  /// ```
  Future<void> setUserInfo(
    String deviceId, {
    required UserInfoRequest userInfo,
  }) async {
    return getDevice(deviceId).setUserInfo(userInfo);
  }

  /// 查询 OSA 监测计划状态
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [OsaStatus.off] 监测计划关闭
  /// - [OsaStatus.monitoring] 正在监测中
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await AlloopBlue.instance.getOsaMonitoringStatus(deviceId);
  /// print('OSA 监测状态: ${status.getStatusName()}');
  /// ```
  Future<OsaStatus> getOsaMonitoringStatus(String deviceId) async {
    return getDevice(deviceId).getOsaMonitoringStatus();
  }

  /// 设置 OSA 监测计划
  ///
  /// [deviceId] 设备 ID
  /// [enable] 是否启用 OSA 监测计划
  /// [forceClose] 是否强制关闭监测计划（仅在 [enable] 为 false 时有效）
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setOsaMonitoring(
  ///   deviceId,
  ///   enable: true,
  /// );
  /// ```
  Future<void> setOsaMonitoring(
    String deviceId, {
    required bool enable,
    bool forceClose = false,
  }) async {
    return getDevice(
      deviceId,
    ).setOsaMonitoring(enable: enable, forceClose: forceClose);
  }

  /// 查询自适应运动监测计划状态
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [AdaptiveSportsStatus.off] 监测计划关闭
  /// - [AdaptiveSportsStatus.monitoring] 正在监测中
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await AlloopBlue.instance.getSportsMonitoringStatus(deviceId);
  /// print('自适应运动监测状态: ${status.getStatusName()}');
  /// ```
  Future<AdaptiveSportsStatus> getSportsMonitoringStatus(
    String deviceId,
  ) async {
    return getDevice(deviceId).getSportsMonitoringStatus();
  }

  /// 设置自适应运动监测计划
  ///
  /// [deviceId] 设备 ID
  /// [enable] 是否启用自适应运动监测计划
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setSportsMonitoring(
  ///   deviceId,
  ///   enable: true,
  /// );
  /// ```
  Future<void> setSportsMonitoring(
    String deviceId, {
    required bool enable,
  }) async {
    return getDevice(deviceId).setSportsMonitoring(enable);
  }

  /// 查询 IDAC 配置
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [IdacConfig] IDAC 配置
  ///
  /// 使用示例：
  /// ```dart
  /// final idacConfig = await AlloopBlue.instance.getIdacConfig(deviceId);
  /// print('IDAC 配置: $idacConfig');
  /// ```
  Future<IdacConfig> getIdacConfig(String deviceId) async {
    return getDevice(deviceId).getIdacConfig();
  }

  /// 设置 IDAC 配置
  ///
  /// [deviceId] 设备 ID
  /// [config] IDAC 配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setIdacConfig(
  ///   deviceId,
  ///   config: IdacConfig(
  ///     idacEnabled: true,
  ///     idacMode: IdacMode.auto,
  ///   ),
  /// );
  /// ```
  Future<void> setIdacConfig(
    String deviceId, {
    required IdacConfig config,
  }) async {
    return getDevice(deviceId).setIdacConfig(config);
  }

  /// 查询 LED IDAC 状态
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [LedIdac] LED IDAC 状态
  ///
  /// 使用示例：
  /// ```dart
  /// final ledIdac = await AlloopBlue.instance.getLedIdac(deviceId);
  /// print('LED IDAC 状态: $ledIdac');
  /// ```
  Future<LedIdac> getLedIdac(String deviceId) async {
    return getDevice(deviceId).getLedIdac();
  }

  /// 设置 LED IDAC 状态
  ///
  /// [deviceId] 设备 ID
  /// [ledIdac] LED IDAC 状态
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setLedIdac(
  ///   deviceId,
  ///   ledIdac: LedIdac(
  ///     enabled: true,
  ///     mode: LedIdacMode.auto,
  ///   ),
  /// );
  /// ```
  Future<void> setLedIdac(String deviceId, {required LedIdac ledIdac}) async {
    return getDevice(deviceId).setLedIdac(ledIdac);
  }

  /// 查询 LED 当前电流
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [LedCurrent] LED 当前电流
  ///
  /// 使用示例：
  /// ```dart
  /// final ledCurrent = await AlloopBlue.instance.getLedCurrent(deviceId);
  /// print('LED 当前电流: $ledCurrent');
  /// ```
  Future<LedCurrent> getLedCurrent(String deviceId) async {
    return getDevice(deviceId).getLedCurrent();
  }

  /// 设置 LED 当前电流
  ///
  /// [deviceId] 设备 ID
  /// [ledCurrent] LED 当前电流
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setLedCurrent(
  ///   deviceId,
  ///   ledCurrent: LedCurrent(
  ///     current: 100,
  ///   ),
  /// );
  /// ```
  Future<void> setLedCurrent(
    String deviceId, {
    required LedCurrent ledCurrent,
  }) async {
    return getDevice(deviceId).setLedCurrent(ledCurrent);
  }

  /// 查询 TIA 配置
  ///
  /// [deviceId] 设备 ID
  ///
  /// **返回值**:
  /// - [TiaConfig] TIA 配置
  ///
  /// 使用示例：
  /// ```dart
  /// final tiaConfig = await AlloopBlue.instance.getTiaConfig(deviceId);
  /// print('TIA 配置: $tiaConfig');
  /// ```
  Future<TiaConfig> getTiaConfig(String deviceId) async {
    return getDevice(deviceId).getTiaConfig();
  }

  /// 设置 TIA 配置
  ///
  /// [deviceId] 设备 ID
  /// [tiaConfig] TIA 配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.setTiaConfig(
  ///   deviceId,
  ///   tiaConfig: TiaConfig(
  ///     tiaEnabled: true,
  ///     tiaMode: TiaMode.auto,
  ///   ),
  /// );
  /// ```
  Future<void> setTiaConfig(
    String deviceId, {
    required TiaConfig tiaConfig,
  }) async {
    return getDevice(deviceId).setTiaConfig(tiaConfig);
  }
}
