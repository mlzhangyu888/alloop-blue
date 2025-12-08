import 'package:alloop_blue/alloop_blue.dart';

/// 活动信息（4字节位域）
///
/// 包含电量、站立标志、步数、站立时长。
///
/// **位域结构**（32 bits）:
/// ```
/// PowerLevel:      7 bits (bit 31-25) - 电量百分比 (0-100%)
/// DailyActiveFlag: 1 bit  (bit 24)    - 站立标志
/// Steps:          13 bits (bit 23-11) - 步数
/// ActiveSeconds:  11 bits (bit 10-0)  - 站立时长（秒）
/// ```
///
/// **示例解析**:
/// ```dart
/// // 输入: {0xC9, 0x1F, 0x39, 0xF4}
/// // 输出:
/// //   PowerLevel: 100%
/// //   DailyActiveFlag: true
/// //   Steps: 999
/// //   ActiveSeconds: 500
/// ```
class ActiveInfo {
  /// 电量百分比 (0-100%)
  final int powerLevel;

  /// 站立标志
  final bool dailyActiveFlag;

  /// 步数
  final int steps;

  /// 站立时长（秒）
  final int activeSeconds;

  const ActiveInfo({
    required this.powerLevel,
    required this.dailyActiveFlag,
    required this.steps,
    required this.activeSeconds,
  });

  /// 从 4 字节解析
  factory ActiveInfo.fromBytes(List<int> bytes, int offset) {
    if (bytes.length < offset + 4) {
      throw FormatException('ActiveInfo 数据长度不足：需要 4 字节，从偏移量 $offset 开始');
    }

    final b0 = bytes[offset + 0];
    final b1 = bytes[offset + 1];
    final b2 = bytes[offset + 2];
    final b3 = bytes[offset + 3];

    // 拼接成 32 bits
    final bits = (b0 << 24) | (b1 << 16) | (b2 << 8) | b3;

    // 提取字段
    final powerLevel = (bits >> 25) & 0x7F; // bit[31:25]
    final dailyActiveFlag = ((bits >> 24) & 0x01) == 1; // bit[24]
    final steps = (bits >> 11) & 0x1FFF; // bit[23:11]
    final activeSeconds = bits & 0x7FF; // bit[10:0]

    return ActiveInfo(
      powerLevel: powerLevel,
      dailyActiveFlag: dailyActiveFlag,
      steps: steps,
      activeSeconds: activeSeconds,
    );
  }

  @override
  String toString() {
    return 'ActiveInfo('
        'power: $powerLevel%, '
        'active: $dailyActiveFlag, '
        'steps: $steps, '
        'activeSeconds: $activeSeconds'
        ')';
  }
}

/// 温度数据组（一组包含 2 个温度值）
class TemperatureGroup {
  /// 温度 A（以 -30°C 为基准，0.1°C 为单位）
  final int tempARaw;

  /// 温度 B（以 -30°C 为基准，0.1°C 为单位）
  final int tempBRaw;

  const TemperatureGroup({required this.tempARaw, required this.tempBRaw});

  /// 温度 A（摄氏度）
  double get tempA => (tempARaw - 300) / 10.0;

  /// 温度 B（摄氏度）
  double get tempB => (tempBRaw - 300) / 10.0;

  @override
  String toString() {
    return 'Temp(A: ${tempA.toStringAsFixed(1)}°C, B: ${tempB.toStringAsFixed(1)}°C)';
  }
}

/// 历史活动信息 V2 单条记录
///
/// 根据协议03 § 7.23 (指令 0x47) 定义
///
/// **⚠️ 重要**: 仅适用于只有两个温度传感器的型号（如 BOR02）
///
/// 每条记录包含设备状态、电量、步数、温度等全方位数据。
/// 每条记录包含 15 组温度数据，每组 2 个温度值，每个占用 10 bit。
///
/// **温度数据解析**（38 字节）:
/// - 前 35 字节 → 14 组温度数据（28 个温度值）
/// - 最后 3 字节 → 1 组温度数据（2 个温度值）
/// - 每 5 个字节可解析出 2 组温度数据（4 个温度值）
class HistoryActivityRecord {
  // ==================== 基础信息 ====================

  /// 时间戳（UTC，基于 2020/1/1 0:0:0）
  final int utc;

  // ==================== 设备状态 ====================

