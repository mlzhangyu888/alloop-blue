/// Alloop 蓝牙协议命令类型定义
class AlloopCommand {
  // ==================== 设备授权 ====================

  /// 设备授权请求 (APP → 设备)
  static const int authorization = 0x01;

  /// 设备授权应答 (设备 → APP)
  static const int authorizationResponse = 0x81;

  // ==================== 用户绑定 ====================

  /// 用户绑定请求 (APP → 设备)
  ///
  /// ⚠️ 注意区分:
  /// - **蓝牙配对 (createBond)**: 系统级加密连接，永久保存
  /// - **用户绑定 (userBinding)**: 应用级用户信息绑定（此指令）
  static const int userBinding = 0x03;

  /// 用户绑定应答 (设备 → APP)
  static const int userBindingResponse = 0x83;

  // ==================== 工作模式与参数 ====================

  /// 工作模式设置 (APP → 设备)
  static const int workModeSet = 0x02;

  /// 工作模式设置应答 (设备 → APP)
  static const int workModeSetResponse = 0x82;

  /// 参数请求 (APP → 设备)
  static const int parameterRequest = 0x04;

  /// 参数请求应答 (设备 → APP)
  static const int parameterRequestResponse = 0x84;

  /// 参数设置 (APP → 设备)
  static const int parameterSet = 0x05;

  /// 参数设置应答 (设备 → APP)
  static const int parameterSetResponse = 0x85;

  // ==================== 测量控制 ====================

  /// 启动测量请求 (APP → 设备)
  static const int startMeasurement = 0x06;

  /// 启动测量应答 (设备 → APP)
  static const int startMeasurementResponse = 0x86;

  // ==================== 设备状态 ====================

  /// 设备状态请求 (APP → 设备)
  static const int deviceStatusRequest = 0x07;

  /// 设备状态应答 (设备 → APP)
  static const int deviceStatusResponse = 0x87;

  /// 设备状态同步 (设备主动上报)
  static const int deviceStatusSync = 0x10;

  /// 设备状态同步确认 (APP → 设备)
  static const int deviceStatusSyncConfirm = 0x90;

  /// 事件状态同步 (设备主动上报)
  static const int eventStatusSync = 0x11;

  /// 事件状态同步确认 (APP → 设备)
  static const int eventStatusSyncConfirm = 0x91;

  // ==================== 实时数据 ====================

  /// 实时 PPG 数据同步 (设备 → APP)
  static const int realTimePpgDataSync = 0x12;

  /// 实时 PPG 数据同步确认 (APP → 设备)
  static const int realTimePpgDataSyncConfirm = 0x92;

  /// 实时加速度数据同步 (设备 → APP)
  static const int realTimeAccDataSync = 0x13;

  /// 实时加速度数据同步确认 (APP → 设备)
  static const int realTimeAccDataSyncConfirm = 0x93;

  /// 实时陀螺仪数据同步 (设备 → APP)
  static const int realTimeGyroDataSync = 0x14;

  /// 实时陀螺仪数据同步确认 (APP → 设备)
  static const int realTimeGyroDataSyncConfirm = 0x94;

  /// 实时测量结果同步 (设备 → APP)
  static const int realTimeMeasurementSync = 0x15;

  /// 实时测量结果同步确认 (APP → 设备)
  static const int realTimeMeasurementSyncConfirm = 0x95;

  /// 算法验证心率同步 (设备 → APP, 工厂模式)
  static const int verificationHrSync = 0x16;

  /// 算法验证心率同步确认 (APP → 设备)
  static const int verificationHrSyncConfirm = 0x96;

  /// 算法验证血氧同步 (设备 → APP, 工厂模式)
  static const int verificationSpo2Sync = 0x17;

  /// 算法验证血氧同步确认 (APP → 设备)
  static const int verificationSpo2SyncConfirm = 0x97;

  /// 实时四元数数据同步 (设备 → APP)
  static const int realTimeQuaternionDataSync = 0x18;

  /// 实时四元数数据同步确认 (APP → 设备)
  static const int realTimeQuaternionDataSyncConfirm = 0x98;

