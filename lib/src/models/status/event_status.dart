import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 错误/警告事件类型
///
/// 根据协议 7.11 节，errcode 字段定义
enum ErrorEvent {
  /// 无错误状态
  none(0x00),

  // ==================== 充电相关错误 ====================

  /// 充电温度过高 (>42℃)，暂停充电
  chargeTempHigh(0x01),

  /// 充电温度过低 (<0°C)，暂停充电
  chargeTempLow(0x02),

  /// 充电温度很低 (0°C~10℃)，慢速充电
  chargeTempVeryLow(0x03),

  /// 充电温度较低 (10℃~18℃)，慢速充电
  chargeTempModLow(0x04),

  /// 充电接触不良，暂停充电
  chargeContactPoor(0x05),

  /// 充电过放，涓流充电
  chargeOverDischarge(0x06),

  /// 充电温度过低，保持保护，暂停充电
  chargeTempLowProtect(0x07),

  // ==================== 硬件故障（无法恢复，需要退换）====================

  /// 电池故障
  batteryFault(0x10),

  /// 通讯总线故障
  busFault(0x11),

  /// 加速度传感器故障
  accSensorFault(0x12),

  /// PPG 传感器故障
  ppgSensorFault(0x13),

  /// 电源管理故障
  powerMgmtFault(0x14),

  /// 温度传感器故障
  tempSensorFault(0x15),

  // ==================== 其他错误 ====================

  /// OTA 升级超时事件
  otaTimeout(0x20),

  /// OTA 升级校验失败事件
  otaVerifyFailed(0x21),

  /// OTA 升级写入失败事件
  otaWriteFailed(0x22);

  const ErrorEvent(this.value);

  final int value;

  static ErrorEvent fromValue(int value) {
    return ErrorEvent.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ErrorEvent.none,
    );
  }

  /// 是否是充电相关错误
  bool get isChargeError => value >= 0x01 && value <= 0x07;

  /// 是否是硬件故障（无法恢复）
  bool get isHardwareFault => value >= 0x10 && value <= 0x15;

  /// 是否是 OTA 相关错误
  bool get isOtaError => value >= 0x20 && value <= 0x22;

  /// 是否需要警告用户（硬件故障）
  bool get needsUserWarning => isHardwareFault;
}

/// 通知事件类型
///
/// 根据协议 7.11 节，events 字段定义
enum NotificationEvent {
  /// 无事件
  none(0x00),

  // ==================== 运动事件 ====================

  /// 久坐提醒事件
  sedentaryReminder(0x01),

  /// 久坐解除事件
  sedentaryRelease(0x02),

  // ==================== 电量通知事件 ====================

  /// 充电完成事件
  chargeComplete(0x11),

  /// 电量不足 (10%-20%)
  batteryLow20(0x12),

  /// 电量不足 (5%-10%)
  batteryLow10(0x13),

  /// 电量不足 (0%-5%)
  batteryLow5(0x14),

  // ==================== OSA 错误 ====================

  /// OSA 低电量导致无法启动错误码
  osaLowBattery(0x20),

  /// OSA 存储已满导致无法启动错误码
  osaStorageFull(0x21);

  const NotificationEvent(this.value);

  final int value;

  static NotificationEvent fromValue(int value) {
    return NotificationEvent.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NotificationEvent.none,
    );
  }

  /// 是否是运动事件
  bool get isSportsEvent => value >= 0x01 && value <= 0x02;

  /// 是否是电量通知事件
  bool get isBatteryEvent => value >= 0x11 && value <= 0x14;

  /// 是否是 OSA 错误
  bool get isOsaError => value >= 0x20 && value <= 0x21;

  /// 是否需要提示用户
  bool get needsNotification => this != NotificationEvent.none;
}

/// 事件状态数据
///
/// 根据协议 7.11 节（事件状态同步 0x11）定义
///
/// Content 数据格式（4 字节）：
/// - [0] ID: 0x11
/// - [1] errcode: 错误（警告）事件
/// - [2] events: 通知事件
/// - [3] powerLevel: 当前电量等级
class EventStatus {
  /// 错误/警告事件
  final ErrorEvent errorEvent;

  /// 错误事件原始值
  final int errorEventRaw;

  /// 通知事件
  final NotificationEvent notificationEvent;

  /// 通知事件原始值
  final int notificationEventRaw;

  /// 当前电量等级 (0-100%)
  final int powerLevel;

  /// 原始响应数据
  final List<int> rawData;

  const EventStatus({
    required this.errorEvent,
    required this.errorEventRaw,
    required this.notificationEvent,
    required this.notificationEventRaw,
    required this.powerLevel,
    required this.rawData,
  });

