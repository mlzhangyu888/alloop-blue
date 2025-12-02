import '../../utils/byte_utils.dart';

/// 算法验证心率数据（协议 0x16）
///
/// 工厂模式下用于心率算法验证，实时上传完整的心率测量数据
class VerificationHrData {
  /// 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 心率值 (bpm)
  final int hr;

  /// 心率变异性 (HRV)
  final int hrv;

  /// 呼吸率 (breaths/min)
  final int resprate;

  /// 加速度当量
  final int actiCount;

  /// 每2.5分钟活动类型
  final int item2p5;

  /// 测量是否成功
  final bool measurementSuccess;

  /// 信号来源：true=绿光, false=红光红外
  final bool isGreenLight;

  /// 心率置信度 (0-15)
  final int confidence;

  /// 活动类型
  final int movClass;

  /// Debug note 信息（20字节）
  /// 仅当授权响应中的 debugInfo=1 时有效
  final List<int>? note;

  VerificationHrData({
    required this.utc,
    required this.hr,
    required this.hrv,
    required this.resprate,
    required this.actiCount,
    required this.item2p5,
    required this.measurementSuccess,
    required this.isGreenLight,
    required this.confidence,
    required this.movClass,
    this.note,
  });

  /// 从协议字节解析验证心率数据
  ///
  /// 协议格式：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 4      | UTC  | 时间戳（大端） |
  /// | 4    | 1      | hr   | 心率值 |
  /// | 5    | 2      | hrv  | 心率变异性（大端） |
  /// | 7    | 1      | resprate | 呼吸率 |
  /// | 8    | 2      | acti_count | 加速度当量（大端） |
  /// | 10   | 1      | item2p5 | 每2.5分钟活动类型 |
  /// | 11   | 1      | info | bit0:测量结果, bit1:信号来源, bit4-7:置信度 |
  /// | 12   | 1      | mov_class | 活动类型 |
  /// | 13   | 20     | note | debug note（可选） |
  /// ```
  factory VerificationHrData.fromBytes(List<int> bytes) {
    if (bytes.length < 13) {
      throw ArgumentError(
        'Invalid VerificationHrData length: ${bytes.length} (expected >= 13)',
      );
    }

    final utc = ByteUtils.toInt32(bytes, index: 0, unsigned: false);
    final hr = bytes[4];
    final hrv = ByteUtils.getUint16(bytes, 5);
    final resprate = bytes[7];
    final actiCount = ByteUtils.getUint16(bytes, 8);
    final item2p5 = bytes[10];
    final info = bytes[11];
    final movClass = bytes[12];

    // 解析 info 字段
    final measurementSuccess = (info & 0x01) == 0; // bit0=0 表示成功
    final isGreenLight = (info & 0x02) == 0; // bit1=0 表示绿光
    final confidence = (info >> 4) & 0x0F; // bit4-7 为置信度

    // 解析可选的 debug note
    List<int>? note;
    if (bytes.length >= 33) {
      // 包含 20 字节 note
      note = bytes.sublist(13, 33);
    }

    return VerificationHrData(
      utc: utc,
      hr: hr,
      hrv: hrv,
      resprate: resprate,
      actiCount: actiCount,
      item2p5: item2p5,
      measurementSuccess: measurementSuccess,
      isGreenLight: isGreenLight,
      confidence: confidence,
      movClass: movClass,
      note: note,
    );
  }

  @override
  String toString() {
    return 'VerificationHrData('
        'utc=$utc, hr=$hr, hrv=$hrv, resprate=$resprate, '
        'actiCount=$actiCount, success=$measurementSuccess, '
        'source=${isGreenLight ? 'Green' : 'Red/IR'}, '
        'conf=$confidence, movClass=$movClass)';
  }
}

/// 算法验证血氧数据（协议 0x17）
///
/// 工厂模式下用于血氧算法验证，实时上传血氧测量数据
class VerificationSpo2Data {
  /// 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 血氧饱和度 (%)
  final int spo2;

  /// 测量是否成功
  final bool measurementSuccess;

  /// 时间是否已同步：true=已同步, false=未同步
  final bool timeSync;

  VerificationSpo2Data({
    required this.utc,
    required this.spo2,
    required this.measurementSuccess,
    required this.timeSync,
  });

  /// 从协议字节解析验证血氧数据
  ///
  /// 协议格式：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 4      | UTC  | 时间戳（大端） |
  /// | 4    | 1      | spo2 | 血氧值 |
  /// | 5    | 1      | info | bit0:测量结果, bit3:时间同步 |
  /// ```
  factory VerificationSpo2Data.fromBytes(List<int> bytes) {
    if (bytes.length < 6) {
      throw ArgumentError(
        'Invalid VerificationSpo2Data length: ${bytes.length} (expected >= 6)',
      );
    }

    final utc = ByteUtils.toInt32(bytes, index: 0, unsigned: false);
    final spo2 = bytes[4];
    final info = bytes[5];

    // 解析 info 字段
    final measurementSuccess = (info & 0x01) == 0; // bit0=0 表示成功
    final timeSync = (info & 0x08) == 0; // bit3=0 表示时间已同步

    return VerificationSpo2Data(
      utc: utc,
      spo2: spo2,
      measurementSuccess: measurementSuccess,
      timeSync: timeSync,
    );
  }

  @override
  String toString() {
    return 'VerificationSpo2Data('
        'utc=$utc, spo2=$spo2, success=$measurementSuccess, '
        'timeSync=$timeSync)';
  }
}