  /// 实时运动记录同步 (设备 → APP)
  static const int realTimeSportRecordSync = 0x42;

  /// 实时运动记录同步确认 (APP → 设备)
  static const int realTimeSportRecordSyncConfirm = 0xC2;

  // ==================== 系统控制 ====================

  /// 系统控制 (APP → 设备)
  static const int systemControl = 0x08;

  /// 系统控制应答 (设备 → APP)
  static const int systemControlResponse = 0x88;

  /// OTA 升级请求 (APP → 设备)
  static const int otaUpgradeRequest = 0x09;

  /// OTA 升级应答 (设备 → APP)
  static const int otaUpgradeResponse = 0x89;

  // ==================== DebugTrace指令 ====================
  /// DebugTrace 同步 (设备 → APP)
  static const int debugTraceSync = 0x50;

  /// DebugTrace 同步响应 (设备 → APP)
  static const int debugTraceSyncResponse = 0xD0;

  /// DebugTrace 请求 (APP → 设备)
  static const int debugTraceRequest = 0x55;

  /// DebugTrace 请求响应 (设备 → APP)
  static const int debugTraceRequestResponse = 0xD5;

  // ==================== 功耗测试指令 ====================

  /// 功耗测试数据上报 (设备 → APP)
  static const int powerConsumptionTest = 0x30;

  // ==================== 历史数据同步 ====================

  /// 历史测量信息同步 (APP → 设备)
  static const int historyMeasurementsSync = 0x40;

  /// 历史测量信息同步应答 (设备 → APP)
  static const int historyMeasurementsSyncResponse = 0xC0;

  /// 历史运动记录同步 (APP → 设备)
  static const int historySportsRecordsSync = 0x41;

  /// 历史运动记录同步应答 (设备 → APP)
  static const int historySportsRecordsSyncResponse = 0xC1;

  /// 历史活动信息同步 (APP → 设备)
  static const int historyActivitiesSync = 0x43;

  /// 历史活动信息同步应答 (设备 → APP)
  static const int historyActivitiesSyncResponse = 0xC3;

  /// 历史活动信息V2同步 (设备 → APP)
  ///
  /// ⚠️ 注意：仅适用于只有两个温度传感器的型号（如 BOR02）
  /// 协议: Alloop 蓝牙协议03 § 7.23
  static const int historyActivitiesV2Sync = 0x47;

  /// 历史活动信息V2同步确认 (APP → 设备)
  static const int historyActivitiesV2SyncConfirm = 0xC7;

  /// 离线OSA测量数据同步 (设备 → APP)
  ///
  /// ⚠️ 特殊说明：
  /// 1. 需要通过启动OSAS监测模式触发（协议7.6，Cmd=0x04）
  /// 2. 虽然属于历史数据，但工作方式类似实时数据同步
  /// 3. **无需应答**：监听到0x48时不需要发送0xC8，避免影响同步效率
  /// 协议: Alloop 蓝牙协议03 § 7.26
  static const int offlineOsaDataSync = 0x48;

  /// 历史信息连续模式同步 (设备 → APP)
  ///
  /// 当历史数据量 ≥ 50 条时，设备主动切换到连续模式
  /// 协议: Alloop 蓝牙协议03 § 7.25
  static const int historyContinuousSync = 0x49;

  /// 历史信息连续模式同步应答 (APP → 设备)
  static const int historyContinuousSyncResponse = 0xC9;

  /// 历史信息连续同步完成 (APP → 设备)
  ///
  /// APP 通知设备：数据传输完成，或需要重传丢失的数据包
  /// 协议: Alloop 蓝牙协议03 § 7.24
  static const int historyContinuousSyncComplete = 0x4B;

  // ==================== 辅助方法 ====================

  /// 判断是否为响应指令
  ///
  /// 响应指令的规律：command | 0x80
  static bool isResponseCommand(int command) {
    return (command & 0x80) != 0;
  }

