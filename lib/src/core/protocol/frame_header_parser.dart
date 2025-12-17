import '../../../alloop_blue.dart';

/// 智能帧头解析器
///
/// 用于诊断和解析不同格式的实时数据帧头
class FrameHeaderParser {
  /// 解析帧头 - 尝试多种可能的格式
  static FrameHeaderResult parseFrameHeader(List<int> frameData, int expectedDataType) {
    final results = <FrameHeaderResult>[];

    // 格式1: 标准协议格式 [ID, PackCount(2), FrameTotal, FrameSeq, Len]
    if (frameData.length >= 6) {
      final packCount1 = ByteUtils.getUint16(frameData, 1);
      final frameTotal1 = frameData[3];
      final frameSeq1 = frameData[4];
      final len1 = frameData[5];

      results.add(FrameHeaderResult(
        format: 'Standard',
        dataType: frameData[0],
        packCount: packCount1,
        frameTotal: frameTotal1,
        frameSeq: frameSeq1,
        length: len1,
        confidence: _calculateConfidence(frameData[0], expectedDataType, 1.0),
      ));
    }

    // 格式2: 日志观察到的格式 [PackCount(2), FrameTotal, FrameSeq, Len, ...]
    if (frameData.length >= 5) {
      final packCount2 = ByteUtils.getUint16(frameData, 0);
      final frameTotal2 = frameData[2];
      final frameSeq2 = frameData[3];
      final len2 = frameData[4];

      results.add(FrameHeaderResult(
        format: 'Observed',
        dataType: expectedDataType, // 使用期望的数据类型
        packCount: packCount2,
        frameTotal: frameTotal2,
        frameSeq: frameSeq2,
        length: len2,
        confidence: _calculateConfidence(expectedDataType, expectedDataType, 0.9),
      ));
    }

    // 格式3: 小端字节序
    if (frameData.length >= 6) {
      final packCount3 = frameData[1] | (frameData[2] << 8);
      final frameTotal3 = frameData[3];
      final frameSeq3 = frameData[4];
      final len3 = frameData[5];

      results.add(FrameHeaderResult(
        format: 'LittleEndian',
        dataType: frameData[0],
        packCount: packCount3,
        frameTotal: frameTotal3,
        frameSeq: frameSeq3,
        length: len3,
        confidence: _calculateConfidence(frameData[0], expectedDataType, 0.8),
      ));
    }

    // 格式4: 忽略第一个字节，从第二个字节开始解析
    if (frameData.length >= 6) {
      final packCount4 = ByteUtils.getUint16(frameData, 1);
      final frameTotal4 = frameData[3];
      final frameSeq4 = frameData[4];
      final len4 = frameData[5];

      results.add(FrameHeaderResult(
        format: 'SkipFirstByte',
        dataType: expectedDataType,
        packCount: packCount4,
        frameTotal: frameTotal4,
        frameSeq: frameSeq4,
        length: len4,
        confidence: _calculateConfidence(expectedDataType, expectedDataType, 0.7),
      ));
    }

    // 按置信度排序，返回最佳结果
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results.isNotEmpty ? results.first : FrameHeaderResult.error('No valid format found');
  }

  /// 计算解析置信度
  static double _calculateConfidence(int parsedDataType, int expectedDataType, double baseConfidence) {
    if (parsedDataType == expectedDataType) {
      return baseConfidence;
    } else if (parsedDataType == 0x05 && expectedDataType != 0x05) {
      // 0x05 可能是某种前缀，降低置信度
      return baseConfidence * 0.5;
    } else {
      return baseConfidence * 0.3;
    }
  }

  /// 验证数据长度与协议的匹配性
  static bool validateDataLength(int dataType, int payloadLength, int totalLength) {
    switch (dataType) {
      case 0x12: // PPG
        // PPG: 至少需要 4个LED * 3字节 + 4个IDAC + 3字节时间戳 + 1字节RF = 24字节
        return payloadLength >= 24;
      case 0x13: // ACC
        // ACC: 至少需要 3轴 * 2字节 + 3字节时间戳 = 9字节
        return payloadLength >= 9;
      case 0x14: // Gyro
        // Gyro: 至少需要 3轴 * 2字节 + 3字节时间戳 = 9字节
        return payloadLength >= 9;
      case 0x18: // SFLP
        // SFLP: 至少需要 4轴 * 4字节 + 3字节时间戳 = 19字节
        return payloadLength >= 19;
      default:
        return true; // 未知类型，不做验证
    }
  }