  /// 设备状态
  final DeviceState deviceState;

  /// 活动信息（电量、站立标志、步数、站立时长）
  final ActiveInfo activeInfo;

  // ==================== 温度数据 ====================

  /// 温度数据列表（15 组）
  ///
  /// 每 5 分钟记录 15 组温度数据，每组包含 2 个温度值。
  final List<TemperatureGroup> temperatureGroups;

  const HistoryActivityRecord({
    required this.utc,
    required this.deviceState,
    required this.activeInfo,
    required this.temperatureGroups,
  });

  /// 从字节数组解析单条记录（47 字节）
  ///
  /// **记录格式**（47 字节）:
  /// ```
  /// [0-3]   UTC (4B)
  /// [4]     DeviceState (1B)
  /// [5-8]   ActiveInfo (4B)
  /// [9-46]  Temp (38B) - 15 组温度数据
  /// ```
  factory HistoryActivityRecord.fromBytes(List<int> bytes, int offset) {
    if (bytes.length < offset + 47) {
      throw FormatException(
        'HistoryActivityRecord 数据长度不足：需要 47 字节，从偏移量 $offset 开始',
      );
    }

    final utc = ByteUtils.getUint32(bytes, offset + 0);
    final deviceState = DeviceState.fromValue(bytes[offset + 4]);
    final activeInfo = ActiveInfo.fromBytes(bytes, offset + 5);

    // 解析 38 字节的温度数据
    final tempBytes = bytes.sublist(offset + 9, offset + 47);
    final temperatureGroups = _parseTemperatureData(tempBytes);

    return HistoryActivityRecord(
      utc: utc,
      deviceState: deviceState,
      activeInfo: activeInfo,
      temperatureGroups: temperatureGroups,
    );
  }

  /// 解析 38 字节的温度数据（15 组，每组 2 个温度值）
  ///
  /// **解析规则**:
  /// - 每 5 个字节 → 2 组温度数据（4 个温度值）
  /// - 前 35 字节 → 14 组温度数据（28 个温度值）
  /// - 最后 3 字节 → 1 组温度数据（2 个温度值）
  ///
  /// **示例**（前 5 个字节）:
  /// ```dart
  /// // 输入: {0x96, 0x65, 0xA9, 0x6E, 0x5C}
  /// // 输出:
  /// //   Temp1A: 601 (30.1°C)
  /// //   Temp1B: 602 (30.2°C)
  /// //   Temp2A: 603 (30.3°C)
  /// //   Temp2B: 604 (30.4°C)
  /// ```
  static List<TemperatureGroup> _parseTemperatureData(List<int> tempBytes) {
    if (tempBytes.length != 38) {
      throw FormatException('温度数据长度错误：期望 38 字节，实际 ${tempBytes.length} 字节');
    }

    final result = <TemperatureGroup>[];

    // 前 35 字节：7 次 × 5 字节 = 14 组温度数据（28 个温度值）
    for (int i = 0; i < 7; i++) {
      final offset = i * 5;
      final temps = _parseTempGroup5Bytes(tempBytes, offset);

      // 每 5 字节产生 2 组温度数据
      result.add(TemperatureGroup(tempARaw: temps[0], tempBRaw: temps[1]));
      result.add(TemperatureGroup(tempARaw: temps[2], tempBRaw: temps[3]));
    }

    // 最后 3 字节：解析 1 组温度数据（2 个温度值）
    final lastTemps = _parseTempGroup3Bytes(tempBytes, 35);
    result.add(
      TemperatureGroup(tempARaw: lastTemps[0], tempBRaw: lastTemps[1]),
    );

    return result;
  }

  /// 解析 5 个字节中的 4 个温度值（2 组）
  ///
  /// 5 字节 (40 bits) = 4 个温度值 × 10 bits
  static List<int> _parseTempGroup5Bytes(List<int> bytes, int offset) {
    final b0 = bytes[offset + 0];
    final b1 = bytes[offset + 1];
    final b2 = bytes[offset + 2];
    final b3 = bytes[offset + 3];
    final b4 = bytes[offset + 4];

    // 拼接成 40 bits
    final bits = (b0 << 32) | (b1 << 24) | (b2 << 16) | (b3 << 8) | b4;

    // 按 10 bits 提取温度值
    final temp1A = (bits >> 30) & 0x3FF; // bit[39:30]
    final temp1B = (bits >> 20) & 0x3FF; // bit[29:20]
    final temp2A = (bits >> 10) & 0x3FF; // bit[19:10]
    final temp2B = bits & 0x3FF; // bit[9:0]

    return [temp1A, temp1B, temp2A, temp2B];
  }

