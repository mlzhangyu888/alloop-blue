import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 设备状态枚举
///
/// 根据协议 7.1 节定义
enum DeviceState {
  /// 绑定状态 (Bind) - 待绑定
  bind(0x00),

  /// 空闲状态 (Idle)
  idle(0x01),

  /// 佩戴状态 (Wearing)
  wearing(0x02),

  /// 测量状态 (Measuring)
  measuring(0x03),

  /// 在仓状态 (Inbox)
  inbox(0x04),

  /// 工厂状态 (Factory)
  factory_(0x05),

  /// 运动模式 (Sports)
  sports(0x06),

  /// 睡眠状态 (Sleep)
  sleep(0x07);

  const DeviceState(this.value);

  final int value;

  static DeviceState fromValue(int value) {
    return DeviceState.values.firstWhere(
      (e) => e.value == value,
      orElse: () => DeviceState.idle,
    );
  }

  /// 是否需要绑定
  bool get needBind => this == DeviceState.bind;

  /// 是否在充电仓中
  bool get isInbox => this == DeviceState.inbox;

  /// 是否可操作（非在仓状态）
  bool get isOperable => this != DeviceState.inbox;
}

/// OSA 监测计划状态
enum OsaPlanStatus {
  /// 监测计划关闭
  closed(0x00),

  /// OSA 监测中
  monitoring(0x01),

  /// 待关闭状态
  pendingClose(0x02);

  const OsaPlanStatus(this.value);

  final int value;

  static OsaPlanStatus fromValue(int value) {
    return OsaPlanStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => OsaPlanStatus.closed,
    );
  }
}

/// 授权响应数据
///
/// 根据协议 7.1 节，授权 Step1 成功后设备返回的完整状态信息
///
/// Content 数据格式（从 Step 字段开始，约 36 字节）：
/// - [0] Step: 0x01 表示 Step1
/// - [1] Status: 0x00 表示成功
/// - [2] BatteryLevel: 电量 0-100%
/// - [3] DeviceState: 设备状态
/// - [4-6] Steps: 当前步数 (3B)
/// - [7-8] TempA: 温度A (0.1°C)
/// - [9-10] TempB: 温度B
/// - [11-12] TempC: 温度C
/// - [13-14] TempD: 温度D
/// - [15] measureInterval: ECO 模式 (0x00=标准, 0x01=节能)
/// - [16] MonitorStatus: OSA 测量状态
/// - [17] MonitorPlanStatus: 监测计划状态
/// - [18-19] Volt: 电池电压 (mV)
/// - [20] debugInfo: Debug 信息标志
/// - [21-23] oneIdacCode: IDAC 码 (3B)
/// - [24] ringSize: 指环尺寸 6-14
/// - [25] gender: 性别 (1=男, 2=女, 3=其他)
/// - [26] age: 年龄
/// - [27] weight: 体重 (kg)
/// - [28] height: 身高 (cm)
/// - [29] historyData: 历史数据标志位
/// - [30] MTU: 指环端 MTU
/// - [31-34] curUTC: 当前 UTC 时间戳
/// - [35] SportsMonitor: 运动监测状态
class AuthResponse {
  // ==================== 基础信息 ====================

  /// 结果码 (0x00 = 成功)
  final int result;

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

  // ==================== 模式与状态 ====================

  /// 测量间隔模式 (0x00=标准模式, 0x01=节能模式)
  final int measureInterval;

  /// 是否在 ECO/节能模式
  bool get isEcoMode => measureInterval == 0x01;

  /// OSA 监测状态 (0x01 = 处于 OSA 测量状态)
  final int monitorStatus;

  /// 是否在 OSA 监测中
  bool get isOsaMonitoring => monitorStatus == 0x01;

  /// 监测计划状态
  final OsaPlanStatus osaPlanStatus;

  /// 监测计划状态原始值
  final int osaPlanStatusRaw;

  // ==================== 硬件信息 ====================

  /// 电池电压 (mV)
  final int voltage;

  /// Debug 信息标志 (0x00=不包含, 0x01=包含)
  final int debugInfo;

  /// 是否包含 Debug 信息
  bool get hasDebugInfo => debugInfo == 0x01;

  /// IDAC 码
  final int idacCode;

  /// 指环尺寸 (6-14)
  final int ringSize;

  // ==================== 用户信息 ====================

  /// 性别 (1=男, 2=女, 3=其他)
  final int gender;

