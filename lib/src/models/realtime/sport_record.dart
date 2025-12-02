import '../../utils/byte_utils.dart';

/// 实时运动记录数据模型（协议 0x42）
///
/// 运动模式下设备会实时上传运动数据，包括心率、步数、活动当量等。
class SportRecord {
  /// 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 心率值 (bpm)
  final int hr;

  /// 步数
  final int steps;

  /// 活动当量
  final int actiCount;

  /// 心率置信度 (0-255)
  final int confidence;

  /// 心率来源类型
  /// - true: PPG 心率（光学心率）
  /// - false: ACC 心率（加速度计辅助心率）
  final bool isPpgHr;

  SportRecord({
    required this.utc,
    required this.hr,
    required this.steps,
    required this.actiCount,
    required this.confidence,
    required this.isPpgHr,
  });

  /// 从协议字节解析运动记录
  ///
  /// 协议格式：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 4      | utc  | 时间戳（大端） |
  /// | 4    | 1      | hr   | 心率值 |
  /// | 5    | 1      | steps | 步数 |
  /// | 6    | 2      | acti_count | 活动当量（大端） |
  /// | 8    | 1      | conf | 心率置信度 |
  /// | 9    | 1      | info | bit0: 心率类型 (0=PPG, 1=ACC) |
  /// ```
  factory SportRecord.fromBytes(List<int> bytes) {
    if (bytes.length < 10) {
      throw ArgumentError(
        'Invalid SportRecord length: ${bytes.length} (expected >= 10)',
      );
    }

    final utc = ByteUtils.toInt32(bytes, index: 0, unsigned: false);
    final hr = bytes[4];
    final steps = bytes[5];
    final actiCount = ByteUtils.getUint16(bytes, 6);
    final confidence = bytes[8];
    final info = bytes[9];

    // info bit0: 0=PPG心率, 1=ACC心率
    final isPpgHr = (info & 0x01) == 0;

    return SportRecord(
      utc: utc,
      hr: hr,
      steps: steps,
      actiCount: actiCount,
      confidence: confidence,
      isPpgHr: isPpgHr,
    );
  }

  @override
  String toString() {
    return 'SportRecord('
        'utc=$utc, hr=$hr, steps=$steps, actiCount=$actiCount, '
        'conf=$confidence, type=${isPpgHr ? 'PPG' : 'ACC'})';
  }
}
