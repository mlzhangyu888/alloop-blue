import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 历史测量信息单条记录
///
/// 包含心率、血氧、HRV、呼吸率等核心健康数据。
/// 每条记录包含 5 个活动当量（acti_count），每个占用 1.5 字节（12 bits）。
///
/// **复杂字段解析**:
/// - `actiCount`: 5个活动当量，每个12 bits，共60 bits（7.5字节）
/// - `info`: 4 bits 位域（bit0: HR测量结果, bit1: SPO2测量结果, bit2: 测量源, bit3: 测量类型）
class HistoryMeasurementRecord {
  // ==================== 基础信息 ====================

  /// 时间戳（UTC，基于 2020/1/1 0:0:0）
  final int utc;

  // ==================== 测量数据 ====================

  /// 心率值（有效范围：30~199）
  ///
  /// 低于 30 的值为标识码
  final int hr;

  /// 心率变异性（HRV）
  final int hrv;

  /// 心率值置信度
  final int conf;

  /// 呼吸率（有效范围：1~30）
  final int resprate;

  /// 血氧饱和度（SpO2）
  final int spo2;

  /// 每 2.5 分钟活动类型
  final int item2p5;

  /// 活动当量列表（5个值，每个 12 bits）
  ///
  /// 示例：{0x01,0x12,0x34,0x56,0x78,0x9A,0xBC,0xCD}
  /// 解析：[0x011, 0x234, 0x567, 0x89A, 0xBCD]
  final List<int> actiCount;

  // ==================== 测量信息位域 ====================

  /// HR 测量结果（bit0）
  ///
  /// - true: 测量成功
  /// - false: 测量失败
  final bool hrSuccess;

  /// SPO2 测量结果（bit1）
  ///
  /// - true: 测量成功
  /// - false: 测量失败
  final bool spo2Success;

  /// 测量源（bit2）
  ///
  /// - true: 绿光
  /// - false: 红光红外
  final bool isGreenLight;

  /// 测量类型（bit3）
  ///
  /// - 0: 普通日常测量
  /// - 1: 运动日常测量
  final int measurementType;

  /// 自动运动类型（仅当 measurementType=1 时有效）
  ///
  /// - 0x00: 无效（需评估数据库字段）
  /// - 0x01: 自动健走
  /// - 0x02: 自动跑步
  /// - 0x03: 自动户外骑行
  /// - 0x04: 球类运动
  /// - 其他: 待定
  final int? autoSportType;

  const HistoryMeasurementRecord({
    required this.utc,
    required this.hr,
    required this.hrv,
    required this.conf,
    required this.resprate,
    required this.spo2,
    required this.item2p5,
    required this.actiCount,
    required this.hrSuccess,
    required this.spo2Success,
    required this.isGreenLight,
    required this.measurementType,
    this.autoSportType,
  });

  /// 从字节数组解析单条记录（18 字节）
  ///
  /// **记录格式**（18 字节）:
  /// ```
  /// [0-3]   UTC (4B)
  /// [4]     hr (1B)
  /// [5]     hrv (1B)
  /// [6]     conf (1B)
  /// [7]     resprate (1B)
  /// [8]     spo2 (1B)
  /// [9]     item2p5 (1B)
  /// [10-17] actiCount[5] + info (7.5B + 0.5B = 8B)
  /// ```
  factory HistoryMeasurementRecord.fromBytes(List<int> bytes, int offset) {
    if (bytes.length < offset + 18) {
      throw FormatException(
        'HistoryMeasurementRecord 数据长度不足：需要 18 字节，从偏移量 $offset 开始',
      );
    }

    // 1. 基础字段解析
    final utc = ByteUtils.getUint32(bytes, offset + 0);
    final hr = bytes[offset + 4];
    final hrv = bytes[offset + 5];
    final conf = bytes[offset + 6];
    final resprate = bytes[offset + 7];
    final spo2 = bytes[offset + 8];
    final item2p5 = bytes[offset + 9];

    // 2. 解析 acti_count (5个活动当量 + info)
    // 读取 8 个字节（60 bits acti_count + 4 bits info）
    final actiData = _parseActiCountAndInfo(bytes, offset + 10);
    final actiCount = actiData['actiCount'] as List<int>;
    final info = actiData['info'] as int;

    // 3. 解析 info 位域
    final hrSuccess = (info & 0x01) == 0; // bit0: 0=成功, 1=失败
    final spo2Success = (info & 0x02) == 0; // bit1: 0=成功, 1=失败
    final isGreenLight = (info & 0x04) == 0; // bit2: 0=绿光, 1=红光红外
    final measurementType = (info & 0x08) >> 3; // bit3: 0=普通, 1=运动

    // 4. 如果是运动日常类型，解析 autoSportType (bit[0:2])
    final autoSportType = (measurementType == 1) ? (info & 0x07) : null;

    return HistoryMeasurementRecord(
      utc: utc,
      hr: hr,
      hrv: hrv,
      conf: conf,
      resprate: resprate,
      spo2: spo2,
      item2p5: item2p5,
      actiCount: actiCount,
      hrSuccess: hrSuccess,
      spo2Success: spo2Success,
      isGreenLight: isGreenLight,
      measurementType: measurementType,
      autoSportType: autoSportType,
    );
  }

