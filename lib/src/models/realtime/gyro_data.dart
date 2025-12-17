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

  GyroSample({required this.gyroX, required this.gyroY, required this.gyroZ});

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

  /// 从纯数据内容解析陀螺仪数据
  ///
  /// 基于协议7.14和成功解析的ACC数据，采用固定结构方法：
  /// - 内层帧头：5字节 (PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1))
  /// - 陀螺仪采样数据：固定长度，每个采样点6字节
  /// - 尾部：3字节时间戳
  factory GyroData.fromBytesWithPackCount(List<int> bytes, int packCount) {
    const frameHeaderBytes =
        5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const sampleBytes = 6; // 3 axes * 2 bytes
    const fixedTailBytes = 3; // Capture_Time(3)

    if (bytes.length < frameHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid Gyro data length: ${bytes.length} (expected >= ${frameHeaderBytes + fixedTailBytes})',
      );
    }

    // 计算数据区域长度和采样点数量
    final dataBytes = bytes.length - frameHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid Gyro data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <GyroSample>[];

    
    // 解析陀螺仪样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = frameHeaderBytes + i * sampleBytes;

      samples.add(
        GyroSample(
          gyroX: ByteUtils.toInt16(bytes, index: offset + 0, unsigned: false),
          // X轴有符号数据
          gyroY: ByteUtils.toInt16(bytes, index: offset + 2, unsigned: false),
          // Y轴有符号数据
          gyroZ: ByteUtils.toInt16(
            bytes,
            index: offset + 4,
            unsigned: false,
          ), // Z轴有符号数据
        ),
      );
    }

    // 解析尾部时间戳
    final tailOffset = bytes.length - fixedTailBytes;
    final captureTime = ByteUtils.getUint24(bytes, tailOffset);

    return GyroData(
      packCount: packCount, // 使用外层传入的 packCount（来自分帧头）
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
