import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue/src/core/managers/business/device_config_manager.dart';
import 'package:alloop_blue/src/core/managers/business/device_status_manager.dart';
import 'package:alloop_blue/src/core/managers/business/factory_test_manager.dart';
import 'package:alloop_blue/src/core/managers/business/history_data_manager.dart';
import 'package:alloop_blue/src/core/managers/business/measurement_manager.dart';
import 'package:alloop_blue/src/core/managers/business/realtime_data_manager.dart';
import 'package:alloop_blue/src/core/managers/business/session_manager.dart';
import 'package:alloop_blue/src/core/managers/business/system_control_manager.dart';
import 'package:alloop_blue/src/core/managers/connect/ble_device_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/core/managers/business/frame_loss_tracker.dart';

/// Alloop 设备实例
///
/// 代表一个 Alloop 蓝牙设备，提供所有设备级别的操作
///
/// 注意：此类的实例由 AlloopBlue SDK 管理，不应直接创建
class AlloopDevice {
  /// 底层蓝牙设备信息
  final BleDevice _device;

  final BleDeviceManager _deviceManager;
  final AlloopProtocolHandler _protocolHandler;
  final SessionManager _sessionManager;
  final DeviceStatusManager _deviceStatusManager;
  final DeviceConfigManager _deviceConfigManager;
  final MeasurementManager _measurementManager;
  final RealtimeDataManager _realtimeDataManager;
  final FactoryTestManager _factoryTestManager;
  final SystemControlManager _systemControlManager;
  final HistoryDataManager _historyDataManager;

  AlloopDevice({
    required BleDevice device,
    required BleDeviceManager deviceManager,
    required AlloopProtocolHandler protocolHandler,
    required SessionManager sessionManager,
    required DeviceStatusManager deviceStatusManager,
    required DeviceConfigManager deviceConfigManager,
    required RealtimeDataManager realtimeDataManager,
    required MeasurementManager measurementManager,
    required FactoryTestManager factoryTestManager,
    required SystemControlManager systemControlManager,
    required HistoryDataManager historyDataManager,
  }) : _device = device,
       _deviceManager = deviceManager,
       _protocolHandler = protocolHandler,
       _sessionManager = sessionManager,
       _deviceStatusManager = deviceStatusManager,
       _deviceConfigManager = deviceConfigManager,
       _measurementManager = measurementManager,
       _realtimeDataManager = realtimeDataManager,
       _factoryTestManager = factoryTestManager,
       _systemControlManager = systemControlManager,
       _historyDataManager = historyDataManager;

  // ============================== 设备信息 ====================================

  /// 设备 ID
  String get id => _device.id;

  /// 设备名称
  String get name => _device.name;

  /// 设备 RSSI（信号强度）
  int get rssi => _device.rssi;

  /// MAC 地址
  ///
  /// - Android: 始终可用（等于 deviceId）
  /// - iOS: 连接后可用（从设备特征读取）
  Future<String?> getMacAddress() async {
    if (!ByteUtils.isIosUuidFormat(id)) return id; // Android 的 id 就是 MAC
    DeviceInfo info = await getDeviceInfo();
    return info.macAddress;
  }

  /// 设备信息（Device Information Service 0x180A）
  ///
  Future<DeviceInfo> getDeviceInfo() async {
    _ensureConnected();

    return await _deviceManager.getDeviceInfo(id);
  }

  // ============================== 连接状态 ====================================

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

  // ============================== 状态检查辅助方法 ==============================

  /// 确保设备已连接
  ///
  /// 如果设备未连接，抛出 [StateError]
  void _ensureConnected() {
    if (!isConnected) {
      throw StateError('Device not connected');
    }
  }

  /// 确保设备已连接且已授权
  ///
  /// 如果设备未连接或未授权，抛出 [StateError]
  void _ensureConnectedAndAuthorized() {
    _ensureConnected();
    if (!isAuthorized) {
      throw StateError('Device not authorized');
    }
  }

  // ============================== 连接管理 ====================================

  /// 连接并授权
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
  /// final authResponse = await device.connect();
  ///
  /// print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
  /// ```
  Future<AuthResponse> connect({BleConnectionConfig? config}) async {
    await _connect(config);
    return await _authorize();
  }

  /// 连接设备
  ///
  /// [config] 连接配置（可选）
  ///
  /// 连接成功后会自动：
  /// 1. 发现服务
  /// 2. 读取设备信息（含 MAC）并缓存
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
  Future<void> _connect([BleConnectionConfig? config]) async {
    // 1. 连接设备
    await _deviceManager.connect(id, config);

    // 2. 创建设备绑定（Android 需要，避免订阅通知时触发配对）
    //    在订阅通知之前完成绑定，可以避免授权流程被配对过程中断
    try {
      await _deviceManager.createBond(_device.id);
    } catch (e) {
      // 绑定失败不应该阻止连接流程，只记录日志
      BleLogger.w('AlloopDevice', 'Failed to create bond: $e');
    }

    // 3. 初始化协议通知监听
    await _protocolHandler.initDeviceNotifications(_device.id);
  }

  /// 断开连接
  Future<void> disconnect() async {
    // 1. 清除设备状态管理器资源
    await _deviceStatusManager.clearDevice(_device.id);

    // 2. 清除实时数据管理器资源
    await _realtimeDataManager.clearDevice(_device.id);

    // 3. 取消协议通知监听
    await _protocolHandler.cancelDeviceNotifications(_device.id);

    // 4. 断开设备
    await _deviceManager.disconnect(_device.id);

    // 5. 清除授权状态
    _sessionManager.clearAuthStatus(_device.id);
  }

  // ================================ 授权 =====================================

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
  Future<AuthResponse> _authorize() async {
    _ensureConnected();

    final mac = await getMacAddress();
    if (mac == null) {
      throw StateError(
        'MAC address not available. '
        'Please ensure the device is connected and MAC address is resolved.',
      );
    }

    return await _sessionManager.authorize(_device.id, mac);
  }

  // ============================== 用户绑定 ====================================

  /// 绑定用户信息到设备（协议层 0x03）
  ///
  /// ⚠️ 注意区分:
  /// - **蓝牙配对 (Bluetooth Bonding)**: 系统级加密连接，永久保存
  /// - **用户绑定 (User Binding)**: 应用级用户信息绑定（此方法）
  ///
  /// 根据协议 7.3 节，当设备处于"待绑定"状态时需要发送绑定请求
  ///
  /// [request] 绑定请求参数，包含用户信息
  ///
  /// 返回 true 表示绑定成功
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await device.authorize();
  /// if (authResponse.needBind) {
  ///   final request = BindingRequest(
  ///     userId: 12345,
  ///     gender: Gender.male,
  ///     age: 30,
  ///     weight: 70.5,
  ///     height: 175,
  ///   );
  ///   final success = await device.bindUser(request: request);
  /// }
  /// ```
  Future<bool> bindUser({required BindingRequest request}) async {
    _ensureConnectedAndAuthorized();

    return await _sessionManager.bindUser(_device.id, request: request);
  }

  // ============================== 工作模式 ====================================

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
    _ensureConnectedAndAuthorized();

