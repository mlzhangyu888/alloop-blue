import 'package:alloop_blue/src/models/session/auth.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 充电仓状态
///
/// 根据协议 7.7/7.10 节，ChargerStatus 字段包含：
/// - bit[0:6]: 充电仓电量 1~100%
/// - bit7: 充电仓充电状态 (0=非充电, 1=充电中)
/// - 0xFF 表示非充电仓设备
class ChargerStatus {
  /// 原始值
  final int rawValue;

  /// 充电仓电量 (0-100%)
  final int batteryLevel;

  /// 是否在充电中
  final bool isCharging;

  /// 是否是充电仓设备
  final bool isChargerDevice;

  const ChargerStatus({
    required this.rawValue,
    required this.batteryLevel,
    required this.isCharging,
    required this.isChargerDevice,
  });

  /// 从字节值解析
  factory ChargerStatus.fromByte(int value) {
    // 0xFF 表示非充电仓设备
    if (value == 0xFF) {
      return const ChargerStatus(
        rawValue: 0xFF,
        batteryLevel: 0,
        isCharging: false,
        isChargerDevice: false,
      );
    }

    return ChargerStatus(
      rawValue: value,
      batteryLevel: value & 0x7F, // bit[0:6]
      isCharging: (value & 0x80) != 0, // bit7
      isChargerDevice: true,
    );
  }

  @override
  String toString() {
    if (!isChargerDevice) {
      return 'ChargerStatus(not a charger device)';
    }
    return 'ChargerStatus(battery: $batteryLevel%, charging: $isCharging)';
  }
}

/// 设备状态数据
///
/// 根据协议 7.7 节（设备状态请求应答 0x87）和
/// 7.10 节（设备状态同步 0x10）定义
///
/// Content 数据格式（18 字节）：
/// - [0] BatteryLevel: 电量 0-100%
/// - [1] DeviceState: 设备状态
/// - [2-4] Steps: 当前步数 (3B)
/// - [5-6] TempA: 温度A (0.1°C)
/// - [7-8] TempB: 温度B
/// - [9-10] TempC: 温度C
/// - [11-12] TempD: 温度D
/// - [13-14] Volt: 电池电压 (mV)
/// - [15] HistoryData: 历史数据标志位
/// - [16] ChargerStatus: 充电仓状态
class DeviceStatus {
  // ==================== 基础信息 ====================

  /// 电量 (0-100%)
  final int batteryLevel;

  /// 设备状态
  final DeviceState deviceState;

  /// 设备状态原始值
  final int deviceStateRaw;

  // ==================== 运动数据 ====================

  /// 当前累计步数
  final int steps;

  // ==================== 温度数据 ====================

  /// 温度 A (°C)，单位 0.1°C
  final double? tempA;

  /// 温度 B (°C)
  final double? tempB;

  /// 温度 C (°C)
  final double? tempC;

  /// 温度 D (°C)
  final double? tempD;

  // ==================== 硬件信息 ====================

  /// 电池电压 (mV)
  final int voltage;

  // ==================== 数据状态 ====================

  /// 历史数据标志位
  final int historyDataFlags;

  /// 充电仓状态
  final ChargerStatus chargerStatus;

  // ==================== 原始数据 ====================

  /// 原始响应数据
  final List<int> rawData;

  const DeviceStatus({
    required this.batteryLevel,
    required this.deviceState,
    required this.deviceStateRaw,
    required this.steps,
    this.tempA,
    this.tempB,
    this.tempC,
    this.tempD,
    required this.voltage,
    required this.historyDataFlags,
    required this.chargerStatus,
    required this.rawData,
  });