  /// 年龄
  final int age;

  /// 体重 (kg)
  final int weight;

  /// 身高 (cm)
  final int height;

  // ==================== 数据状态 ====================

  /// 历史数据标志位
  final int historyDataFlags;

  /// MTU 大小
  final int mtu;

  /// 当前 UTC 时间戳（基于 2020/1/1 0:0:0）
  final int currentUtc;

  /// 运动监测状态 (0x00=关闭, 0x01=开启)
  final int sportsMonitor;

  /// 运动监测是否开启
  bool get isSportsMonitorEnabled => sportsMonitor == 0x01;

  // ==================== 原始数据 ====================

  /// 原始响应数据
  final List<int> rawData;

  const AuthResponse({
    required this.result,
    required this.batteryLevel,
    required this.deviceState,
    required this.deviceStateRaw,
    required this.steps,
    this.tempA,
    this.tempB,
    this.tempC,
    this.tempD,
    required this.measureInterval,
    required this.monitorStatus,
    required this.osaPlanStatus,
    required this.osaPlanStatusRaw,
    required this.voltage,
    required this.debugInfo,
    required this.idacCode,
    required this.ringSize,
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
    required this.historyDataFlags,
    required this.mtu,
    required this.currentUtc,
    required this.sportsMonitor,
    required this.rawData,
  });

  /// 从字节数组解析授权响应
  ///
  /// [bytes] Content 部分的字节数组（不包含 Type=0x81）
  /// 数据从 Step 字段开始
  factory AuthResponse.fromBytes(List<int> bytes) {
    // 最小长度检查（至少需要 30 字节才能解析基本字段）
    if (bytes.length < 30) {
      throw ArgumentError(
        'Invalid auth response data length: ${bytes.length}, expected >= 30',
      );
    }

    // 注意：bytes[0] = Step (0x00 或 0x01)
    // 对于 Step1 响应，bytes[0] = 0x01

    // [1] Status/Result
    final result = ByteUtils.getUint8(bytes, 1);

    // [2] BatteryLevel
    final batteryLevel = ByteUtils.getUint8(bytes, 2);

    // [3] DeviceState
    final deviceStateRaw = ByteUtils.getUint8(bytes, 3);
    final deviceState = DeviceState.fromValue(deviceStateRaw);

    // [4-6] Steps (3 bytes, 大端序)
    final steps = ByteUtils.getUint24(bytes, 4);

    // [7-8] TempA (2 bytes, 大端序, 0.1°C)
    final tempARaw = ByteUtils.getUint16(bytes, 7);
    final tempA = ByteUtils.rawToTemperature(tempARaw);

    // [9-10] TempB
    final tempBRaw = ByteUtils.getUint16(bytes, 9);
    final tempB = ByteUtils.rawToTemperature(tempBRaw);

    // [11-12] TempC
    final tempCRaw = ByteUtils.getUint16(bytes, 11);
    final tempC = ByteUtils.rawToTemperature(tempCRaw);

    // [13-14] TempD
    final tempDRaw = ByteUtils.getUint16(bytes, 13);
    final tempD = ByteUtils.rawToTemperature(tempDRaw);

    // [15] measureInterval
    final measureInterval = ByteUtils.getUint8(bytes, 15);

    // [16] MonitorStatus
    final monitorStatus = ByteUtils.getUint8(bytes, 16);

    // [17] MonitorPlanStatus
    final osaPlanStatusRaw = ByteUtils.getUint8(bytes, 17);
    final osaPlanStatus = OsaPlanStatus.fromValue(osaPlanStatusRaw);

    // [18-19] Volt (2 bytes, 大端序)
    final voltage = ByteUtils.getUint16(bytes, 18);

    // [20] debugInfo
    final debugInfo = ByteUtils.getUint8(bytes, 20);

    // [21-23] oneIdacCode (3 bytes)
    final idacCode = ByteUtils.getUint24(bytes, 21);

    // [24] ringSize
    final ringSize = ByteUtils.getUint8(bytes, 24);

    // [25] gender
    final gender = ByteUtils.getUint8(bytes, 25);

    // [26] age
    final age = ByteUtils.getUint8(bytes, 26);

    // [27] weight
    final weight = ByteUtils.getUint8(bytes, 27);

    // [28] height
    final height = ByteUtils.getUint8(bytes, 28);

    // [29] historyData
    final historyDataFlags = ByteUtils.getUint8(bytes, 29);

    // [30] MTU (可能不存在于较短的响应中)
    final mtu = bytes.length > 30 ? ByteUtils.getUint8(bytes, 30) : 0;

    // [31-34] curUTC (4 bytes, 大端序)
    final currentUtc = bytes.length > 34 ? ByteUtils.getUint32(bytes, 31) : 0;

    // [35] SportsMonitor
    final sportsMonitor = bytes.length > 35 ? ByteUtils.getUint8(bytes, 35) : 0;

    return AuthResponse(
      result: result,
      batteryLevel: batteryLevel,
      deviceState: deviceState,
      deviceStateRaw: deviceStateRaw,
      steps: steps,
      tempA: tempA,
      tempB: tempB,
      tempC: tempC,
      tempD: tempD,
      measureInterval: measureInterval,
      monitorStatus: monitorStatus,
      osaPlanStatus: osaPlanStatus,
      osaPlanStatusRaw: osaPlanStatusRaw,
      voltage: voltage,
      debugInfo: debugInfo,
      idacCode: idacCode,
      ringSize: ringSize,
      gender: gender,
      age: age,
      weight: weight,
      height: height,
      historyDataFlags: historyDataFlags,
      mtu: mtu,
      currentUtc: currentUtc,
      sportsMonitor: sportsMonitor,
      rawData: bytes,
    );
  }

