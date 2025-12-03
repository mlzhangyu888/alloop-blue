import '../../utils/byte_utils.dart';

/// 实时测量结果数据模型（协议 0x15）
///
/// 支持以下测量类型：
/// - 0x00: 实时心率测量
/// - 0x01: 实时血氧测量
/// - 0x10: 工厂验证心率测量
/// - 0x11: 工厂验证血氧测量
class MeasurementResult {
  /// 测量类型
  /// - 0x00: 心率 (HR)
  /// - 0x01: 血氧 (SpO2)
  /// - 0x10: 心率验证 (HR Verification)
  /// - 0x11: 血氧验证 (SpO2 Verification)
  final int type;

  // ==================== 心率字段 (type=0x00 or 0x10) ====================

  /// 心率值 (bpm)
  final int? hr;

  /// 每2.5分钟活动类型
  final int? item2p5;

  /// 测量是否成功
  final bool? measurementSuccess;

  /// 信号来源：true=绿光, false=红光红外
  final bool? isGreenLight;

  /// 时间是否已同步：true=已同步, false=未同步
  final bool? timeSync;

  /// 心率置信度 (0-15)
  final int? confidence;

  /// HRV 极低频分量 (VLF)
  final double? hrvVlf;

  /// HRV 低频分量 (LF)
  final double? hrvLf;

  /// HRV 高频分量 (HF)
  final double? hrvHf;

  /// HRV RR间期1
  final double? hrvRr1;

  /// HRV RR间期2
  final double? hrvRr2;

  /// 8Hz心率置信度
  final int? hz8HrConf;

  /// 8Hz心率值
  final int? hz8Hr;

  /// 8Hz加速度计辅助心率
  final int? hz8AccHr;

  // ==================== 血氧字段 (type=0x01 or 0x11) ====================

  /// 红外交流分量 (AC_IR)
  final int? acIr;

  /// 红外灌注指数 (PI_IR = AC/DC)
  final int? piIr;

  /// 红光交流分量 (AC_RL)
  final int? acRl;

  /// 红光灌注指数 (PI_RL = AC/DC)
  final int? piRl;

  /// 血氧饱和度 (%)
  final int? spo2;

  /// 血氧测量是否成功
  final bool? spo2MeasurementSuccess;

  MeasurementResult({
    required this.type,
    // HR fields
    this.hr,
    this.item2p5,
    this.measurementSuccess,
    this.isGreenLight,
    this.timeSync,
    this.confidence,
    this.hrvVlf,
    this.hrvLf,
    this.hrvHf,
    this.hrvRr1,
    this.hrvRr2,
    this.hz8HrConf,
    this.hz8Hr,
    this.hz8AccHr,
    // SpO2 fields
    this.acIr,
    this.piIr,
    this.acRl,
    this.piRl,
    this.spo2,
    this.spo2MeasurementSuccess,
  });