  /// 分析 PackCount 的字节序合理性
  static PackCountAnalysis analyzePackCount(List<int> frameData) {
    if (frameData.length < 2) {
      return PackCountAnalysis.error('Frame too short');
    }

    final bigEndian = (frameData[0] << 8) | frameData[1];
    final littleEndian = frameData[0] | (frameData[1] << 8);

    // 检查是否为合理的 PackCount 值（1-65535）
    final bigEndianValid = bigEndian > 0 && bigEndian <= 65535;
    final littleEndianValid = littleEndian > 0 && littleEndian <= 65535;

    // 检查是否为连续递增的值（需要历史数据）
    final bigEndianReasonable = _isReasonablePackCount(bigEndian);
    final littleEndianReasonable = _isReasonablePackCount(littleEndian);

    PackCountOrder preferredOrder;
    double confidence;

    if (bigEndianValid && bigEndianReasonable && (!littleEndianValid || !littleEndianReasonable)) {
      preferredOrder = PackCountOrder.bigEndian;
      confidence = 0.9;
    } else if (littleEndianValid && littleEndianReasonable && (!bigEndianValid || !bigEndianReasonable)) {
      preferredOrder = PackCountOrder.littleEndian;
      confidence = 0.9;
    } else if (bigEndianValid && littleEndianValid) {
      // 两者都有效，选择更合理的那个
      if (bigEndianReasonable && !littleEndianReasonable) {
        preferredOrder = PackCountOrder.bigEndian;
        confidence = 0.8;
      } else if (!bigEndianReasonable && littleEndianReasonable) {
        preferredOrder = PackCountOrder.littleEndian;
        confidence = 0.8;
      } else {
        // 都合理，选择大端序（更常见）
        preferredOrder = PackCountOrder.bigEndian;
        confidence = 0.7;
      }
    } else {
      preferredOrder = PackCountOrder.unknown;
      confidence = 0.3;
    }

    return PackCountAnalysis(
      bigEndianValue: bigEndian,
      littleEndianValue: littleEndian,
      preferredOrder: preferredOrder,
      confidence: confidence,
    );
  }

  /// 检查 PackCount 是否合理（基于常见模式）
  static bool _isReasonablePackCount(int packCount) {
    // 检查是否在合理范围内
    if (packCount <= 0 || packCount > 65535) return false;

    // 检查是否为明显的错误值（如全1、全0等）
    if (packCount == 0xFFFF || packCount == 0x0000) return false;

    // 检查是否为常见的错误模式
    if ((packCount & 0xFF00) == 0xFF00 || (packCount & 0x00FF) == 0x00FF) return false;

    return true;
  }
}

/// 帧头解析结果
class FrameHeaderResult {
  final String format;
  final int dataType;
  final int packCount;
  final int frameTotal;
  final int frameSeq;
  final int length;
  final double confidence;
  final String? error;

  FrameHeaderResult({
    required this.format,
    required this.dataType,
    required this.packCount,
    required this.frameTotal,
    required this.frameSeq,
    required this.length,
    required this.confidence,
    this.error,
  });

  factory FrameHeaderResult.error(String error) {
    return FrameHeaderResult(
      format: 'Error',
      dataType: 0,
      packCount: 0,
      frameTotal: 0,
      frameSeq: 0,
      length: 0,
      confidence: 0.0,
      error: error,
    );
  }

  bool get isValid => error == null;
  bool get isHighConfidence => confidence >= 0.8;
}

/// PackCount 分析结果
class PackCountAnalysis {
  final int bigEndianValue;
  final int littleEndianValue;
  final PackCountOrder preferredOrder;
  final double confidence;
  final String? error;

  PackCountAnalysis({
    required this.bigEndianValue,
    required this.littleEndianValue,
    required this.preferredOrder,
    required this.confidence,
    this.error,
  });

  factory PackCountAnalysis.error(String error) {
    return PackCountAnalysis(
      bigEndianValue: 0,
      littleEndianValue: 0,
      preferredOrder: PackCountOrder.unknown,
      confidence: 0.0,
      error: error,
    );
  }

  /// 获取推荐的 PackCount 值
  int get recommendedPackCount {
    switch (preferredOrder) {
      case PackCountOrder.bigEndian:
        return bigEndianValue;
      case PackCountOrder.littleEndian:
        return littleEndianValue;
      case PackCountOrder.unknown:
        return bigEndianValue; // 默认使用大端序
    }
  }

  bool get isValid => error == null;
}

/// PackCount 字节序枚举
enum PackCountOrder {
  bigEndian,
  littleEndian,
  unknown,
}