  /// 解析 3 个字节中的 2 个温度值（1 组）
  ///
  /// 3 字节 (24 bits) = 2 个温度值 × 10 bits + 4 bits 填充
  static List<int> _parseTempGroup3Bytes(List<int> bytes, int offset) {
    final b0 = bytes[offset + 0];
    final b1 = bytes[offset + 1];
    final b2 = bytes[offset + 2];

    // 拼接成 24 bits
    final bits = (b0 << 16) | (b1 << 8) | b2;

    // 提取最后 2 个温度值
    final temp15A = (bits >> 10) & 0x3FF; // bit[23:14]（实际只有10 bits）
    final temp15B = bits & 0x3FF; // bit[9:0]

    return [temp15A, temp15B];
  }

  @override
  String toString() {
    return 'HistoryActivityRecord('
        'utc: $utc, '
        'deviceState: $deviceState, '
        'activeInfo: $activeInfo, '
        'tempGroups: ${temperatureGroups.length}'
        ')';
  }
}

/// 历史活动信息 V2 消息
///
/// 根据协议03 § 7.23 (指令 0x47) 定义
///
/// **⚠️ 重要**: 仅适用于只有两个温度传感器的型号（如 BOR02）
///
/// 一条蓝牙消息可以包含多条历史活动记录，记录数量由消息长度动态决定。
/// 每条记录固定占用 47 字节。
///
/// **连续模式支持**:
/// - `seq`: 连续模式序列号（不在协议数据中，由 HistoryDataManager 维护）
class HistoryActivity {
  /// 剩余记录组数（除本数据帧外）
  ///
  /// 表示后续还有多少条消息要发送
  final int restAmount;

  /// 连续模式序列号（用于丢包检测）
  ///
  /// 注意：此字段不在协议数据中，由 HistoryDataManager 维护
  final int? seq;

  /// 本消息包含的历史活动记录列表
  final List<HistoryActivityRecord> records;

  const HistoryActivity({
    required this.restAmount,
    this.seq,
    required this.records,
  });

  /// 从协议字节数组解析（协议03 § 7.23）
  ///
  /// **消息格式**:
  /// ```
  /// [0-1]   restAmount (2B)
  /// [2-48]  Record 1 (47B)
  /// [49-95] Record 2 (47B)
  /// ...
  /// [N-46:N] Record X (47B)
  /// ```
  ///
  /// **参数**:
  /// - [bytes]: 协议数据字节数组（不含 Type 和 BCC）
  /// - [seq]: 连续模式序列号（可选）
  ///
  /// **异常**: 如果数据长度不足或格式错误，抛出 [FormatException]
  factory HistoryActivity.fromBytes(List<int> bytes, {int? seq}) {
    const headerBytes = 2; // restAmount (2B)
    const recordBytes = 47; // 单条记录固定 47 字节

    if (bytes.length < headerBytes) {
      throw FormatException(
        'HistoryActivity 数据长度不足：期望至少 $headerBytes 字节，实际 ${bytes.length} 字节',
      );
    }

    // 1. 解析消息头
    final restAmount = ByteUtils.getUint16(bytes, 0);

    // 2. 计算记录区域长度
    final dataBytes = bytes.length - headerBytes;

    if (dataBytes % recordBytes != 0) {
      throw FormatException(
        'HistoryActivity 数据长度错误：'
        'total=${bytes.length}, data=$dataBytes, not divisible by $recordBytes',
      );
    }

    // 3. 解析多条记录
    final recordCount = dataBytes ~/ recordBytes;
    final records = <HistoryActivityRecord>[];

    for (int i = 0; i < recordCount; i++) {
      final offset = headerBytes + i * recordBytes;
      records.add(HistoryActivityRecord.fromBytes(bytes, offset));
    }

    return HistoryActivity(
      restAmount: restAmount,
      seq: seq,
      records: records,
    );
  }

  @override
  String toString() {
    return 'HistoryActivity('
        'seq: $seq, '
        'restAmount: $restAmount, '
        'records: ${records.length}'
        ')';
  }
}
