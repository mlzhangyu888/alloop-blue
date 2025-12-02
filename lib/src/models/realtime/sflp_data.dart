import '../../utils/byte_utils.dart';

/// 四元数单个采样点数据（SFLP - Sensor Fusion Low Power）
///
/// 每个采样点包含 4 个四元数分量（X、Y、Z、W）
/// 用于表示设备的姿态方向
class SflpSample {
  /// X 分量（有符号 Int32）
  final int sflpX;

  /// Y 分量（有符号 Int32）
  final int sflpY;

  /// Z 分量（有符号 Int32）
  final int sflpZ;

  /// W 分量（有符号 Int32）
  final int sflpW;

  SflpSample({
    required this.sflpX,
    required this.sflpY,
    required this.sflpZ,
    required this.sflpW,
  });

  @override
  String toString() {
    return 'SflpSample(X=$sflpX, Y=$sflpY, Z=$sflpZ, W=$sflpW)';
  }
}

/// 实时四元数数据模型（协议 0x18，分帧数据）
///
/// 四元数（SFLP）数据因数据量大，采用分帧传输机制。
/// 所有帧接收完成后，需要重组为完整数据再解析。
///
/// **注意**: 四元数数据仅在工厂模式下有效。
class SflpData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// 四元数采样点列表
  final List<SflpSample> samples;

  /// 时间戳序号（3字节）
  final int captureTime;

  SflpData({
    required this.packCount,
    required this.samples,
    required this.captureTime,
  });

  /// 从重组后的完整字节数据解析四元数数据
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
  /// | 5+           | 16*N   | SFLP Samples | N 个采样点（每个 16 字节） |
  /// | ...(tail-3)  | 3      | Capture_Time | 时间戳序号（大端） |
  /// ```
  ///
  /// 每个四元数采样点（16 字节）：
  /// ```
  /// | 位置  | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0-3  | 4      | SFLP_X | X分量（有符号 Int32，大端） |
  /// | 4-7  | 4      | SFLP_Y | Y分量（有符号 Int32，大端） |
  /// | 8-11 | 4      | SFLP_Z | Z分量（有符号 Int32，大端） |
  /// | 12-15| 4      | SFLP_W | W分量（有符号 Int32，大端） |
  /// ```
  factory SflpData.fromBytes(List<int> bytes) {
    // 固定长度检查
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3; // Capture_Time(3)
    const sampleBytes = 16; // 4 components * 4 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid SFLP data length: ${bytes.length} (expected >= ${fixedHeaderBytes + fixedTailBytes})',
      );
    }

    // 解析帧头
    final packCount = ByteUtils.getUint16(bytes, 0);

    // 计算数据区域长度
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid SFLP data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <SflpSample>[];

    // 解析重复的四元数样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;

      samples.add(SflpSample(
        sflpX: ByteUtils.toInt32(bytes, index: offset + 0, unsigned: false), // 有符号 Int32
        sflpY: ByteUtils.toInt32(bytes, index: offset + 4, unsigned: false),
        sflpZ: ByteUtils.toInt32(bytes, index: offset + 8, unsigned: false),
        sflpW: ByteUtils.toInt32(bytes, index: offset + 12, unsigned: false),
      ));
    }

    // 解析时间戳
    final tailOffset = bytes.length - fixedTailBytes;
    final captureTime = ByteUtils.getUint24(bytes, tailOffset);

    return SflpData(
      packCount: packCount,
      samples: samples,
      captureTime: captureTime,
    );
  }

  @override
  String toString() {
    return 'SflpData('
        'packCount=$packCount, samples=${samples.length}, '
        'captureTime=$captureTime)';
  }
}
