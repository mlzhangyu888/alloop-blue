import 'package:alloop_blue/alloop_blue.dart';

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

  AccSample({required this.accelX, required this.accelY, required this.accelZ});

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

  /// 从纯数据内容解析加速度数据
  ///
  /// **关键发现**: 载荷包含内层帧头 + 采样数据 + 时间戳
  /// 基于数据分析：152字节 = 5字节帧头 + 24×6字节样本 + 3字节时间戳
  ///
  /// 协议格式（基于诊断分析确认）：
  /// ```
  /// | 位置          | 字节数 | 字段 | 说明 |
  /// |--------------|--------|------|------|
  /// | 0            | 2      | PackCount | 数据包序列号 |
  /// | 2            | 1      | FrameTotal | 总帧数 |
  /// | 3            | 1      | FrameSeq  | 帧序号 |
  /// | 4            | 1      | Len        | 包长度 |
  /// | 5            | 6*N    | ACC Samples | N 个采样点（每个 6 字节） |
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
  factory AccData.fromBytesWithPackCount(List<int> bytes, int packCount) {
    // 固定长度检查 - 基于确认的协议结构
    const frameHeaderBytes =
        5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3; // Capture_Time(3)
    const sampleBytes = 6; // 3 axes * 2 bytes

    if (bytes.length < frameHeaderBytes + fixedTailBytes) {
      throw ArgumentError(
        'Invalid ACC data length: ${bytes.length} (expected >= ${frameHeaderBytes + fixedTailBytes})',
      );
    }

    // 计算采样数据区域长度
    final dataBytes = bytes.length - frameHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid ACC data length: total=${bytes.length}, '
        'data=$dataBytes, not divisible by $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <AccSample>[];

    // 解析加速度样本（从内层帧头后开始）
    for (int i = 0; i < sampleCount; i++) {
      final offset = frameHeaderBytes + i * sampleBytes;

      samples.add(
        AccSample(
          accelX: ByteUtils.toInt16(bytes, index: offset + 0, unsigned: false),
          // 有符号
          accelY: ByteUtils.toInt16(bytes, index: offset + 2, unsigned: false),
          accelZ: ByteUtils.toInt16(bytes, index: offset + 4, unsigned: false),
        ),
      );
    }

    // 解析时间戳
    final tailOffset = bytes.length - fixedTailBytes;
    final captureTime = ByteUtils.getUint24(bytes, tailOffset);

    // 解析内层帧头信息（用于调试）
    final len = bytes[4];

    // 验证一致性
    // ACC数据的Len字段含义：表示整个framePayload的长度（包括5字节帧头）
    // 因此 len 应该等于 bytes.length - 1（减去Len字段本身占用的1字节）
    final expectedLength = bytes.length - 1;
    if (len != expectedLength) {
      BleLogger.i(
        "AccData",
        'Warning: Length mismatch: field=$len, expected=$expectedLength (total=${bytes.length})',
      );
    }

    return AccData(
      packCount: packCount, // 使用外层传入的 packCount（来自分帧头）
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
