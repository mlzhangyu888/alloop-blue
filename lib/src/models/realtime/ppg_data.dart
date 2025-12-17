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

  /// 从纯数据内容解析 PPG 数据
  ///
  /// 基于协议7.12和实际数据分析，采用动态尾部计算方法：
  /// - 内层帧头：5字节 (PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1))
  /// - PPG采样数据：变长，每个采样点12字节
  /// - 元数据尾部：包含4个IDAC + Capture_Time + rF，但长度可能变化
  factory PpgData.fromBytesWithPackCount(List<int> bytes, int packCount) {
    const frameHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const sampleBytes = 12; // 4 LEDs * 3 bytes
    const minTailBytes = 8; // 最小尾部：4个IDAC + 3字节Capture_Time + 1字节rF

    if (bytes.length < frameHeaderBytes + minTailBytes) {
      throw ArgumentError(
        'Invalid PPG data length: ${bytes.length} (expected >= ${frameHeaderBytes + minTailBytes})',
      );
    }

    // 动态计算：找到能被12整除的最大采样数据长度
    final maxSampleDataBytes = bytes.length - frameHeaderBytes - minTailBytes;
    int actualSampleDataBytes = 0;
    int actualSampleCount = 0;

    // 从最大可能长度向下搜索，找到能被12整除的长度
    for (int len = maxSampleDataBytes; len >= 0; len--) {
      if (len % sampleBytes == 0) {
        actualSampleDataBytes = len;
        actualSampleCount = len ~/ sampleBytes;
        break;
      }
    }

    if (actualSampleDataBytes == 0) {
      throw ArgumentError(
        'Invalid PPG data structure: total=${bytes.length}, '
        'header=$frameHeaderBytes, maxSampleData=$maxSampleDataBytes, '
        'no valid sample count found',
      );
    }

    final actualTailBytes = bytes.length - frameHeaderBytes - actualSampleDataBytes;

    
    final samples = <PpgSample>[];

    // 解析 PPG 样本
    for (int i = 0; i < actualSampleCount; i++) {
      final offset = frameHeaderBytes + i * sampleBytes;

      samples.add(
        PpgSample(
          ledG: ByteUtils.getUint24(bytes, offset + 0),
          ledGAmb: ByteUtils.getUint24(bytes, offset + 3),
          ledRedAmb: ByteUtils.getUint24(bytes, offset + 6),
          ledIr: ByteUtils.getUint24(bytes, offset + 9),
        ),
      );
    }

    // 解析尾部元数据 - 从实际尾部偏移开始
    final tailOffset = bytes.length - actualTailBytes;

    // 解析尾部元数据 - 适应动态尾部大小
    int ledGIdac = 0, ledGAmbIdac = 0, ledRedAmbIdac = 0, ledIrIdac = 0;
    int captureTime = 0, rf = 0;

    if (actualTailBytes >= 4) {
      ledGIdac = bytes[tailOffset + 0];
      ledGAmbIdac = bytes[tailOffset + 1];
      ledRedAmbIdac = bytes[tailOffset + 2];
      ledIrIdac = bytes[tailOffset + 3];
    }

    if (actualTailBytes >= 7) {
      captureTime = ByteUtils.getUint24(bytes, tailOffset + 4);
    }

    if (actualTailBytes >= 8) {
      rf = bytes[tailOffset + 7];
    }

    return PpgData(
      packCount: packCount, // 使用外层传入的 packCount（来自分帧头）
      samples: samples,
      ledGIdac: ledGIdac,
      ledGAmbIdac: ledGAmbIdac,
      ledRedAmbIdac: ledRedAmbIdac,
      ledIrIdac: ledIrIdac,
      captureTime: captureTime,
      rf: rf,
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