  /// 从字节数组解析设备状态
  ///
  /// [bytes] Content 部分的字节数组（不包含 Type）
  ///
  /// 注意：对于 0x87 响应，bytes 直接是 content；
  /// 对于 0x10 通知，bytes 也是 content（不含 ID）
  factory DeviceStatus.fromBytes(List<int> bytes) {
    // 最小长度检查（至少需要 17 字节）
    if (bytes.length < 17) {
      throw ArgumentError(
        'Invalid device status data length: ${bytes.length}, expected >= 17',
      );
    }

    // [0] BatteryLevel
    final batteryLevel = ByteUtils.getUint8(bytes, 0);

    // [1] DeviceState
    final deviceStateRaw = ByteUtils.getUint8(bytes, 1);
    final deviceState = DeviceState.fromValue(deviceStateRaw);

    // [2-4] Steps (3 bytes, 大端序)
    final steps = ByteUtils.getUint24(bytes, 2);

    // [5-6] TempA (2 bytes, 大端序, 0.1°C)
    final tempARaw = ByteUtils.getUint16(bytes, 5);
    final tempA = ByteUtils.rawToTemperature(tempARaw);

    // [7-8] TempB
    final tempBRaw = ByteUtils.getUint16(bytes, 7);
    final tempB = ByteUtils.rawToTemperature(tempBRaw);

    // [9-10] TempC
    final tempCRaw = ByteUtils.getUint16(bytes, 9);
    final tempC = ByteUtils.rawToTemperature(tempCRaw);

    // [11-12] TempD
    final tempDRaw = ByteUtils.getUint16(bytes, 11);
    final tempD = ByteUtils.rawToTemperature(tempDRaw);

    // [13-14] Volt (2 bytes, 大端序)
    final voltage = ByteUtils.getUint16(bytes, 13);

    // [15] HistoryData
    final historyDataFlags = ByteUtils.getUint8(bytes, 15);

    // [16] ChargerStatus
    final chargerStatusRaw = ByteUtils.getUint8(bytes, 16);
    final chargerStatus = ChargerStatus.fromByte(chargerStatusRaw);

    return DeviceStatus(
      batteryLevel: batteryLevel,
      deviceState: deviceState,
      deviceStateRaw: deviceStateRaw,
      steps: steps,
      tempA: tempA,
      tempB: tempB,
      tempC: tempC,
      tempD: tempD,
      voltage: voltage,
      historyDataFlags: historyDataFlags,
      chargerStatus: chargerStatus,
      rawData: bytes,
    );
  }

  // ==================== 便捷方法 ====================

  /// 是否有历史心率血氧数据 (bit0)
  bool get hasHeartRateHistory => ByteUtils.isBitSet(historyDataFlags, 0);

  /// 是否有历史活动数据 (bit1)
  bool get hasActivityHistory => ByteUtils.isBitSet(historyDataFlags, 1);

  /// 是否有历史运动模式记录 (bit2)
  bool get hasSportsHistory => ByteUtils.isBitSet(historyDataFlags, 2);

  /// 是否有 Trace Debug 记录 (bit3)
  bool get hasTraceDebug => ByteUtils.isBitSet(historyDataFlags, 3);

  /// 是否有离线 OSA 记录 (bit4)
  bool get hasOfflineOsa => ByteUtils.isBitSet(historyDataFlags, 4);

  /// 是否有运动特征记录 (bit6)
  bool get hasSportsFeature => ByteUtils.isBitSet(historyDataFlags, 6);

  /// 是否有任何历史数据需要同步
  bool get hasAnyHistoryData => historyDataFlags > 0;

  /// 设备是否需要绑定
  bool get needBind => deviceState.needBind;

  /// 设备是否在充电仓中
  bool get isInbox => deviceState.isInbox;

  /// 设备是否可操作（非在仓状态）
  bool get isOperable => deviceState.isOperable;

  /// 是否是充电仓设备
  bool get isChargerDevice => chargerStatus.isChargerDevice;

  /// 充电仓是否在充电
  bool get isChargerCharging => chargerStatus.isCharging;

  /// 充电仓电量
  int get chargerBatteryLevel => chargerStatus.batteryLevel;

  /// 复制并修改某些字段
  DeviceStatus copyWith({
    int? batteryLevel,
    DeviceState? deviceState,
    int? deviceStateRaw,
    int? steps,
    double? tempA,
    double? tempB,
    double? tempC,
    double? tempD,
    int? voltage,
    int? historyDataFlags,
    ChargerStatus? chargerStatus,
  }) {
    return DeviceStatus(
      batteryLevel: batteryLevel ?? this.batteryLevel,
      deviceState: deviceState ?? this.deviceState,
      deviceStateRaw: deviceStateRaw ?? this.deviceStateRaw,
      steps: steps ?? this.steps,
      tempA: tempA ?? this.tempA,
      tempB: tempB ?? this.tempB,
      tempC: tempC ?? this.tempC,
      tempD: tempD ?? this.tempD,
      voltage: voltage ?? this.voltage,
      historyDataFlags: historyDataFlags ?? this.historyDataFlags,
      chargerStatus: chargerStatus ?? this.chargerStatus,
      rawData: rawData,
    );
  }

  @override
  String toString() {
    return '''DeviceStatus{
  battery: $batteryLevel%,
  state: $deviceState,
  steps: $steps,
  temp: A=$tempA°C, B=$tempB°C, C=$tempC°C, D=$tempD°C,
  voltage: ${voltage}mV,
  charger: $chargerStatus,
  history: HR=$hasHeartRateHistory, Activity=$hasActivityHistory, Sports=$hasSportsHistory
}''';
  }
}