  /// 解析活动当量和 info 字段
  ///
  /// 数据格式：8 个字节（从 offset 开始）
  /// - 前 60 bits (7.5 字节): 5 个活动当量，每个 12 bits
  /// - 后 4 bits (0.5 字节): info 测量信息
  ///
  /// 示例输入：{0x01,0x12,0x34,0x56,0x78,0x9A,0xBC,0xDE}
  /// 解析结果：
  /// - acti_count[0] = 0x011 = 17
  /// - acti_count[1] = 0x234 = 564
  /// - acti_count[2] = 0x567 = 1383
  /// - acti_count[3] = 0x89A = 2202
  /// - acti_count[4] = 0xBCD = 3021
  /// - info = 0xE = 14
  static Map<String, dynamic> _parseActiCountAndInfo(
      List<int> bytes, int offset) {
    if (bytes.length < offset + 8) {
      throw FormatException(
        'ActiCount 数据长度不足：期望 8 字节，从偏移量 $offset 开始',
      );
    }

    final b0 = bytes[offset + 0];
    final b1 = bytes[offset + 1];
    final b2 = bytes[offset + 2];
    final b3 = bytes[offset + 3];
    final b4 = bytes[offset + 4];
    final b5 = bytes[offset + 5];
    final b6 = bytes[offset + 6];
    final b7 = bytes[offset + 7];

    // 拼接成 64 bits (前 60 bits 是 acti_count, 后 4 bits 是 info)
    final bits = (b0 << 56) |
        (b1 << 48) |
        (b2 << 40) |
        (b3 << 32) |
        (b4 << 24) |
        (b5 << 16) |
        (b6 << 8) |
        b7;

    // 提取 5 个活动当量（每个 12 bits）
    final actiCount0 = (bits >> 52) & 0xFFF; // bit[63:52]
    final actiCount1 = (bits >> 40) & 0xFFF; // bit[51:40]
    final actiCount2 = (bits >> 28) & 0xFFF; // bit[39:28]
    final actiCount3 = (bits >> 16) & 0xFFF; // bit[27:16]
    final actiCount4 = (bits >> 4) & 0xFFF; // bit[15:4]

    // 提取 info（最后 4 bits）
    final info = bits & 0x0F; // bit[3:0]

    return {
      'actiCount': [actiCount0, actiCount1, actiCount2, actiCount3, actiCount4],
      'info': info,
    };
  }

  @override
  String toString() {
    return 'HistoryMeasurementRecord('
        'utc: $utc, '
        'hr: $hr, '
        'spo2: $spo2, '
        'hrv: $hrv, '
        'resprate: $resprate, '
        'hrSuccess: $hrSuccess, '
        'spo2Success: $spo2Success'
        ')';
  }
}

/// 历史测量信息消息
///
/// 根据协议02 § 7.19 (指令 0x40) 定义
///
/// 一条蓝牙消息可以包含多条历史测量记录，记录数量由消息长度动态决定。
/// 每条记录固定占用 18 字节。
///
/// **连续模式支持**:
/// - `seq`: 连续模式序列号（不在协议数据中，由 HistoryDataManager 维护）
/// - 用于丢包检测和重传机制
class HistoryMeasurement {
  /// 剩余记录组数（除本数据帧外）
  ///
  /// 表示后续还有多少条消息要发送
  final int restAmount;

  /// 连续模式序列号（用于丢包检测）
  ///
  /// 注意：此字段不在协议数据中，由 HistoryDataManager 维护
  final int? seq;

  /// 本消息包含的历史测量记录列表
  final List<HistoryMeasurementRecord> records;

  const HistoryMeasurement({
    required this.restAmount,
    this.seq,
    required this.records,
  });

  /// 从协议字节数组解析（协议02 § 7.19）
  ///
  /// **消息格式**:
  /// ```
  /// [0-1]   restAmount (2B)
  /// [2-19]  Record 1 (18B)
  /// [20-37] Record 2 (18B)
  /// ...
  /// [N-17:N] Record X (18B)
  /// ```
  ///
  /// **参数**:
  /// - [bytes]: 协议数据字节数组（不含 Type 和 BCC）
  /// - [seq]: 连续模式序列号（可选）
  ///
  /// **异常**: 如果数据长度不足或格式错误，抛出 [FormatException]
  factory HistoryMeasurement.fromBytes(List<int> bytes, {int? seq}) {
    const headerBytes = 2; // restAmount (2B)
    const recordBytes = 18; // 单条记录固定 18 字节

    if (bytes.length < headerBytes) {
      throw FormatException(
        'HistoryMeasurement 数据长度不足：期望至少 $headerBytes 字节，实际 ${bytes.length} 字节',
      );
    }

    // 1. 解析消息头
    final restAmount = ByteUtils.getUint16(bytes, 0);

    // 2. 计算记录区域长度
    final dataBytes = bytes.length - headerBytes;

    if (dataBytes % recordBytes != 0) {
      throw FormatException(
        'HistoryMeasurement 数据长度错误：'
        'total=${bytes.length}, data=$dataBytes, not divisible by $recordBytes',
      );
    }

    // 3. 解析多条记录
    final recordCount = dataBytes ~/ recordBytes;
    final records = <HistoryMeasurementRecord>[];

    for (int i = 0; i < recordCount; i++) {
      final offset = headerBytes + i * recordBytes;
      records.add(HistoryMeasurementRecord.fromBytes(bytes, offset));
    }

    return HistoryMeasurement(
      restAmount: restAmount,
      seq: seq,
      records: records,
    );
  }

  @override
  String toString() {
    return 'HistoryMeasurement('
        'seq: $seq, '
        'restAmount: $restAmount, '
        'records: ${records.length}'
        ')';
  }
}