  /// 获取请求指令对应的响应指令
  ///
  /// 例如：0x01 -> 0x81, 0x40 -> 0xC0
  static int getResponseCommand(int requestCommand) {
    if (requestCommand >= 0x40) {
      // 历史数据同步类指令：0x40 -> 0xC0
      return requestCommand | 0x80;
    } else {
      // 普通指令：0x01 -> 0x81
      return requestCommand | 0x80;
    }
  }

  /// 获取指令名称（用于日志）
  static String getCommandName(int command) {
    switch (command) {
      case authorization:
        return 'Authorization';
      case authorizationResponse:
        return 'Authorization Response';
      case userBinding:
        return 'User Binding';
      case userBindingResponse:
        return 'User Binding Response';
      case workModeSet:
        return 'Work Mode Set';
      case workModeSetResponse:
        return 'Work Mode Set Response';
      case parameterRequest:
        return 'Parameter Request';
      case parameterRequestResponse:
        return 'Parameter Request Response';
      case parameterSet:
        return 'Parameter Set';
      case parameterSetResponse:
        return 'Parameter Set Response';
      case startMeasurement:
        return 'Start Measurement';
      case startMeasurementResponse:
        return 'Start Measurement Response';
      case deviceStatusRequest:
        return 'Device Status Request';
      case deviceStatusResponse:
        return 'Device Status Response';
      case deviceStatusSync:
        return 'Device Status Sync';
      case deviceStatusSyncConfirm:
        return 'Device Status Sync Confirm';
      case eventStatusSync:
        return 'Event Status Sync';
      case eventStatusSyncConfirm:
        return 'Event Status Sync Confirm';
      case realTimePpgDataSync:
        return 'Real-Time PPG Data Sync';
      case realTimePpgDataSyncConfirm:
        return 'Real-Time PPG Data Sync Confirm';
      case realTimeAccDataSync:
        return 'Real-Time ACC Data Sync';
      case realTimeAccDataSyncConfirm:
        return 'Real-Time ACC Data Sync Confirm';
      case realTimeGyroDataSync:
        return 'Real-Time Gyro Data Sync';
      case realTimeGyroDataSyncConfirm:
        return 'Real-Time Gyro Data Sync Confirm';
      case realTimeMeasurementSync:
        return 'Real-Time Measurement Sync';
      case realTimeMeasurementSyncConfirm:
        return 'Real-Time Measurement Sync Confirm';
      case verificationHrSync:
        return 'Verification HR Sync';
      case verificationHrSyncConfirm:
        return 'Verification HR Sync Confirm';
      case verificationSpo2Sync:
        return 'Verification SpO2 Sync';
      case verificationSpo2SyncConfirm:
        return 'Verification SpO2 Sync Confirm';
      case realTimeQuaternionDataSync:
        return 'Real-Time Quaternion Data Sync';
      case realTimeQuaternionDataSyncConfirm:
        return 'Real-Time Quaternion Data Sync Confirm';
      case realTimeSportRecordSync:
        return 'Real-Time Sport Record Sync';
      case realTimeSportRecordSyncConfirm:
        return 'Real-Time Sport Record Sync Confirm';
      case systemControl:
        return 'System Control';
      case systemControlResponse:
        return 'System Control Response';
      case otaUpgradeRequest:
        return 'OTA Upgrade Request';
      case otaUpgradeResponse:
        return 'OTA Upgrade Response';
      case historyMeasurementsSync:
        return 'History Measurements Sync';
      case historyMeasurementsSyncResponse:
        return 'History Measurements Sync Response';
      case historySportsRecordsSync:
        return 'History Sports Records Sync';
      case historySportsRecordsSyncResponse:
        return 'History Sports Records Sync Response';
      case historyActivitiesSync:
        return 'History Activities Sync';
      case historyActivitiesSyncResponse:
        return 'History Activities Sync Response';
      case historyActivitiesV2Sync:
        return 'History Activities V2 Sync';
      case historyActivitiesV2SyncConfirm:
        return 'History Activities V2 Sync Confirm';
      case historyContinuousSync:
        return 'History Continuous Sync';
      case historyContinuousSyncResponse:
        return 'History Continuous Sync Response';
      case historyContinuousSyncComplete:
        return 'History Continuous Sync Complete';
      case FactoryTestCommands.batteryTest:
        return 'Battery Test';
      case FactoryTestCommands.batteryTestResponse:
        return 'Battery Test Response';
      case FactoryTestCommands.exitFactoryMode:
        return 'Factory Exit Mode';
      case FactoryTestCommands.exitFactoryModeResponse:
        return 'Factory Exit Mode Response';
      case FactoryTestCommands.enterShippingMode:
        return 'Factory Enter Shipping';
      case FactoryTestCommands.enterShippingModeResponse:
        return 'Factory Enter Shipping Response';
      case FactoryTestCommands.ppgTest:
        return 'Factory PPG Test';
      case FactoryTestCommands.ppgTestResponse:
        return 'Factory PPG Test Response';
      case FactoryTestCommands.accelerometerTest:
        return 'Factory ACC Test';
      case FactoryTestCommands.accelerometerTestResponse:
        return 'Factory ACC Test Response';
      case FactoryTestCommands.ledTest:
        return 'Factory LED Test';
      case FactoryTestCommands.ledTestResponse:
        return 'Factory LED Test Response';
      case FactoryTestCommands.gyroscopeTest:
        return 'Factory Gyro Test';
      case FactoryTestCommands.gyroscopeTestResponse:
        return 'Factory Gyro Test Response';
      case FactoryTestCommands.quaternionTest:
        return 'Factory Quaternion Test';
      case FactoryTestCommands.quaternionTestResponse:
        return 'Factory Quaternion Test Response';
      case FactoryTestCommands.deviceStatusSet:
        return 'Factory Device Status Set';
      case FactoryTestCommands.deviceStatusSetResponse:
        return 'Factory Device Status Set Response';
      case FactoryTestCommands.burnCode:
        return 'Factory Burn Code';
      case FactoryTestCommands.burnCodeResponse:
        return 'Factory Burn Code Response';
      case FactoryTestCommands.verifyCode:
        return 'Factory Verify Code';
      case FactoryTestCommands.verifyCodeResponse:
        return 'Factory Verify Code Response';
      case FactoryTestCommands.temperatureTest:
        return 'Factory Temperature Test';
      case FactoryTestCommands.temperatureTestResponse:
        return 'Factory Temperature Test Response';
      case FactoryTestCommands.bluetoothCarrierTest:
        return 'Factory Bluetooth Carrier Test';
      case FactoryTestCommands.bluetoothCarrierTestResponse:
        return 'Factory Bluetooth Carrier Test Response';
      case FactoryTestCommands.chargeDischargeTest:
        return 'Factory Charge/Discharge Test';
      case FactoryTestCommands.chargeDischargeTestResponse:
        return 'Factory Charge/Discharge Test Response';
      case debugTraceSync:
        return 'Factory DebugTrace Sync';
      case debugTraceSyncResponse:
        return 'Factory DebugTrace Sync Response';
      case debugTraceRequest:
        return 'Factory DebugTrace Request';
      case debugTraceRequestResponse:
        return 'Factory DebugTrace Request Response';
      default:
        return 'Unknown Command (0x${command.toRadixString(16)})';
    }
  }
}

