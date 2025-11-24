/// Alloop 蓝牙协议命令类型定义
class AlloopCommand {
  // ==================== 设备授权 ====================

  /// 设备授权请求 (APP → 设备)
  static const int authorization = 0x01;

  /// 设备授权应答 (设备 → APP)
  static const int authorizationResponse = 0x81;

  // ==================== 设备绑定 ====================

  /// 设备绑定请求 (APP → 设备)
  ///
  /// 绑定设备并上传用户信息
  /// Content: [userId(4), sex(1), age(1), weight(2), height(1)]
  static const int binding = 0x03;

  /// 设备绑定应答 (设备 → APP)
  ///
  /// 返回绑定结果：0x00 成功，其他失败
  static const int bindingResponse = 0x83;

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

  /// 实时加速度数据同步 (设备 → APP)
  static const int realTimeAccDataSync = 0x13;

  /// 实时测量结果同步 (设备 → APP)
  static const int realTimeMeasurementSync = 0x15;

  // ==================== 系统控制 ====================

  /// 系统控制 (APP → 设备)
  static const int systemControl = 0x08;

  /// 系统控制应答 (设备 → APP)
  static const int systemControlResponse = 0x88;

  /// OTA 升级请求 (APP → 设备)
  static const int otaUpgradeRequest = 0x09;

  /// OTA 升级应答 (设备 → APP)
  static const int otaUpgradeResponse = 0x89;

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
      case binding:
        return 'Binding';
      case bindingResponse:
        return 'Binding Response';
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
      case realTimeAccDataSync:
        return 'Real-Time ACC Data Sync';
      case realTimeMeasurementSync:
        return 'Real-Time Measurement Sync';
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
      default:
        return 'Unknown Command (0x${command.toRadixString(16)})';
    }
  }
}
