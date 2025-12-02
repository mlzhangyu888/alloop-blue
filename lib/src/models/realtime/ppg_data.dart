import '../../utils/byte_utils.dart';

/// PPG 单个采样点数据
///
/// 每个采样点包含 4 路 LED 信号（绿光、绿光环境光、红光环境光、红外光）
class PpgSample {
  /// 绿光 PPG 信号 (LED_G)
  final int ledG;

  /// 绿光环境光 PPG 信号 (LED_G_Amb)
  final int ledGAmb;

  /// 红光环境光 PPG 信号 (LED_Red_Amb)
  final int ledRedAmb;

  /// 红外光 PPG 信号 (LED_IR)
  final int ledIr;

  PpgSample({
    required this.ledG,
    required this.ledGAmb,
    required this.ledRedAmb,
    required this.ledIr,
  });

  @override
  String toString() {
    return 'PpgSample(G=$ledG, GAmb=$ledGAmb, RedAmb=$ledRedAmb, IR=$ledIr)';
  }
}

/// 实时 PPG 数据模型（协议 0x12，分帧数据）
///
/// PPG 数据因数据量大，采用分帧传输机制。
/// 所有帧接收完成后，需要重组为完整数据再解析。
class PpgData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// PPG 采样点列表
  final List<PpgSample> samples;

  /// 绿光 IDAC 偏置
  final int ledGIdac;

  /// 绿光环境光 IDAC 偏置
  final int ledGAmbIdac;

  /// 红光环境光 IDAC 偏置
  final int ledRedAmbIdac;

  /// 红外光 IDAC 偏置
  final int ledIrIdac;

  /// 时间戳序号（3字节）
  final int captureTime;

  /// RF 参数（TIA 跨阻放大器反馈电阻配置）
  ///
  /// **字段结构**：
  /// - 高 4 位: led_G（绿光）、led_G_Amb（绿光环境光）的 RF 增益
  /// - 低 4 位: led_Red_Amb（红光环境光）、led_IR（红外光）的 RF 增益
  ///
  /// **数值含义**（TIA 反馈电阻 Rf）：
  /// - `5` = 10 KΩ（低增益，适合强信号，增益系数 one_IdacCode/100）
  /// - `2` = 100 KΩ（中增益，增益系数 one_IdacCode/10）
  /// - `6` = 1 MΩ（高增益，适合弱信号）
  ///
  /// **解析示例**：
  /// ```dart
  /// final rfHigh = (rf >> 4) & 0x0F;  // 高4位：绿光通道的 RF
  /// final rfLow = rf & 0x0F;          // 低4位：红光/红外通道的 RF
  ///
  /// switch (rfGreen) {
  ///   case 5:
  ///     print('绿光通道: 10KΩ 低增益（强信号）');
  ///     break;
  ///   case 2:
  ///     print('绿光通道: 100KΩ 中增益');
  ///     break;
  ///   case 6:
  ///     print('绿光通道: 1MΩ 高增益（弱信号）');
  ///     break;
  /// }
  ///
  ///  - 高增益（6）频繁出现 → 可能信号质量差（佩戴松动、皮肤干燥、环境光干扰）
  ///  - 低增益（5）稳定 → 信号质量好（佩戴正确、皮肤接触良好）
  ///  - 增益频繁切换 → 不稳定状态（需要提示用户调整佩戴）
  /// ```
  ///
  /// **物理意义**：
  /// Rf 越大 → 放大倍数越高 → 适合弱光信号（如皮肤较黑、血液灌注差）
  /// Rf 越小 → 放大倍数越低 → 适合强光信号（避免信号饱和）
  final int rf;

  PpgData({
    required this.packCount,
    required this.samples,
    required this.ledGIdac,
    required this.ledGAmbIdac,
    required this.ledRedAmbIdac,
    required this.ledIrIdac,
    required this.captureTime,
    required this.rf,
  });

  /// 从重组后的完整字节数据解析 PPG 数据
  ///
  /// **注意**: 此方法接收的是**重组后**的完整数据，包含所有帧的内容。
  /// 分帧重组由 FrameAssembler 负责。
  ///
  /// 协议格式（重组后）：
  /// ```
  /// | 位置          | 字节数 | 字段 | 说明 |
  /// |--------------|--------|------|------|
  /// | 0-1          | 2      | PackCount | 数据包序号（大端） |
  /// | 2            | 1      | FrameTotal | 总帧数（重组后忽略） |
  /// | 3            | 1      | FrameSeq | 帧序号（重组后忽略） |
  /// | 4            | 1      | Len | 包长度（重组后忽略） |
  /// | 5+           | 12*N   | PPG Samples | N 个采样点（每个 12 字节） |
  /// | ...(tail-8)  | 1      | led_G_IDAC | 绿光 IDAC |
  /// | ...(tail-7)  | 1      | led_G_Amb_IDAC | 绿光环境光 IDAC |
  /// | ...(tail-6)  | 1      | ledRed_AmbIDAC | 红光环境光 IDAC |
  /// | ...(tail-5)  | 1      | led_IR_IDAC | 红外光 IDAC |
  /// | ...(tail-4)  | 3      | Capture_Time | 时间戳序号（大端） |
  /// | ...(tail-1)  | 1      | rF | RF 参数 |
  /// ```
  ///
  /// 每个 PPG 采样点（12 字节）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0-2  | 3      | led_G | 绿光（大端） |
  /// | 3-5  | 3      | led_G_Amb | 绿光环境光（大端） |
  /// | 6-8  | 3      | led_Red_Amb | 红光环境光（大端） |
  /// | 9-11 | 3      | led_IR | 红外光（大端） |
  /// ```
  factory PpgData.fromBytes(List<int> bytes) {
    // 固定长度检查
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 8; // IDAC(4) + Capture_Time(3) + rF(1)
    const sampleBytes = 12; // 4 LEDs * 3 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid PPG data length: ${bytes.length} (expected >= ${fixedHeaderBytes + fixedTailBytes})',
      );
    }

    // 解析帧头
    final packCount = ByteUtils.getUint16(bytes, 0);

    // 计算数据区域长度
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid PPG data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <PpgSample>[];

    // 解析重复的 PPG 样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;

      samples.add(PpgSample(
        ledG: ByteUtils.getUint24(bytes, offset + 0),
        ledGAmb: ByteUtils.getUint24(bytes, offset + 3),
        ledRedAmb: ByteUtils.getUint24(bytes, offset + 6),
        ledIr: ByteUtils.getUint24(bytes, offset + 9),
      ));
    }

    // 解析固定尾部元数据
    final tailOffset = bytes.length - fixedTailBytes;

    return PpgData(
      packCount: packCount,
      samples: samples,
      ledGIdac: bytes[tailOffset + 0],
      ledGAmbIdac: bytes[tailOffset + 1],
      ledRedAmbIdac: bytes[tailOffset + 2],
      ledIrIdac: bytes[tailOffset + 3],
      captureTime: ByteUtils.getUint24(bytes, tailOffset + 4),
      rf: bytes[tailOffset + 7],
    );
  }

  @override
  String toString() {
    return 'PpgData('
        'packCount=$packCount, samples=${samples.length}, '
        'idac=[$ledGIdac,$ledGAmbIdac,$ledRedAmbIdac,$ledIrIdac], '
        'captureTime=$captureTime, rf=0x${rf.toRadixString(16).padLeft(2, '0')})';
  }
}
