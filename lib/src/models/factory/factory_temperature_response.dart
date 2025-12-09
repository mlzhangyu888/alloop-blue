import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 温度测试响应数据 (0x29/0xA9)
///
/// Content: [status, tempA(2B), tempB(2B), tempC(2B), tempD(2B)]
class FactoryTemperatureResponse {
  /// 响应状态码
  final int status;

  /// 温度原始值（单位 0.1°C），无效时为 null
  final double? tempA;
  final double? tempB;
  final double? tempC;
  final double? tempD;

  /// 原始响应数据
  final List<int> rawData;

  const FactoryTemperatureResponse({
    required this.status,
    required this.tempA,
    required this.tempB,
    required this.tempC,
    required this.tempD,
    required this.rawData,
  });

  /// 是否成功（status == 0x00）
  bool get isSuccess => status == 0x00;

  factory FactoryTemperatureResponse.fromBytes(List<int> bytes) {
    if (bytes.length < 9) {
      throw AlloopProtocolException(
        'Temperature test response too short: ${bytes.length} bytes (expected >=9)',
      );
    }

    final rawTempA = ByteUtils.getUint16(bytes, 1, isBigEndian: true);
    final rawTempB = ByteUtils.getUint16(bytes, 3, isBigEndian: true);
    final rawTempC = ByteUtils.getUint16(bytes, 5, isBigEndian: true);
    final rawTempD = ByteUtils.getUint16(bytes, 7, isBigEndian: true);

    return FactoryTemperatureResponse(
      status: bytes[0],
      tempA: ByteUtils.rawToTemperature(rawTempA),
      tempB: ByteUtils.rawToTemperature(rawTempB),
      tempC: ByteUtils.rawToTemperature(rawTempC),
      tempD: ByteUtils.rawToTemperature(rawTempD),
      rawData: List<int>.from(bytes),
    );
  }

  @override
  String toString() {
    return 'TemperatureTestResponse(status: 0x${status.toRadixString(16)}, '
        'A: $tempA, B: $tempB, C: $tempC, D: $tempD)';
  }
}