/// 工厂测试指令列表（暂时不使用 BCC 校验）
///
/// 固件团队决定：工厂测试相关指令暂时不包含 BCC 校验字节
/// 数据格式：Type(1byte) + Content(N bytes) - 无 BCC 字节
///
/// 参考：docs/Alloop蓝牙协议03.md § 6.3 工厂模式指令
class FactoryTestCommands {
  FactoryTestCommands._();

  // ==================== 请求指令 ====================

  /// 退出工厂模式 0x20
  static const int exitFactoryMode = 0x20;

  /// 进入船运指令 0x21
  static const int enterShippingMode = 0x21;

  /// PPG 测试 0x22
  static const int ppgTest = 0x22;

  /// 加速度测试 0x23
  static const int accelerometerTest = 0x23;

  /// LED 测试 0x24
  static const int ledTest = 0x24;

  /// 陀螺仪测试 0x25
  static const int gyroscopeTest = 0x25;

  /// 电量测试 0x26
  static const int batteryTest = 0x26;

  /// 烧码指令 0x27
  static const int burnCode = 0x27;

  /// 验证指令 0x28
  static const int verifyCode = 0x28;

  /// 温度测试 0x29
  static const int temperatureTest = 0x29;

  /// 蓝牙载波测试 0x2A
  static const int bluetoothCarrierTest = 0x2A;