  /// 从协议字节解析测量结果
  ///
  /// 协议格式（心率 - 完整格式）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 1      | type | 0x00=HR, 0x10=HR验证 |
  /// | 1    | 1      | hr   | 心率值 |
  /// | 2    | 1      | item2p5 | 每2.5分钟活动类型 |
  /// | 3    | 1      | info | bit0:测量结果, bit1:信号来源, bit3:时间同步, bit4-7:置信度 |
  /// | 4    | 4      | hrv_vlf | HRV极低频 (float, 小端) |
  /// | 8    | 4      | hrv_lf  | HRV低频 (float, 小端) |
  /// | 12   | 4      | hrv_hf  | HRV高频 (float, 小端) |
  /// | 16   | 4      | hrv_rr1 | HRV RR间期1 (float, 小端) |
  /// | 20   | 4      | hrv_rr2 | HRV RR间期2 (float, 小端) |
  /// | 24   | 1      | hz8_hr_conf | 8Hz心率置信度 |
  /// | 25   | 1      | hz8_hr | 8Hz心率值 |
  /// | 26   | 1      | hz8_acc_hr | 8Hz加速度辅助心率 |
  /// ```
  ///
  /// 协议格式（心率 - 简化格式，某些设备固件使用）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 1      | type | 0x00=HR, 0x10=HR验证 |
  /// | 1    | 1      | hr   | 心率值 |
  /// | 2    | 1      | item2p5 | 每2.5分钟活动类型 |
  /// | 3    | 1      | info | bit0:测量结果, bit1:信号来源, bit3:时间同步, bit4-7:置信度 |
  /// ```
  ///
  /// 协议格式（血氧）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0    | 1      | type | 0x01=SpO2, 0x11=SpO2验证 |
  /// | 1    | 4      | ac_ir | 红外交流分量 (Int32, 大端) |
  /// | 5    | 2      | pi_IR | 红外灌注指数 (Uint16, 大端) |
  /// | 7    | 4      | ac_rl | 红光交流分量 (Int32, 大端) |
  /// | 11   | 2      | pi_rl | 红光灌注指数 (Uint16, 大端) |
  /// | 13   | 1      | spo2  | 血氧值 |
  /// | 14   | 1      | info  | bit0:测量结果 |
  /// ```
  factory MeasurementResult.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Empty bytes for MeasurementResult');
    }

    final type = bytes[0];

    // 心率测量 (0x00 或 0x10)
    if (type == 0x00 || type == 0x10) {
      // 支持简化格式（最小4字节）和完整格式（27字节）
      if (bytes.length < 4) {
        throw ArgumentError(
          'Invalid HR measurement length: ${bytes.length} (expected >= 4)',
        );
      }

      final hr = bytes[1];
      final item2p5 = bytes[2];
      final info = bytes[3];

      // 解析 info 字段
      final measurementSuccess = (info & 0x01) == 0; // bit0=0 表示成功
      final isGreenLight = (info & 0x02) == 0; // bit1=0 表示绿光
      final timeSync = (info & 0x08) == 0; // bit3=0 表示时间已同步
      final confidence = (info >> 4) & 0x0F; // bit4-7 为置信度

      // 可选字段：HRV 和 8Hz 数据（只有完整格式才有）
      double? hrvVlf;
      double? hrvLf;
      double? hrvHf;
      double? hrvRr1;
      double? hrvRr2;
      int? hz8HrConf;
      int? hz8Hr;
      int? hz8AccHr;

      if (bytes.length >= 27) {
        // 完整格式：解析 HRV 数据（float，小端）
        hrvVlf = ByteUtils.bytesToFloat32LE(bytes, 4);
        hrvLf = ByteUtils.bytesToFloat32LE(bytes, 8);
        hrvHf = ByteUtils.bytesToFloat32LE(bytes, 12);
        hrvRr1 = ByteUtils.bytesToFloat32LE(bytes, 16);
        hrvRr2 = ByteUtils.bytesToFloat32LE(bytes, 20);

        // 解析 8Hz 心率数据
        hz8HrConf = bytes[24];
        hz8Hr = bytes[25];
        hz8AccHr = bytes[26];
      }

      return MeasurementResult(
        type: type,
        hr: hr,
        item2p5: item2p5,
        measurementSuccess: measurementSuccess,
        isGreenLight: isGreenLight,
        timeSync: timeSync,
        confidence: confidence,
        hrvVlf: hrvVlf,
        hrvLf: hrvLf,
        hrvHf: hrvHf,
        hrvRr1: hrvRr1,
        hrvRr2: hrvRr2,
        hz8HrConf: hz8HrConf,
        hz8Hr: hz8Hr,
        hz8AccHr: hz8AccHr,
      );
    }

    // 血氧测量 (0x01 或 0x11)
    else if (type == 0x01 || type == 0x11) {
      if (bytes.length < 15) {
        throw ArgumentError(
          'Invalid SpO2 measurement length: ${bytes.length} (expected >= 15)',
        );
      }

      final acIr = ByteUtils.toInt32(bytes, index: 1, unsigned: false); // 大端，有符号
      final piIr = ByteUtils.getUint16(bytes, 5); // 大端，无符号
      final acRl = ByteUtils.toInt32(bytes, index: 7, unsigned: false); // 大端，有符号
      final piRl = ByteUtils.getUint16(bytes, 11); // 大端，无符号
      final spo2 = bytes[13];
      final info = bytes[14];

      final spo2MeasurementSuccess = (info & 0x01) == 0; // bit0=0 表示成功

      return MeasurementResult(
        type: type,
        acIr: acIr,
        piIr: piIr,
        acRl: acRl,
        piRl: piRl,
        spo2: spo2,
        spo2MeasurementSuccess: spo2MeasurementSuccess,
      );
    }

    // 未知类型
    else {
      throw ArgumentError(
        'Unknown measurement type: 0x${type.toRadixString(16).toUpperCase().padLeft(2, '0')}',
      );
    }
  }

  /// 是否为心率测量
  bool get isHeartRate => type == 0x00 || type == 0x10;

  /// 是否为血氧测量
  bool get isBloodOxygen => type == 0x01 || type == 0x11;

  /// 是否为工厂验证模式
  bool get isVerificationMode => type == 0x10 || type == 0x11;

  @override
  String toString() {
    if (isHeartRate) {
      return 'MeasurementResult(type=HR${isVerificationMode ? '_Verification' : ''}, '
          'hr=$hr, success=$measurementSuccess, source=${isGreenLight == true ? 'Green' : 'Red/IR'}, '
          'conf=$confidence, timeSync=$timeSync)';
    } else {
      return 'MeasurementResult(type=SpO2${isVerificationMode ? '_Verification' : ''}, '
          'spo2=$spo2, success=$spo2MeasurementSuccess, '
          'acIr=$acIr, piIr=$piIr, acRl=$acRl, piRl=$piRl)';
    }
  }
}