    return await _sessionManager.setWorkMode(
      _device.id,
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );
  }

  // ============================== 组合便捷方法 =================================

  /// 连接、授权并设置工作模式（完整初始化）
  ///
  /// [config] 连接配置（可选）
  /// [mode] 工作模式，默认正常模式
  /// [heartbeatInterval] 心跳间隔（单位 30 秒），0 表示无心跳
  ///
  /// 完整的设备初始化流程：
  /// 1. 连接&授权设备
  /// 2. 设置工作模式（同步时间）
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
    // 1. 连接授权
    final authResponse = await connect(config: config);

    // 2. 设置工作模式（同步时间）
    final workModeResponse = await setWorkMode(
      mode: mode,
      heartbeatInterval: heartbeatInterval,
    );

    return (authResponse, workModeResponse);
  }

  // ============================== 设备状态管理 =================================

  /// 查询设备状态
  ///
  /// 根据协议 7.6 节，主动查询设备的实时状态信息，包括：
  /// - 电量、步数、温度、电压等硬件信息
  /// - 设备状态（绑定、空闲、佩戴、测量、在仓等）
  /// - 历史数据标志位
  /// - 充电仓状态
  ///
  /// 返回 [DeviceStatus] 对象
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await device.queryDeviceStatus();
  /// print('电量: ${status.batteryLevel}%');
  /// print('步数: ${status.steps}');
  /// print('设备状态: ${status.deviceState}');
  /// ```
  Future<DeviceStatus> queryDeviceStatus() async {
    _ensureConnectedAndAuthorized();

    return await _deviceStatusManager.queryDeviceStatus(_device.id);
  }

  /// 设备状态流
  ///
  /// 返回设备状态的响应式流，包含：
  /// - 主动查询的响应
  /// - 设备主动上报的状态同步（0x10）
  ///
  /// 使用示例：
  /// ```dart
  /// device.deviceStatusStream.listen((status) {
  ///   print('电量: ${status.batteryLevel}%');
  ///   print('状态: ${status.deviceState}');
  /// });
  /// ```
  Stream<DeviceStatus> get deviceStatusStream {
    return _deviceStatusManager.getDeviceStatusStream(_device.id);
  }

  /// 事件状态流
  ///
  /// 返回设备事件的响应式流，包含：
  /// - 错误/警告事件（充电错误、硬件故障等）
  /// - 通知事件（久坐提醒、电量不足等）
  ///
  /// 使用示例：
  /// ```dart
  /// device.eventStatusStream.listen((event) {
  ///   if (event.hasError) {
  ///     print('错误: ${event.errorDescription}');
  ///     if (event.isHardwareFault) {
  ///       showAlert('硬件故障，请联系售后');
  ///     }
  ///   }
  ///   if (event.hasNotification) {
  ///     print('通知: ${event.notificationDescription}');
  ///     showNotification(event.notificationDescription);
  ///   }
  /// });
  /// ```
  Stream<EventStatus> get eventStatusStream {
    return _deviceStatusManager.getEventStatusStream(_device.id);
  }

  // ============================== 测量控制管理 =================================

  /// 启动心率测量
  ///
  /// 根据协议 § 7.6 Cmd=0x01，启动实时心率点测模式。
  ///
  /// **注意**：
  /// - 如果当前处于运动模式，则点测不生效
  /// - 蓝牙断开后会自动停止点测模式
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startHeartRateMeasurement();
  /// print('心率测量已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败（设备在仓、已在运动模式等）
  /// - [StateError] 设备未连接或未授权
  Future<void> startHeartRateMeasurement() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startHeartRateMeasurement(_device.id);
  }

  /// 启动血氧测量
  ///
  /// 根据协议 § 7.6 Cmd=0x02，启动实时血氧点测模式。
  ///
  /// **注意**：
  /// - 如果当前处于运动模式，则点测不生效
  /// - 蓝牙断开后会自动停止点测模式
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startBloodOxygenMeasurement();
  /// print('血氧测量已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startBloodOxygenMeasurement() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startBloodOxygenMeasurement(_device.id);
  }

  /// 启动运动模式
  ///
  /// 根据协议 § 7.6 Cmd=0x03，启动运动模式测量。
  ///
  /// **参数说明**：
  /// - [type] 运动类型（户外跑步、户外步行、室内跑步、户外骑行、室内动感单车）
  /// - [timeoutHours] 断连超时时间（小时），范围 0.5-8h，默认 4h
  ///
  /// **注意**：
  /// - 运动模式期间，点测模式不生效
  /// - 停止测量会退出运动模式
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startSportMode(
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
    SportType type, {
    double timeoutHours = 4.0,
  }) async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startSportMode(
      _device.id,
      type,
      timeoutHours: timeoutHours,
    );
  }

  /// 启动 OSAS 监测模式
  ///
  /// 根据协议 § 7.6 Cmd=0x04，启动睡眠呼吸暂停综合症（OSAS）监测模式。
  ///
  /// **注意**：
  /// - 蓝牙断开后会自动停止 OSAS 监测
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startOsasMonitoring();
  /// print('OSAS 监测已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败（低电量、存储已满等）
  /// - [StateError] 设备未连接或未授权
  Future<void> startOsasMonitoring() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startOsasMonitoring(_device.id);
  }

  /// 停止测量
  ///
  /// 根据协议 § 7.6 Cmd=0x00，停止当前的测量模式。
  ///
  /// **注意**：如果当前处于运动模式，停止测量会退出运动模式。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.stopMeasurement();
  /// print('测量已停止');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 停止失败
  /// - [StateError] 设备未连接或未授权
  Future<void> stopMeasurement() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.stopMeasurement(_device.id);
  }

  // ============================== 测量控制管理 -- 工厂模式 ======================

  /// 启动工厂心率验证测量（Cmd=0x12）
  ///
  /// **工厂模式专用**，用于心率算法验证。
  ///
  /// [activityType] 活动类型（正常睡眠、户外跑步、户外步行、室内跑步、户外骑行）
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startFactoryHeartRateVerification(ActivityType.outdoorRunning);
  /// print('工厂心率验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryHeartRateVerification(
    ActivityType activityType,
  ) async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startFactoryHeartRateVerification(
      _device.id,
      activityType,
    );
  }

  /// 启动工厂血氧验证测量（Cmd=0x11）
  ///
  /// **工厂模式专用**，用于血氧算法验证，会实时上传 PPG 和三轴数据以及测量结果。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startFactoryBloodOxygenVerification();
  /// print('工厂血氧验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryBloodOxygenVerification() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startFactoryBloodOxygenVerification(_device.id);
  }

  /// 启动工厂血氧免心率验证测量（Cmd=0x13）
  ///
  /// **工厂模式专用**，用于血氧算法验证（不包含心率测量）。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startFactoryBloodOxygenWithoutHR();
  /// print('工厂血氧（免心率）验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryBloodOxygenWithoutHR() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startFactoryBloodOxygenWithoutHR(_device.id);
  }

  /// 启动工厂 OSA 验证测量（Cmd=0x14）
  ///
  /// **工厂模式专用**，用于 OSA（阻塞性睡眠呼吸暂停）算法验证。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startFactoryOsaVerification();
  /// print('工厂 OSA 验证已启动');
  /// ```
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [StateError] 设备未连接或未授权
  Future<void> startFactoryOsaVerification() async {
    _ensureConnectedAndAuthorized();

    await _measurementManager.startFactoryOsaVerification(_device.id);
  }

  // ============================== 实时数据流 ==================================

  /// 获取实时测量结果流
  ///
  /// 监听设备主动推送的实时测量结果（心率、血氧）
  ///
  /// **支持的测量类型**:
  /// - type = 0x00: 心率测量结果
  /// - type = 0x01: 血氧测量结果
  ///
  /// **注意事项**:
  /// - 仅在点测模式下有效
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getMeasurementResultStream().listen((result) {
  ///   if (result.type == 0x00) {
  ///     print('心率: ${result.hr} bpm, 置信度: ${result.conf}');
  ///   } else if (result.type == 0x01) {
  ///     print('血氧: ${result.spo2}%');
  ///   }
  /// });
  /// ```
  Stream<MeasurementResult> getMeasurementResultStream() {
    return _realtimeDataManager.getMeasurementResultStream(id);
  }

  /// 获取实时运动记录流
  ///
  /// 监听设备在运动模式下主动推送的实时运动数据
  ///
  /// **数据内容**:
  /// - 心率、步数、活动当量、置信度等
  ///
  /// **注意事项**:
  /// - 仅在运动模式下有效
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getSportRecordStream().listen((record) {
  ///   print('运动数据: HR=${record.hr}, 步数=${record.steps}');
  /// });
  /// ```
  Stream<SportRecord> getSportRecordStream() {
    return _realtimeDataManager.getSportRecordStream(id);
  }

  /// 获取离线OSA数据流
  ///
  /// 离线OSA数据属于历史数据，但工作方式类似实时数据推送（协议 0x48）
  ///
  /// **重要说明**：
  /// - 需要通过启动OSAS监测模式触发（startOsasMonitoring()）
  /// - **无需应答**：监听到0x48时不需要发送0xC8，避免影响同步效率
  ///
  /// 使用示例:
  /// ```dart
  /// /// 先启动OSAS监测模式触发离线数据同步
  /// await device.startOsasMonitoring();
  ///
  /// /// 监听离线OSA数据
  /// device.getOfflineOsaDataStream().listen((osaData) {
  ///   print('剩余PPG条数: ${osaData.restLen}');
  ///   print('起始UTC: ${DateTime.fromMillisecondsSinceEpoch(osaData.startUtc * 1000)}');
  ///
  ///   for (final spo2Data in osaData.spo2Data) {
  ///     print('血氧: ${spo2Data.spo2}%');
  ///
  ///     for (final ppgSample in spo2Data.ppgSamples) {
  ///       print('PPG - G: ${ppgSample.ledG}, RedAmb: ${ppgSample.ledRedAmb}, IR: ${ppgSample.ledIr}');
  ///     }
  ///   }
  /// });
  /// ```
  Stream<OfflineOsaData> getOfflineOsaDataStream() {
    return _realtimeDataManager.getOfflineOsaDataStream(id);
  }

  /// 获取实时 PPG 数据流（分帧）
  ///
  /// 监听设备主动推送的 PPG 原始数据
  ///
  /// **数据内容**:
  /// - 绿光、红光、红外 PPG 信号
  /// - IDAC 值、时间戳等
  ///
  /// **注意事项**:
  /// - 数据采用分帧传输，SDK 自动完成重组
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getPpgDataStream().listen((ppgData) {
  ///   print('PPG 样本数: ${ppgData.samples.length}');
  ///   for (var sample in ppgData.samples) {
  ///     print('绿光: ${sample.ledG}, 红光: ${sample.ledRedAmb}');
  ///   }
  /// });
  /// ```
  Stream<PpgData> getPpgDataStream() {
    return _realtimeDataManager.getPpgDataStream(id);
  }

  /// 获取实时加速度数据流（分帧）
  ///
  /// 监听设备主动推送的加速度传感器数据
  ///
  /// **数据内容**:
  /// - X、Y、Z 轴加速度值
  /// - 时间戳
  ///
  /// **注意事项**:
  /// - 数据采用分帧传输，SDK 自动完成重组
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getAccDataStream().listen((accData) {
  ///   print('ACC 样本数: ${accData.samples.length}');
  ///   for (var sample in accData.samples) {
  ///     print('X: ${sample.accelX}, Y: ${sample.accelY}, Z: ${sample.accelZ}');
  ///   }
  /// });
  /// ```
  Stream<AccData> getAccDataStream() {
    return _realtimeDataManager.getAccDataStream(id);
  }

  /// 获取算法验证心率流（工厂模式）
  ///
  /// 监听工厂模式下的算法验证心率数据
  ///
  /// **数据内容**:
  /// - 心率、HRV、呼吸率、活动类型等
  /// - Debug note 信息（如果设备开启）
  ///
  /// **注意事项**:
  /// - 仅在工厂模式下有效
  /// - 用于算法验证和调试
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getVerificationHrStream().listen((data) {
  ///   print('验证心率: ${data.hr}, HRV: ${data.hrv}');
  /// });
  /// ```
  Stream<VerificationHrData> getVerificationHrStream() {
    return _realtimeDataManager.getVerificationHrStream(id);
  }

  /// 获取算法验证血氧流（工厂模式）
  ///
  /// 监听工厂模式下的算法验证血氧数据
  ///
  /// **数据内容**:
  /// - 血氧值、测量状态等
  ///
  /// **注意事项**:
  /// - 仅在工厂模式下有效
  /// - 用于算法验证和调试
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getVerificationSpo2Stream().listen((data) {
  ///   print('验证血氧: ${data.spo2}%');
  /// });
  /// ```
  Stream<VerificationSpo2Data> getVerificationSpo2Stream() {
    return _realtimeDataManager.getVerificationSpo2Stream(id);
  }

  /// 获取实时陀螺仪数据流（分帧，工厂模式）
  ///
  /// 监听工厂模式下设备主动推送的陀螺仪数据
  ///
  /// **数据内容**:
  /// - X、Y、Z 轴角速度值
  /// - 时间戳
  ///
  /// **注意事项**:
  /// - 仅在工厂模式下有效
  /// - 数据采用分帧传输，SDK 自动完成重组
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getGyroDataStream().listen((gyroData) {
  ///   print('Gyro 样本数: ${gyroData.samples.length}');
  ///   for (var sample in gyroData.samples) {
  ///     print('X: ${sample.gyroX}, Y: ${sample.gyroY}, Z: ${sample.gyroZ}');
  ///   }
  /// });
  /// ```
  Stream<GyroData> getGyroDataStream() {
    return _realtimeDataManager.getGyroDataStream(id);
  }

  /// 获取实时四元数数据流（分帧，工厂模式）
  ///
  /// 监听工厂模式下设备主动推送的四元数（SFLP）数据
  ///
  /// **数据内容**:
  /// - X、Y、Z、W 四元数分量
  /// - 时间戳
  ///
  /// **注意事项**:
  /// - 仅在工厂模式下有效
  /// - 数据采用分帧传输，SDK 自动完成重组
  /// - 流采用懒加载机制，首次订阅时才创建
  ///
  /// 使用示例：
  /// ```dart
  /// device.getSflpDataStream().listen((sflpData) {
  ///   print('SFLP 样本数: ${sflpData.samples.length}');
  ///   for (var sample in sflpData.samples) {
  ///     print('Quaternion: X=${sample.sflpX}, Y=${sample.sflpY}, Z=${sample.sflpZ}, W=${sample.sflpW}');
  ///   }
  /// });
  /// ```
  Stream<SflpData> getSflpDataStream() {
    return _realtimeDataManager.getSflpDataStream(id);
  }

  // ============================== 历史数据同步 =================================

  /// 同步历史测量信息（心率/血氧）
  ///
  /// 从设备同步历史测量记录，返回一个 Stream，逐条推送数据。
  /// SDK 会根据数据量自动选择最优传输模式：
  /// - **< 50 条**：普通模式（逐条确认，数据立即推送到 Stream）
  /// - **≥ 50 条**：连续模式（批量传输 + 丢包检测，完成后按序推送到 Stream）
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.19, 协议03 § 7.24-7.25
  /// - 设备上报：0x40 (historyMeasurementsSync)
  /// - APP 确认：0xC0 (historyMeasurementsSyncResponse)
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **数据内容**:
  /// - 时间戳、心率、血氧、HRV、呼吸率、活动当量等
  ///
  /// **注意事项**:
  /// - ⚠️ 同步期间请保持蓝牙连接稳定
  /// - ⚠️ 同步完成后设备会自动清除历史数据
  /// - ✅ 支持丢包重传机制（连续模式下，最多重传 3 次）
  ///
  /// 使用示例：
  /// ```dart
  /// // 逐条处理
  /// device.syncHistoryMeasurements().listen(
  ///   (measurement) {
  ///     print('心率: ${measurement.hr}, 血氧: ${measurement.spo2}');
  ///   },
  ///   onDone: () => print('同步完成'),
  ///   onError: (e) => print('同步失败: $e'),
  /// );
  ///
  /// // 收集为列表
  /// final measurements = await device.syncHistoryMeasurements().toList();
  /// print('总计同步 ${measurements.length} 条记录');
  /// ```
  ///
  /// 返回：Stream<HistoryMeasurement> - 历史测量数据流
  ///
  /// 抛出异常（通过 Stream）：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议解析错误
  /// - [TimeoutException] 同步超时
  Stream<HistoryMeasurement> syncHistoryMeasurements() {
    _ensureConnectedAndAuthorized();

    return _historyDataManager.syncHistoryMeasurements(id);
  }

  /// 同步历史运动记录
  ///
  /// 从设备同步历史运动模式下的心率、步数、活动当量数据，返回一个 Stream。
  /// SDK 会根据数据量自动选择最优传输模式：
  /// - **< 50 条**：普通模式（逐条确认，数据立即推送到 Stream）
  /// - **≥ 50 条**：连续模式（批量传输 + 丢包检测，完成后按序推送到 Stream）
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.20, 协议03 § 7.24-7.25
  /// - 设备上报：0x41 (historySportsRecordsSync)
  /// - APP 确认：0xC1 (historySportsRecordsSyncResponse)
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **数据内容**:
  /// - 时间戳、心率、步数、活动当量、置信度等
  /// - 心率来源标识（PPG 心率或加速度辅助心率）
  ///
  /// **注意事项**:
  /// - ⚠️ 同步期间请保持蓝牙连接稳定
  /// - ⚠️ 同步完成后设备会自动清除历史数据
  /// - ✅ 支持丢包重传机制（连续模式下，最多重传 3 次）
  ///
  /// 使用示例：
  /// ```dart
  /// // 逐条处理
  /// device.syncHistorySportsRecords().listen(
  ///   (record) {
  ///     print('心率: ${record.hr}, 步数: ${record.steps}');
  ///     print('心率来源: ${record.hrSourceDescription}');
  ///   },
  ///   onDone: () => print('同步完成'),
  ///   onError: (e) => print('同步失败: $e'),
  /// );
  ///
  /// // 收集为列表
  /// final records = await device.syncHistorySportsRecords().toList();
  /// print('总计同步 ${records.length} 条记录');
  /// ```
  ///
  /// 返回：Stream<HistorySport> - 历史运动记录流
  ///
  /// 抛出异常（通过 Stream）：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议解析错误
  /// - [TimeoutException] 同步超时
  Stream<HistorySport> syncHistorySportsRecords() {
    _ensureConnectedAndAuthorized();

    return _historyDataManager.syncHistorySportsRecords(id);
  }

  /// 同步历史活动信息 V2（仅 BOR02）
  ///
  /// 从设备同步历史活动数据，返回一个 Stream，包含电量、步数、温度等信息。
  /// SDK 会根据数据量自动选择最优传输模式：
  /// - **< 50 条**：普通模式（逐条确认，数据立即推送到 Stream）
  /// - **≥ 50 条**：连续模式（批量传输 + 丢包检测，完成后按序推送到 Stream）
  ///
  /// **⚠️ 重要**: 仅适用于只有两个温度传感器的型号（如 BOR02）
  ///
  /// **协议**: Alloop 蓝牙协议03 § 7.23-7.25
  /// - 设备上报：0x47 (historyActivitiesV2Sync)
  /// - APP 确认：0xC7 (historyActivitiesV2SyncConfirm)
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **数据内容**:
  /// - 时间戳、设备状态、电量、步数、站立时长
  /// - 温度数据（15 组，每组 2 个温度值）
  ///
  /// **注意事项**:
  /// - ⚠️ 同步期间请保持蓝牙连接稳定
  /// - ⚠️ 同步完成后设备会自动清除历史数据
  /// - ⚠️ 仅适用于 BOR02 型号（两个温度传感器）
  /// - ✅ 支持丢包重传机制（连续模式下，最多重传 3 次）
  ///
  /// 使用示例：
  /// ```dart
  /// // 逐条处理
  /// device.syncHistoryActivities().listen(
  ///   (activity) {
  ///     print('电量: ${activity.activeInfo.powerLevel}%');
  ///     print('步数: ${activity.activeInfo.steps}');
  ///     print('温度组数: ${activity.temperatureGroups.length}');
  ///   },
  ///   onDone: () => print('同步完成'),
  ///   onError: (e) => print('同步失败: $e'),
  /// );
  ///
  /// // 收集为列表
  /// final activities = await device.syncHistoryActivities().toList();
  /// print('总计同步 ${activities.length} 条记录');
  /// ```
  ///
  /// 返回：Stream<HistoryActivity> - 历史活动信息流
  ///
  /// 抛出异常（通过 Stream）：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议解析错误
  /// - [TimeoutException] 同步超时
  Stream<HistoryActivity> syncHistoryActivities() {
    _ensureConnectedAndAuthorized();

    return _historyDataManager.syncHistoryActivities(id);
  }

  // ============================== 丢帧检测 ====================================

  /// 获取丢帧事件流
  ///
  /// 应用可以监听此流来实时获取丢帧事件信息
  ///
  /// **返回**: Stream<FrameLossEvent> - 丢帧事件流
  ///
  /// **事件内容**:
  /// - dataType: 数据类型（PPG/ACC/Gyro/SFLP）
  /// - packCount: 数据包序号
  /// - lostFrames: 丢失的帧列表
  /// - lossRate: 丢帧率
  /// - statistics: 详细统计信息
  ///
  /// **使用示例**:
  /// ```dart
  /// device.getFrameLossStream().listen((event) {
  ///   print('检测到丢帧: ${event.dataTypeName}');
  ///   print('包序号: ${event.packCount}');
  ///   print('丢帧率: ${(event.lossRate * 100).toStringAsFixed(1)}%');
  ///   print('丢失的帧: ${event.lostFrames}');
  /// });
  /// ```
  Stream<FrameLossEvent> getFrameLossStream() {
    return _realtimeDataManager.getFrameLossStream(id);
  }

  /// 获取设备的丢帧统计信息
  ///
  /// **返回**: FrameLossStatistics? - 丢帧统计信息，如果设备没有丢帧记录则返回 null
  ///
  /// **统计内容**:
  /// - totalPackets: 总包数
  /// - lostPackets: 丢包数
  /// - lossRate: 丢包率
  /// - averageLossInterval: 平均丢帧间隔
  /// - lastUpdateTime: 最后更新时间
  ///
  /// **使用示例**:
  /// ```dart
  /// final stats = device.getFrameLossStatistics();
  /// if (stats != null) {
  ///   print('总包数: ${stats.totalPackets}');
  ///   print('丢包率: ${(stats.lossRate * 100).toStringAsFixed(2)}%');
  /// } else {
  ///   print('无丢帧记录');
  /// }
  /// ```
  FrameLossStatistics? getFrameLossStatistics() {
    return _realtimeDataManager.getFrameLossStatistics(id);
  }

  /// 打印设备的丢帧统计信息（用于调试）
  ///
  /// 便捷方法，用于在开发调试时快速查看丢帧情况
  ///
  /// **使用示例**:
  /// ```dart
  /// device.printFrameLossStatistics();
  /// // 输出示例: Frame Loss Statistics for deviceId: FrameLossStatistics(deviceId=xxx, totalPackets=100, lostPackets=2, lossRate=2.00%)
  /// ```
  void printFrameLossStatistics() {
    _realtimeDataManager.printFrameLossStatistics(id);
  }

  // ============================== 系统控制 ====================================

  /// 重启设备（便捷方法）
  ///
  /// 根据协议 § 7.8 Control=0x02，远程触发设备重启以恢复设备状态。
  ///
  /// **重要提示**:
  /// - ⚠️ 蓝牙连接会立即断开
  /// - ⚠️ 重启后需要重新扫描、连接和授权设备
  /// - ✅ 用户数据和配置不会丢失
  ///
  /// **使用场景**:
  /// - 设备卡死或状态异常
  /// - 刷新设备状态
  /// - 测试开发
  ///
  /// 使用示例：
  /// ```dart
  /// try {
  ///   await device.rebootDevice();
  ///   print('设备重启指令已发送');
  /// } on BleConnectionException {
  ///   print('设备未连接，无法重启');
  /// } on AlloopProtocolException catch (e) {
  ///   print('重启指令失败: ${e.message}');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<void> rebootDevice() async {
    _ensureConnectedAndAuthorized();

    await _systemControlManager.rebootDevice(id);
  }

  /// 恢复出厂设置（便捷方法）
  ///
  /// 根据协议 § 7.8 Control=0x03，清除设备中的所有用户数据和配置。
  ///
  /// **重要提示**:
  /// - ⚠️ 所有用户数据将永久丢失（用户信息、历史记录、配置）
  /// - ⚠️ 此操作不可逆
  /// - ⚠️ 建议先同步历史数据到云端
  /// - ⚠️ 恢复后需要重新绑定用户
  /// - ✅ 蓝牙连接保持，但授权状态失效
  ///
  /// **使用场景**:
  /// - 切换用户
  /// - 设备转让
  /// - 清除测试数据
  ///
  /// 使用示例：
  /// ```dart
  /// // 恢复出厂前同步数据
  /// await historyDataManager.syncAllData(deviceId);
  ///
  /// // 执行恢复出厂
  /// await device.factoryReset();
  ///
  /// // 重新授权并绑定用户
  /// final authResponse = await device.authorize();
  /// if (authResponse.needBind) {
  ///   await device.bindUser(request: BindingRequest(...));
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<void> factoryReset() async {
    _ensureConnectedAndAuthorized();

    await _systemControlManager.factoryReset(id);
  }

  /// 进入飞行模式（便捷方法）
  ///
  /// 根据协议 § 7.8 Control=0x04，关闭设备的蓝牙和所有传感器，使设备进入超低功耗模式。
  ///
  /// **重要提示**:
  /// - ⚠️ 蓝牙连接会立即断开
  /// - ⚠️ 设备需要物理操作才能唤醒（充电仓或 USB 充电线）
  /// - ⚠️ 飞行模式下无法通过蓝牙唤醒
  ///
  /// **使用场景**:
  /// - 长途海运或空运设备
  /// - 长期存储设备
  /// - 测试功耗场景
  ///
  /// 使用示例：
  /// ```dart
  /// try {
  ///   // 停止测量并进入飞行模式
  ///   await device.stopMeasurement();
  ///   await device.enterFlightMode();
  ///   print('设备已进入飞行模式，需要充电唤醒');
  /// } on BleConnectionException {
  ///   print('设备未连接，无法进入飞行模式');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<void> enterFlightMode() async {
    _ensureConnectedAndAuthorized();

    await _systemControlManager.enterFlightMode(id);
  }

  // ============================== 设备配置参数 =================================

  /// 查询测量间隔
  ///
  /// 根据协议 § 7.4 type=0x20，查询设备当前的测量间隔模式。
  ///
  /// **返回值**:
  /// - [MeasurementInterval.normal] 正常模式（2.5min心率 + 5min血氧，3-5天续航）
  /// - [MeasurementInterval.eco] 节能模式（15min心率 + 30min血氧，7-10天续航）
  ///
  /// 使用示例：
  /// ```dart
  /// final interval = await device.getMeasurementInterval();
  /// print('当前测量间隔: ${interval.getModeName()}');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<MeasurementInterval> getMeasurementInterval() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getMeasurementInterval(id);
  }

  /// 设置测量间隔
  ///
  /// 根据协议 § 7.5 type=0x20，设置设备的测量间隔模式。
  ///
  /// **参数说明**:
  /// - [interval] 测量间隔模式
  ///   - [MeasurementInterval.normal] 正常模式（2.5min心率 + 5min血氧）
  ///   - [MeasurementInterval.eco] 节能模式（15min心率 + 30min血氧）
  ///
  /// 使用示例：
  /// ```dart
  /// // 设置为节能模式延长续航
  /// await device.setMeasurementInterval(MeasurementInterval.eco);
  /// print('测量间隔已设置为节能模式');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setMeasurementInterval(MeasurementInterval interval) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setMeasurementInterval(id, interval);
  }

  /// 查询用户信息
  ///
  /// 根据协议 § 7.4 type=0x21，查询设备中存储的用户个人信息。
  ///
  /// **返回数据包含**:
  /// - 性别、年龄、体重、身高
  ///
  /// **影响功能**:
  /// - 心率算法精度
  /// - 血氧算法精度
  /// - 卡路里计算
  /// - 运动强度评估
  ///
  /// 使用示例：
  /// ```dart
  /// final userInfo = await device.getUserInfo();
  /// print('性别: ${userInfo.gender}');
  /// print('年龄: ${userInfo.age}岁');
  /// print('体重: ${userInfo.weight}kg');
  /// print('身高: ${userInfo.height}cm');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<UserInfo> getUserInfo() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getUserInfo(id);
  }

  /// 设置用户信息
  ///
  /// 根据协议 § 7.5 type=0x21，设置设备中的用户个人信息。
  ///
  /// **参数范围**:
  /// - 年龄: 1-150 岁
  /// - 体重: 20.0-200.0 kg
  /// - 身高: 100-250 cm
  ///
  /// **注意事项**:
  /// - 用户信息影响算法精度，请确保数据准确
  /// - 如果性别为"其他"，固件会默认为"男性"
  /// - 体重精度为 0.1 kg，会自动四舍五入
  ///
  /// 使用示例：
  /// ```dart
  /// final userInfo = UserInfoRequest(
  ///   gender: Gender.male,
  ///   age: 30,
  ///   weight: 70.5,  // 支持小数
  ///   height: 175,
  /// );
  ///
  /// await device.setUserInfo(userInfo);
  /// print('用户信息已更新');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [ArgumentError] 参数超出有效范围（构造函数验证）
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setUserInfo(UserInfoRequest userInfo) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setUserInfo(id, userInfo: userInfo);
  }

  /// 查询 OSA 监测状态
  ///
  /// 根据协议 § 7.4 type=0x22，查询设备的 OSA 监测计划状态。
  ///
  /// **返回值**:
  /// - [OsaStatus.off] 监测计划关闭
  /// - [OsaStatus.monitoring] 正在监测中
  /// - [OsaStatus.pendingClose] 待关闭（睡眠保护，等待用户醒来后自动关闭）
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await device.getOsaMonitoringStatus();
  /// if (status == OsaStatus.monitoring) {
  ///   print('OSA 监测进行中');
  /// } else if (status == OsaStatus.pendingClose) {
  ///   print('OSA 监测待关闭（等待用户醒来）');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<OsaStatus> getOsaMonitoringStatus() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getOsaMonitoringStatus(id);
  }

  /// 设置 OSA 监测
  ///
  /// 根据协议 § 7.5 type=0x22，启动或关闭 OSA（阻塞性睡眠呼吸暂停）监测计划。
  ///
  /// **参数说明**:
  /// - [enable] true=启动监测，false=关闭监测
  /// - [forceClose] 是否强制立即关闭（仅在 enable=false 时有效）
  ///   - false（默认）：睡眠保护模式，如果用户在睡眠中，会进入 pendingClose 状态，等待醒来后自动关闭
  ///   - true：立即关闭，不考虑用户睡眠状态
  ///
  /// **睡眠保护机制**:
  /// - 如果用户在睡眠中关闭 OSA 监测，设备会进入 `pendingClose` 状态
  /// - 等待用户醒来后自动关闭，避免打断睡眠
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动 OSA 监测
  /// await device.setOsaMonitoring(enable: true);
  /// print('OSA 监测已启动');
  ///
  /// // 正常关闭（睡眠保护）
  /// await device.setOsaMonitoring(enable: false);
  /// print('OSA 监测已关闭（如果在睡眠中会等待醒来后自动关闭）');
  ///
  /// // 强制立即关闭
  /// await device.setOsaMonitoring(enable: false, forceClose: true);
  /// print('OSA 监测已强制关闭');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setOsaMonitoring({
    required bool enable,
    bool forceClose = false,
  }) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setOsaMonitoring(
      id,
      enable: enable,
      forceClose: forceClose,
    );
  }

  /// 查询自适应运动监测状态
  ///
  /// 根据协议 § 7.4 type=0x23，查询设备的自适应运动监测计划状态。
  ///
  /// **返回值**:
  /// - [AdaptiveSportsStatus.disabled] 运动监测计划关闭
  /// - [AdaptiveSportsStatus.enabled] 运动监测计划启用
  ///
  /// **功能说明**:
  /// 启用后，设备会自动识别以下运动类型：
  /// - 健走
  /// - 跑步
  /// - 骑行
  /// - 球类运动
  ///
  /// 使用示例：
  /// ```dart
  /// final status = await device.getSportsMonitoringStatus();
  /// if (status.isEnabled) {
  ///   print('自适应运动监测已启用');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<AdaptiveSportsStatus> getSportsMonitoringStatus() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getSportsMonitoringStatus(id);
  }

  /// 设置自适应运动监测
  ///
  /// 根据协议 § 7.5 type=0x23，启动或关闭自适应运动监测计划。
  ///
  /// **参数说明**:
  /// - [enable] true=启动监测，false=关闭监测
  ///
  /// **功能说明**:
  /// 启用后，设备会自动识别以下运动类型：
  /// - 健走
  /// - 跑步
  /// - 骑行
  /// - 球类运动
  ///
  /// 使用示例：
  /// ```dart
  /// // 启用自适应运动监测
  /// await device.setSportsMonitoring(enable: true);
  /// print('自适应运动监测已启用');
  ///
  /// // 关闭自适应运动监测
  /// await device.setSportsMonitoring(enable: false);
  /// print('自适应运动监测已关闭');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setSportsMonitoring(bool enable) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setSportsMonitoring(id, enable: enable);
  }

  // ============================== 硬件参数配置（生产线/工程师）===================

  /// 查询 IDAC 配置
  ///
  /// 根据协议 § 7.4 type=0x02，查询设备的 IDAC（数字模拟转换器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **返回值**:
  /// - [IdacConfig] IDAC 配置（极性、范围、开关状态）
  ///
  /// 使用示例：
  /// ```dart
  /// final idacConfig = await device.getIdacConfig();
  /// print('极性: ${idacConfig.polarity.getDisplayName()}');
  /// print('范围: ${idacConfig.range.getDisplayName()}');
  /// print('开关: ${idacConfig.switchEnabled}');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<IdacConfig> getIdacConfig() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getIdacConfig(id);
  }

  /// 设置 IDAC 配置
  ///
  /// 根据协议 § 7.5 type=0x02，设置设备的 IDAC（数字模拟转换器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致传感器数据异常。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.setIdacConfig(
  ///   IdacConfig(
  ///     polarity: IdacPolarity.negative,
  ///     range: IdacRange.range31_75uA,
  ///     switchEnabled: true,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setIdacConfig(IdacConfig config) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setIdacConfig(id, config);
  }

  /// 查询 LED IDAC 偏置
  ///
  /// 根据协议 § 7.4 type=0x03，查询设备的 LED IDAC 偏置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **返回值**:
  /// - [LedIdac] LED IDAC 偏置配置（4个LED通道）
  ///
  /// 使用示例：
  /// ```dart
  /// final ledIdac = await device.getLedIdac();
  /// print('LED1 偏置: ${ledIdac.idacLed1}');
  /// print('LED2 偏置: ${ledIdac.idacLed2}');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<LedIdac> getLedIdac() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getLedIdac(id);
  }

  /// 设置 LED IDAC 偏置
  ///
  /// 根据协议 § 7.5 type=0x03，设置设备的 LED IDAC 偏置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致 PPG 信号异常。
  ///
  /// **参数范围**: 0-127
  ///
  /// 使用示例：
  /// ```dart
  /// await device.setLedIdac(
  ///   LedIdac(
  ///     idacLed1: 64,
  ///     idacLed2: 64,
  ///     idacLed3: 64,
  ///     idacLed4: 64,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setLedIdac(LedIdac ledIdac) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setLedIdac(id, ledIdac);
  }

  /// 查询 LED 电流
  ///
  /// 根据协议 § 7.4 type=0x04，查询设备的 LED 电流设置。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **返回值**:
  /// - [LedCurrent] LED 电流配置（4个LED通道，单位 0.2mA）
  ///
  /// 使用示例：
  /// ```dart
  /// final ledCurrent = await device.getLedCurrent();
  /// print('LED1 电流: ${ledCurrent.getLed1CurrentInMa()} mA');
  /// print('LED2 电流: ${ledCurrent.getLed2CurrentInMa()} mA');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<LedCurrent> getLedCurrent() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getLedCurrent(id);
  }

  /// 设置 LED 电流
  ///
  /// 根据协议 § 7.5 type=0x04，设置设备的 LED 电流。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的电流设置可能导致 PPG 信号质量下降或硬件损坏。
  ///
  /// **参数范围**: 0-250（对应 0-50 mA）
  ///
  /// 使用示例：
  /// ```dart
  /// await device.setLedCurrent(
  ///   LedCurrent(
  ///     curLed1: 100,  // 20.0 mA
  ///     curLed2: 100,
  ///     curLed3: 100,
  ///     curLed4: 100,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setLedCurrent(LedCurrent ledCurrent) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setLedCurrent(id, ledCurrent);
  }

  /// 查询 TIA 配置
  ///
  /// 根据协议 § 7.4 type=0x05，查询设备的 TIA（跨阻放大器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **返回值**:
  /// - [TiaConfig] TIA 配置（通道、反馈电阻、反馈电容）
  ///
  /// 使用示例：
  /// ```dart
  /// final tiaConfig = await device.getTiaConfig();
  /// print('通道: ${tiaConfig.channel.getDisplayName()}');
  /// print('反馈电阻: ${tiaConfig.rf.getDisplayName()}');
  /// print('反馈电容: ${tiaConfig.cf.getDisplayName()}');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<TiaConfig> getTiaConfig() async {
    _ensureConnectedAndAuthorized();

    return await _deviceConfigManager.getTiaConfig(id);
  }

  /// 设置 TIA 配置
  ///
  /// 根据协议 § 7.5 type=0x05，设置设备的 TIA（跨阻放大器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致信号失真或饱和。
  ///
  /// 使用示例：
  /// ```dart
  /// await device.setTiaConfig(
  ///   TiaConfig(
  ///     channel: TiaChannel.channel0,
  ///     rf: TiaRf.rf500K,
  ///     cf: TiaCf.cf5p,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接或未授权
  /// - [AlloopProtocolException] 协议超时、响应异常或设置失败
  Future<void> setTiaConfig(TiaConfig tiaConfig) async {
    _ensureConnectedAndAuthorized();

    await _deviceConfigManager.setTiaConfig(id, tiaConfig);
  }

  // ============================== 工厂测试管理 =================================

  /// 退出工厂模式
  ///
  /// 根据协议 § 7.28 Cmd=0x01，退出设备的工厂测试模式。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// final result = await device.factoryExit();
  /// if (result.isSuccess) {
  ///   print('已成功退出工厂模式');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryExit() async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.exitFactoryMode(id);
  }

  /// 进入船运/休眠模式
  ///
  /// 根据协议 § 7.29 Cmd=0x01，使设备进入船运模式或休眠模式。
  ///
  /// **重要提示**:
  /// - ⚠️ 此操作会关闭所有功能，设备进入超低功耗模式
  /// - ⚠️ 需要物理操作才能唤醒设备
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// **使用场景**:
  /// - 设备长途运输（海运/空运）
  /// - 设备长期存储
  ///
  /// 使用示例：
  /// ```dart
  /// final result = await device.factoryEnterShipping();
  /// if (result.isSuccess) {
  ///   print('设备已进入船运模式');
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryEnterShipping() async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.enterShippingMode(id);
  }

  /// 设置设备状态（工厂模式）
  ///
  /// 根据协议 § 7.44，在工厂模式下设置设备的运行状态。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 进入绑定状态
  /// await device.factorySetDeviceStatus(FactoryStatusRequest.enterBindingState());
  ///
  /// // 进入空闲状态
  /// await device.factorySetDeviceStatus(FactoryStatusRequest.enterIdleState());
  ///
  /// // 进入工厂测试状态
  /// await device.factorySetDeviceStatus(FactoryStatusRequest.enterFactoryState());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factorySetDeviceStatus(
    FactoryStatusRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.setDeviceStatus(id, request);
  }

  /// PPG 传感器测试（工厂模式）
  ///
  /// 根据协议 § 7.30，测试 PPG 传感器的各种工作模式。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 关闭PPG模块
  /// await device.factoryTestPpg(FactoryPpgRequest.closeModule());
  ///
  /// // 启动PPG模块，接近检测
  /// await device.factoryTestPpg(FactoryPpgRequest.startProximityDetection());
  ///
  /// // 启动采集模式（心率）
  /// await device.factoryTestPpg(FactoryPpgRequest.startHrCollection());
  ///
  /// // 启动采集模式（血氧）
  /// await device.factoryTestPpg(FactoryPpgRequest.startSpo2Collection());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestPpg(FactoryPpgRequest request) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testPpg(id, request);
  }

  /// 加速度传感器测试（工厂模式）
  ///
  /// 根据协议 § 7.31，测试加速度传感器或进行校准。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动加速度传感器
  /// await device.factoryTestAcc(FactoryAccRequest.startModule());
  ///
  /// // 启动并上传数据
  /// await device.factoryTestAcc(FactoryAccRequest.startAndUpload());
  ///
  /// // 校准加速度传感器（3个轴向的校准值）
  /// await device.factoryTestAcc(FactoryAccRequest.calibrate(), factor: [0, 1, -1]);
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  /// - [ArgumentError] 校准参数不正确
  Future<FactoryCommandResult> factoryTestAcc(
    FactoryAccRequest request, {
    List<int>? factor,
  }) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testAcc(id, request, factor: factor);
  }

  /// 陀螺仪传感器测试（工厂模式）
  ///
  /// 根据协议 § 7.32，测试陀螺仪传感器。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动陀螺仪
  /// await device.factoryTestGyro(FactoryGyroRequest.startModule());
  ///
  /// // 启动并上传数据
  /// await device.factoryTestGyro(FactoryGyroRequest.startAndUpload());
  ///
  /// // 关闭陀螺仪
  /// await device.factoryTestGyro(FactoryGyroRequest.closeModule());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestGyro(
    FactoryGyroRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testGyro(id, request);
  }

  /// 四元数数据测试（工厂模式）
  ///
  /// 根据协议 § 7.33，测试四元数（SFLP）数据。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 启动四元数模块
  /// await device.factoryTestQuaternion(FactoryQuaternionRequest.startModule());
  ///
  /// // 启动并上传数据
  /// await device.factoryTestQuaternion(FactoryQuaternionRequest.startAndUpload());
  ///
  /// // 关闭四元数模块
  /// await device.factoryTestQuaternion(FactoryQuaternionRequest.closeModule());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestQuaternion(
    FactoryQuaternionRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testQuaternion(id, request);
  }

  /// LED 灯测试（工厂模式）
  ///
  /// 根据协议 § 7.34，测试设备 LED 灯的各个通道。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 打开LED0
  /// await device.factoryTestLed(FactoryLedRequest.turnOn(FactoryLedChannel.led0));
  ///
  /// // 关闭LED1
  /// await device.factoryTestLed(FactoryLedRequest.turnOff(FactoryLedChannel.led1));
  ///
  /// // 关闭所有LED
  /// await device.factoryTestLed(FactoryLedRequest.turnOffAll());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestLed(FactoryLedRequest request) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testLed(id, request);
  }

  /// 电量检测测试（工厂模式）
  ///
  /// 根据协议 § 7.35，检测设备电量信息或进行 ADC 校准、设置充电电流。
  ///
  /// **⚠️ 重要提示**:
  /// - ✅ **默认查询（不传参）是安全的**，不会损坏设备
  /// - ⚠️ **ADC 校准**和**设置充电电流**是危险指令，请谨慎使用
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 安全查询：获取电量信息（默认）
  /// final batteryInfo = await device.factoryTestBattery();
  /// print('电池电压: ${batteryInfo.voltage} mV');
  /// print('电量等级: ${batteryInfo.batteryLevel}%');
  /// print('AD数据: ${batteryInfo.adData}');
  ///
  /// // 明确查询电量信息
  /// final batteryInfo = await device.factoryTestBattery(FactoryBatteryRequest.getInfo());
  ///
  /// // ⚠️ 危险操作：ADC 校准（仅生产线使用）
  /// final calibrationResult = await device.factoryTestBattery(
  ///   FactoryBatteryRequest.adcCalibration(),
  /// );
  ///
  /// // ⚠️ 危险操作：设置充电电流为 22mA（默认档位）
  /// final currentResult = await device.factoryTestBattery(
  ///   FactoryBatteryRequest.setChargingCurrent(
  ///     FactoryChargingCurrentLevel.level0,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<BatteryTestResponse> factoryTestBattery([
    FactoryBatteryRequest? request,
  ]) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testBattery(id, request);
  }

  /// 充放电测试（工厂模式）
  ///
  /// 根据协议 § 7.40，测试设备的充放电功能。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  /// - ⚠️ 充放电测试可能影响电池寿命，仅供生产线使用
  ///
  /// 使用示例：
  /// ```dart
  /// // 强制启动充电
  /// await device.factoryTestCharge(FactoryChargeRequest.forceStartCharging());
  ///
  /// // 强制停止充电
  /// await device.factoryTestCharge(FactoryChargeRequest.forceStopCharging());
  ///
  /// // 充电至4.0V
  /// await device.factoryTestCharge(FactoryChargeRequest.chargeToVoltage(4000));
  ///
  /// // 放电至3.2V
  /// await device.factoryTestCharge(FactoryChargeRequest.dischargeToVoltage(3200));
  ///
  /// // 结束充放电
  /// await device.factoryTestCharge(FactoryChargeRequest.endChargeDischarge());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestCharge(
    FactoryChargeRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testCharge(id, request);
  }

  /// 温度传感器测试（工厂模式）
  ///
  /// 根据协议 § 7.38，查询设备的所有温度传感器当前读数。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// final temperature = await device.factoryQueryTemperature();
  /// print('温度A: ${temperature.tempA.toStringAsFixed(1)}°C');
  /// print('温度B: ${temperature.tempB.toStringAsFixed(1)}°C');
  /// print('温度C: ${temperature.tempC.toStringAsFixed(1)}°C');
  /// print('温度D: ${temperature.tempD.toStringAsFixed(1)}°C');
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryTemperatureResponse> factoryQueryTemperature() async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.queryTemperature(id);
  }

  /// 烧录设备信息（工厂模式）
  ///
  /// 根据协议 § 7.36，将 SN 码、MAC 地址、尺寸码、颜色码、硬件版本等信息烧录到设备。
  ///
  /// **⚠️ 危险警告**:
  /// - ⚠️ 错误的烧录可能导致设备无法正常工作
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  /// - ⚠️ 仅供生产线使用，普通用户不应调用此方法
  ///
  /// 使用示例：
  /// ```dart
  /// // 烧录 SN 码
  /// await device.factoryBurnInfo(FactoryBurnRequest.sn('SN123456789'));
  ///
  /// // 烧录 MAC 地址（支持冒号分隔格式）
  /// await device.factoryBurnInfo(FactoryBurnRequest.mac('AA:BB:CC:DD:EE:FF'));
  ///
  /// // 烧录尺寸码
  /// await device.factoryBurnInfo(FactoryBurnRequest.size('L'));
  ///
  /// // 烧录颜色码
  /// await device.factoryBurnInfo(FactoryBurnRequest.color('BLACK'));
  ///
  /// // 烧录硬件版本号
  /// await device.factoryBurnInfo(FactoryBurnRequest.hardwareVersion('V1.0.0'));
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  /// - [ArgumentError] MAC 地址格式错误
  Future<FactoryCommandResult> factoryBurnInfo(
    FactoryBurnRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testBurn(id, request);
  }

  /// 验证设备信息（工厂模式）
  ///
  /// 根据协议 § 7.37，验证设备中烧录的 SN 码、MAC 地址、尺寸码、颜色码、硬件版本等信息。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  ///
  /// 使用示例：
  /// ```dart
  /// // 验证 SN 码
  /// final result = await device.factoryVerifyInfo(FactoryVerifyRequest.sn());
  /// if (result.isSuccess) {
  ///   print('SN 码验证成功');
  /// }
  ///
  /// // 验证 MAC 地址
  /// await device.factoryVerifyInfo(FactoryVerifyRequest.mac());
  ///
  /// // 验证尺寸码
  /// await device.factoryVerifyInfo(FactoryVerifyRequest.size());
  ///
  /// // 验证颜色码
  /// await device.factoryVerifyInfo(FactoryVerifyRequest.color());
  ///
  /// // 验证硬件版本号
  /// await device.factoryVerifyInfo(FactoryVerifyRequest.hardwareVersion());
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryVerifyInfo(
    FactoryVerifyRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testVerify(id, request);
  }

  /// 蓝牙载波测试（工厂模式）
  ///
  /// 根据协议 § 7.39，测试蓝牙载波的发射功率和频率稳定性。
  ///
  /// **注意事项**:
  /// - ⚠️ 此操作需要设备处于工厂模式才能执行
  /// - ⚠️ 工厂模式指令不包含 BCC 校验
  /// - ⚠️ 仅供生产线射频测试使用
  ///
  /// **通道说明**:
  /// - 广告通道：37 (2402MHz), 38 (2426MHz), 39 (2480MHz) - 影响设备发现
  /// - 数据通道：0-36 (2402-2476MHz) - 用于数据传输
  ///
  /// 使用示例：
  /// ```dart
  /// // 测试标准广告通道37，持续10秒
  /// await device.factoryTestBluetoothCarrier(
  ///   const FactoryBluetoothCarrierRequest.standardAdChannel37(),
  /// );
  ///
  /// // 测试数据通道12，持续15秒
  /// await device.factoryTestBluetoothCarrier(
  ///   FactoryBluetoothCarrierRequest.dataChannel(12, 15),
  /// );
  ///
  /// // 快速测试所有广告通道（5秒）
  /// for (final channel in [37, 38, 39]) {
  ///   await device.factoryTestBluetoothCarrier(
  ///     FactoryBluetoothCarrierRequest.quickTest(channel),
  ///   );
  /// }
  /// ```
  ///
  /// 抛出异常：
  /// - [StateError] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  Future<FactoryCommandResult> factoryTestBluetoothCarrier(
    FactoryBluetoothCarrierRequest request,
  ) async {
    _ensureConnectedAndAuthorized();

    return await _factoryTestManager.testBluetoothCarrier(id, request);
  }

  // ==================== 辅助方法 ====================

  @override
  String toString() {
    return 'AlloopDevice('
        'id: ${_device.id}, '
        'name: ${_device.name}, '
        'rssi: ${_device.rssi}, '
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