  /// 充放电测试 0x2B
  static const int chargeDischargeTest = 0x2B;

  /// 四元数测试 0x2D
  static const int quaternionTest = 0x2D;

  /// 设备状态设置 0x2E
  static const int deviceStatusSet = 0x2E;

  // ==================== 响应指令 ====================

  /// 退出工厂模式响应 0xA0
  static const int exitFactoryModeResponse = 0xA0;

  /// 进入船运指令响应 0xA1
  static const int enterShippingModeResponse = 0xA1;

  /// PPG 测试响应 0xA2
  static const int ppgTestResponse = 0xA2;

  /// 加速度测试响应 0xA3
  static const int accelerometerTestResponse = 0xA3;

  /// LED 测试响应 0xA4
  static const int ledTestResponse = 0xA4;

  /// 陀螺仪测试响应 0xA5
  static const int gyroscopeTestResponse = 0xA5;

  /// 电量测试响应 0xA6
  static const int batteryTestResponse = 0xA6;

  /// 烧码指令响应 0xA7
  static const int burnCodeResponse = 0xA7;

  /// 验证指令响应 0xA8
  static const int verifyCodeResponse = 0xA8;

  /// 温度测试响应 0xA9
  static const int temperatureTestResponse = 0xA9;

  /// 蓝牙载波测试响应 0xAA
  static const int bluetoothCarrierTestResponse = 0xAA;

  /// 充放电测试响应 0xAB
  static const int chargeDischargeTestResponse = 0xAB;

  /// 四元数测试响应 0xAD
  static const int quaternionTestResponse = 0xAD;

  /// 设备状态设置响应 0xAE
  static const int deviceStatusSetResponse = 0xAE;

  // ==================== 判断方法 ====================

  /// 检查是否为工厂测试指令（不需要 BCC 校验）
  ///
  /// 工厂测试指令的数据格式：Type(1byte) + Content(N bytes)
  /// 标准指令的数据格式：Type(1byte) + Content(N bytes) + BCC(1byte)
  static bool isFactoryTestCommand(int commandType) {
    return _factoryTestCommandSet.contains(commandType);
  }

  /// 工厂测试指令集合（请求 + 响应）
  ///
  /// 注意：所有工厂测试指令都不遵循标准的 `请求 + 0x80 = 响应` 规则
  static const Set<int> _factoryTestCommandSet = {
    // 请求指令 (0x20-0x30)
    exitFactoryMode, // 0x20
    enterShippingMode, // 0x21
    ppgTest, // 0x22
    accelerometerTest, // 0x23
    ledTest, // 0x24
    gyroscopeTest, // 0x25
    batteryTest, // 0x26
    burnCode, // 0x27
    verifyCode, // 0x28
    temperatureTest, // 0x29
    bluetoothCarrierTest, // 0x2A
    chargeDischargeTest, // 0x2B
    quaternionTest, // 0x2D
    deviceStatusSet, // 0x2E
    // 响应指令 (0xA0-0xD6)
    exitFactoryModeResponse, // 0xA0
    enterShippingModeResponse, // 0xA1
    ppgTestResponse, // 0xA2
    accelerometerTestResponse, // 0xA3
    ledTestResponse, // 0xA4
    gyroscopeTestResponse, // 0xA5
    batteryTestResponse, // 0xA6
    burnCodeResponse, // 0xA7
    verifyCodeResponse, // 0xA8
    temperatureTestResponse, // 0xA9
    bluetoothCarrierTestResponse, // 0xAA
    chargeDischargeTestResponse, // 0xAB
    quaternionTestResponse, // 0xAD
    deviceStatusSetResponse, // 0xAE
  };
}
