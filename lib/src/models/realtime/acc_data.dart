import '../../utils/byte_utils.dart';

/// 加速度单个采样点数据
///
/// 每个采样点包含 3 轴加速度数据（X、Y、Z）
class AccSample {
  /// X 轴加速度（有符号）
  final int accelX;

  /// Y 轴加速度（有符号）
  final int accelY;

  /// Z 轴加速度（有符号）
  final int accelZ;

  AccSample({
    required this.accelX,
    required this.accelY,
    required this.accelZ,
  });

  @override
  String toString() {
    return 'AccSample(X=$accelX, Y=$accelY, Z=$accelZ)';
  }
}

/// 实时加速度数据模型（协议 0x13，分帧数据）
///
/// 加速度数据因数据量大，采用分帧传输机制。
/// 所有帧接收完成后，需要重组为完整数据再解析。
class AccData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// 加速度采样点列表
  final List<AccSample> samples;

  /// 时间戳序号（3字节）
  final int captureTime;

  AccData({
    required this.packCount,
    required this.samples,
    required this.captureTime,
  });

  /// 从重组后的完整字节数据解析加速度数据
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
  /// | 5+           | 6*N    | ACC Samples | N 个采样点（每个 6 字节） |
  /// | ...(tail-3)  | 3      | Capture_Time | 时间戳序号（大端） |
  /// ```
  ///
  /// 每个加速度采样点（6 字节）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0-1  | 2      | Accel_X | X轴加速度（有符号，大端） |
  /// | 2-3  | 2      | Accel_Y | Y轴加速度（有符号，大端） |
  /// | 4-5  | 2      | Accel_Z | Z轴加速度（有符号，大端） |
  /// ```
  factory AccData.fromBytes(List<int> bytes) {
    // 固定长度检查
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3; // Capture_Time(3)
    const sampleBytes = 6; // 3 axes * 2 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid ACC data length: ${bytes.length} (expected >= ${fixedHeaderBytes + fixedTailBytes})',
      );
    }

    // 解析帧头
    final packCount = ByteUtils.getUint16(bytes, 0);

    // 计算数据区域长度
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid ACC data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <AccSample>[];

    // 解析重复的加速度样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;

      samples.add(AccSample(
        accelX: ByteUtils.toInt16(bytes, index: offset + 0, unsigned: false), // 有符号
        accelY: ByteUtils.toInt16(bytes, index: offset + 2, unsigned: false),
        accelZ: ByteUtils.toInt16(bytes, index: offset + 4, unsigned: false),
      ));
    }

    // 解析时间戳
    final tailOffset = bytes.length - fixedTailBytes;
    final captureTime = ByteUtils.getUint24(bytes, tailOffset);

    return AccData(
      packCount: packCount,
      samples: samples,
      captureTime: captureTime,
    );
  }

  @override
  String toString() {
    return 'AccData('
        'packCount=$packCount, samples=${samples.length}, '
        'captureTime=$captureTime)';
  }
}
