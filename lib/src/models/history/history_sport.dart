import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 历史运动记录单条记录
///
/// 包含运动模式下产生的记录，含心率、步数、活动当量。
/// 标识心率来源（PPG 或 ACC）。
class HistorySportRecord {
  // ==================== 基础信息 ====================

  /// 时间戳（UTC，基于 2020/1/1 0:0:0）
  final int utc;

  // ==================== 测量数据 ====================

  /// 心率值
  final int hr;

  /// 步数
  final int steps;

  /// 活动当量
  final int actiCount;

  /// 心率值置信度
  final int conf;

  // ==================== 测量信息 ====================

  /// 心率来源类型（bit0）
  ///
  /// - 0: PPG 心率
  /// - 1: ACC 心率（加速度计辅助心率）
  final int hrSourceType;

  const HistorySportRecord({
    required this.utc,
    required this.hr,
    required this.steps,
    required this.actiCount,
    required this.conf,
    required this.hrSourceType,
  });

  /// 从字节数组解析单条记录（10 字节）
  ///
  /// **记录格式**（10 字节）:
  /// ```
  /// [0-3]   UTC (4B)
  /// [4]     hr (1B)
  /// [5]     steps (1B)
  /// [6-7]   actiCount (2B)
  /// [8]     conf (1B)
  /// [9]     info (1B)
  /// ```
  factory HistorySportRecord.fromBytes(List<int> bytes, int offset) {
    if (bytes.length < offset + 10) {
      throw FormatException(
        'HistorySportRecord 数据长度不足：需要 10 字节，从偏移量 $offset 开始',
      );
    }

    final utc = ByteUtils.getUint32(bytes, offset + 0);
    final hr = bytes[offset + 4];
    final steps = bytes[offset + 5];
    final actiCount = ByteUtils.getUint16(bytes, offset + 6);
    final conf = bytes[offset + 8];
    final info = bytes[offset + 9];

    // 解析 info 位域
    final hrSourceType = info & 0x01; // bit0: 0=PPG, 1=ACC

    return HistorySportRecord(
      utc: utc,
      hr: hr,
      steps: steps,
      actiCount: actiCount,
      conf: conf,
      hrSourceType: hrSourceType,
    );
  }

  /// 心率来源描述
  String get hrSourceDescription {
    return hrSourceType == 0 ? 'PPG心率' : 'ACC心率';
  }

  @override
  String toString() {
    return 'HistorySportRecord('
        'utc: $utc, '
        'hr: $hr, '
        'steps: $steps, '
        'actiCount: $actiCount, '
        'hrSource: $hrSourceDescription'
        ')';
  }
}

/// 历史运动记录消息
///
/// 根据协议02 § 7.20 (指令 0x41) 定义
///
/// 一条蓝牙消息可以包含多条历史运动记录，记录数量由消息长度动态决定。
/// 每条记录固定占用 10 字节。
///
/// **连续模式支持**:
/// - `seq`: 连续模式序列号（不在协议数据中，由 HistoryDataManager 维护）
class HistorySport {
  /// 剩余记录组数（除本数据帧外）
  ///
  /// 表示后续还有多少条消息要发送
  final int restAmount;

  /// 连续模式序列号（用于丢包检测）
  ///
  /// 注意：此字段不在协议数据中，由 HistoryDataManager 维护
  final int? seq;

  /// 本消息包含的历史运动记录列表
  final List<HistorySportRecord> records;

  const HistorySport({
    required this.restAmount,
    this.seq,
    required this.records,
  });

  /// 从协议字节数组解析（协议02 § 7.20）
  ///
  /// **消息格式**:
  /// ```
  /// [0-1]   restAmount (2B)
  /// [2-11]  Record 1 (10B)
  /// [12-21] Record 2 (10B)
  /// ...
  /// [N-9:N] Record X (10B)
  /// ```
  ///
  /// **参数**:
  /// - [bytes]: 协议数据字节数组（不含 Type 和 BCC）
  /// - [seq]: 连续模式序列号（可选）
  ///
  /// **异常**: 如果数据长度不足或格式错误，抛出 [FormatException]
  factory HistorySport.fromBytes(List<int> bytes, {int? seq}) {
    const headerBytes = 2; // restAmount (2B)
    const recordBytes = 10; // 单条记录固定 10 字节

    if (bytes.length < headerBytes) {
      throw FormatException(
        'HistorySport 数据长度不足：期望至少 $headerBytes 字节，实际 ${bytes.length} 字节',
      );
    }

    // 1. 解析消息头
    final restAmount = ByteUtils.getUint16(bytes, 0);

    // 2. 计算记录区域长度
    final dataBytes = bytes.length - headerBytes;

    if (dataBytes % recordBytes != 0) {
      throw FormatException(
        'HistorySport 数据长度错误：'
        'total=${bytes.length}, data=$dataBytes, not divisible by $recordBytes',
      );
    }

    // 3. 解析多条记录
    final recordCount = dataBytes ~/ recordBytes;
    final records = <HistorySportRecord>[];

    for (int i = 0; i < recordCount; i++) {
      final offset = headerBytes + i * recordBytes;
      records.add(HistorySportRecord.fromBytes(bytes, offset));
    }

    return HistorySport(
      restAmount: restAmount,
      seq: seq,
      records: records,
    );
  }

  @override
  String toString() {
    return 'HistorySport('
        'seq: $seq, '
        'restAmount: $restAmount, '
        'records: ${records.length}'
        ')';
  }
}
