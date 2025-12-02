import '../../utils/byte_utils.dart';

/// 陀螺仪单个采样点数据
///
/// 每个采样点包含 3 轴陀螺仪数据（X、Y、Z）
class GyroSample {
  /// X 轴陀螺仪数据（有符号）
  final int gyroX;

  /// Y 轴陀螺仪数据（有符号）
  final int gyroY;

  /// Z 轴陀螺仪数据（有符号）
  final int gyroZ;

  GyroSample({
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
  });

  @override
  String toString() {
    return 'GyroSample(X=$gyroX, Y=$gyroY, Z=$gyroZ)';
  }
}

/// 实时陀螺仪数据模型（协议 0x14，分帧数据）
///
/// 陀螺仪数据因数据量大，采用分帧传输机制。
/// 所有帧接收完成后，需要重组为完整数据再解析。
///
/// **注意**: 陀螺仪数据仅在工厂模式下有效。
class GyroData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// 陀螺仪采样点列表
  final List<GyroSample> samples;

  /// 时间戳序号（3字节）
  final int captureTime;

  GyroData({
    required this.packCount,
    required this.samples,
    required this.captureTime,
  });

  /// 从重组后的完整字节数据解析陀螺仪数据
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
  /// | 5+           | 6*N    | Gyro Samples | N 个采样点（每个 6 字节） |
  /// | ...(tail-3)  | 3      | Capture_Time | 时间戳序号（大端） |
  /// ```
  ///
  /// 每个陀螺仪采样点（6 字节）：
  /// ```
  /// | 位置 | 字节数 | 字段 | 说明 |
  /// |------|--------|------|------|
  /// | 0-1  | 2      | Gyro_X | X轴陀螺仪数据（有符号，大端） |
  /// | 2-3  | 2      | Gyro_Y | Y轴陀螺仪数据（有符号，大端） |
  /// | 4-5  | 2      | Gyro_Z | Z轴陀螺仪数据（有符号，大端） |
  /// ```
  factory GyroData.fromBytes(List<int> bytes) {
    // 固定长度检查
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3; // Capture_Time(3)
    const sampleBytes = 6; // 3 axes * 2 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid Gyro data length: ${bytes.length} (expected >= ${fixedHeaderBytes + fixedTailBytes})',
      );
    }

    // 解析帧头
    final packCount = ByteUtils.getUint16(bytes, 0);

    // 计算数据区域长度
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid Gyro data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <GyroSample>[];

    // 解析重复的陀螺仪样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;

      samples.add(GyroSample(
        gyroX: ByteUtils.toInt16(bytes, index: offset + 0, unsigned: false), // 有符号
        gyroY: ByteUtils.toInt16(bytes, index: offset + 2, unsigned: false),
        gyroZ: ByteUtils.toInt16(bytes, index: offset + 4, unsigned: false),
      ));
    }

    // 解析时间戳
    final tailOffset = bytes.length - fixedTailBytes;
    final captureTime = ByteUtils.getUint24(bytes, tailOffset);

    return GyroData(
      packCount: packCount,
      samples: samples,
      captureTime: captureTime,
    );
  }

  @override
  String toString() {
    return 'GyroData('
        'packCount=$packCount, samples=${samples.length}, '
        'captureTime=$captureTime)';
  }
}