  /// 从字节数组解析事件状态
  ///
  /// [bytes] Content 部分的字节数组（不包含 Type=0x11）
  ///
  /// 注意：bytes 是 Content 部分，直接从 bytes[0] 开始解析
  factory EventStatus.fromBytes(List<int> bytes) {
    // 最小长度检查（Content 部分：errcode + events + powerLevel = 3 字节）
    if (bytes.length < 3) {
      throw ArgumentError(
        'Invalid event status data length: ${bytes.length}, expected >= 3',
      );
    }

    // [0] errcode
    final errorEventRaw = ByteUtils.getUint8(bytes, 0);
    final errorEvent = ErrorEvent.fromValue(errorEventRaw);

    // [1] events
    final notificationEventRaw = ByteUtils.getUint8(bytes, 1);
    final notificationEvent = NotificationEvent.fromValue(notificationEventRaw);

    // [2] powerLevel
    final powerLevel = ByteUtils.getUint8(bytes, 2);

    return EventStatus(
      errorEvent: errorEvent,
      errorEventRaw: errorEventRaw,
      notificationEvent: notificationEvent,
      notificationEventRaw: notificationEventRaw,
      powerLevel: powerLevel,
      rawData: bytes,
    );
  }

  // ==================== 便捷方法 ====================

  /// 是否有错误事件
  bool get hasError => errorEvent != ErrorEvent.none;

  /// 是否有通知事件
  bool get hasNotification => notificationEvent != NotificationEvent.none;

  /// 是否有任何事件
  bool get hasAnyEvent => hasError || hasNotification;

  /// 是否是充电相关错误
  bool get isChargeError => errorEvent.isChargeError;

  /// 是否是硬件故障（需要警告用户）
  bool get isHardwareFault => errorEvent.isHardwareFault;

  /// 是否是 OTA 相关错误
  bool get isOtaError => errorEvent.isOtaError;

  /// 是否是电量相关通知
  bool get isBatteryNotification => notificationEvent.isBatteryEvent;

  /// 是否是运动相关通知
  bool get isSportsNotification => notificationEvent.isSportsEvent;

  /// 是否需要警告用户（硬件故障）
  bool get needsUserWarning => errorEvent.needsUserWarning;

  /// 是否需要提示用户
  bool get needsNotification => notificationEvent.needsNotification;

  /// 获取错误描述
  String get errorDescription {
    switch (errorEvent) {
      case ErrorEvent.none:
        return '无错误';
      case ErrorEvent.chargeTempHigh:
        return '充电温度过高 (>42℃)，暂停充电';
      case ErrorEvent.chargeTempLow:
        return '充电温度过低 (<0°C)，暂停充电';
      case ErrorEvent.chargeTempVeryLow:
        return '充电温度很低 (0°C~10℃)，慢速充电';
      case ErrorEvent.chargeTempModLow:
        return '充电温度较低 (10℃~18℃)，慢速充电';
      case ErrorEvent.chargeContactPoor:
        return '充电接触不良，暂停充电';
      case ErrorEvent.chargeOverDischarge:
        return '充电过放，涓流充电';
      case ErrorEvent.chargeTempLowProtect:
        return '充电温度过低，保持保护，暂停充电';
      case ErrorEvent.batteryFault:
        return '电池故障';
      case ErrorEvent.busFault:
        return '通讯总线故障';
      case ErrorEvent.accSensorFault:
        return '加速度传感器故障';
      case ErrorEvent.ppgSensorFault:
        return 'PPG 传感器故障';
      case ErrorEvent.powerMgmtFault:
        return '电源管理故障';
      case ErrorEvent.tempSensorFault:
        return '温度传感器故障';
      case ErrorEvent.otaTimeout:
        return 'OTA 升级超时';
      case ErrorEvent.otaVerifyFailed:
        return 'OTA 升级校验失败';
      case ErrorEvent.otaWriteFailed:
        return 'OTA 升级写入失败';
    }
  }

  /// 获取通知描述
  String get notificationDescription {
    switch (notificationEvent) {
      case NotificationEvent.none:
        return '无事件';
      case NotificationEvent.sedentaryReminder:
        return '久坐提醒';
      case NotificationEvent.sedentaryRelease:
        return '久坐解除';
      case NotificationEvent.chargeComplete:
        return '充电完成';
      case NotificationEvent.batteryLow20:
        return '电量不足 (10%-20%)';
      case NotificationEvent.batteryLow10:
        return '电量不足 (5%-10%)';
      case NotificationEvent.batteryLow5:
        return '电量不足 (0%-5%)';
      case NotificationEvent.osaLowBattery:
        return 'OSA 低电量无法启动';
      case NotificationEvent.osaStorageFull:
        return 'OSA 存储已满无法启动';
    }
  }

  @override
  String toString() {
    final parts = <String>[];

    if (hasError) {
      parts.add('error: $errorDescription');
    }

    if (hasNotification) {
      parts.add('event: $notificationDescription');
    }

    parts.add('battery: $powerLevel%');

    return 'EventStatus{${parts.join(', ')}}';
  }
}