  // ==================== 便捷方法 ====================

  /// 授权是否成功
  bool get isSuccess => result == 0x00;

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

  /// MTU 是否过低（需要重新申请）
  bool get isMtuTooLow => mtu > 0 && mtu < 100;

  /// 获取性别描述
  String get genderText {
    switch (gender) {
      case 1:
        return 'Male';
      case 2:
        return 'Female';
      case 3:
        return 'Other';
      default:
        return 'Unknown';
    }
  }

  /// 复制并修改某些字段
  AuthResponse copyWith({
    int? result,
    int? batteryLevel,
    DeviceState? deviceState,
    int? deviceStateRaw,
    int? steps,
    double? tempA,
    double? tempB,
    double? tempC,
    double? tempD,
    int? measureInterval,
    int? monitorStatus,
    OsaPlanStatus? osaPlanStatus,
    int? osaPlanStatusRaw,
    int? voltage,
    int? debugInfo,
    int? idacCode,
    int? ringSize,
    int? gender,
    int? age,
    int? weight,
    int? height,
    int? historyDataFlags,
    int? mtu,
    int? currentUtc,
    int? sportsMonitor,
  }) {
    return AuthResponse(
      result: result ?? this.result,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      deviceState: deviceState ?? this.deviceState,
      deviceStateRaw: deviceStateRaw ?? this.deviceStateRaw,
      steps: steps ?? this.steps,
      tempA: tempA ?? this.tempA,
      tempB: tempB ?? this.tempB,
      tempC: tempC ?? this.tempC,
      tempD: tempD ?? this.tempD,
      measureInterval: measureInterval ?? this.measureInterval,
      monitorStatus: monitorStatus ?? this.monitorStatus,
      osaPlanStatus: osaPlanStatus ?? this.osaPlanStatus,
      osaPlanStatusRaw: osaPlanStatusRaw ?? this.osaPlanStatusRaw,
      voltage: voltage ?? this.voltage,
      debugInfo: debugInfo ?? this.debugInfo,
      idacCode: idacCode ?? this.idacCode,
      ringSize: ringSize ?? this.ringSize,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      historyDataFlags: historyDataFlags ?? this.historyDataFlags,
      mtu: mtu ?? this.mtu,
      currentUtc: currentUtc ?? this.currentUtc,
      sportsMonitor: sportsMonitor ?? this.sportsMonitor,
      rawData: rawData,
    );
  }

  @override
  String toString() {
    return '''AuthResponse{
  result: ${isSuccess ? "Success" : "Failed(0x${result.toRadixString(16)})"},
  battery: $batteryLevel%,
  state: $deviceState,
  steps: $steps,
  temp: A=$tempA°C, B=$tempB°C, C=$tempC°C, D=$tempD°C,
  ecoMode: $isEcoMode,
  mtu: $mtu,
  voltage: ${voltage}mV,
  ringSize: $ringSize,
  user: gender=$genderText, age=$age, weight=${weight}kg, height=${height}cm,
  history: HR=$hasHeartRateHistory, Activity=$hasActivityHistory, Sports=$hasSportsHistory
}''';
  }
}
