import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 电量测试响应数据
///
/// 根据协议 Alloop蓝牙协议03 § 7.35（电量测试应答 0xA6）定义
///
/// Response 数据格式（6 字节）：
/// - [0] Status: 响应状态码（0x00 表示成功）
/// - [1-2] AD Data: ADC 检测值（Big-Endian）
/// - [3-4] Voltage: 电池电压（Big-Endian，单位 mV）
/// - [5] Battery Level: 电量等级（0-100%）
class BatteryTestResponse {
  // ==================== 基础信息 ====================

  /// 响应状态码
  ///
  /// - 0x00: 正常返回（测试成功）
  /// - 其他: 测试失败或错误
  final int status;

  /// ADC 检测值
  ///
  /// 原始 ADC 采样数据（2 字节，Big-Endian）
  final int adData;

  /// 电池电压
  ///
  /// 单位：毫伏（mV）
  /// 范围：通常 3000-4200 mV（锂电池）
  final int voltage;

  /// 电量等级
  ///
  /// 范围：0-100%
  final int batteryLevel;

  /// 原始响应字节（用于调试）
  final List<int> rawData;

  // ==================== 构造函数 ====================

  const BatteryTestResponse({
    required this.status,
    required this.adData,
    required this.voltage,
    required this.batteryLevel,
    required this.rawData,
  });

  // ==================== 工厂方法 ====================

  /// 从协议字节解析
  ///
  /// [bytes]: 响应数据字节（最少 6 字节）
  ///
  /// 抛出 [AlloopProtocolException] 如果数据不足
  factory BatteryTestResponse.fromBytes(List<int> bytes) {
    // 验证数据长度
    if (bytes.length < 6) {
      throw AlloopProtocolException(
        'Battery test response too short: ${bytes.length} bytes (expected 6)',
      );
    }

    // 解析字段（Big-Endian）
    return BatteryTestResponse(
      status: bytes[0],
      adData: ByteUtils.getUint16(bytes, 1, isBigEndian: true),
      voltage: ByteUtils.getUint16(bytes, 3, isBigEndian: true),
      batteryLevel: bytes[5],
      rawData: List<int>.from(bytes),
    );
  }

  // ==================== Getters ====================

  /// 测试是否成功
  ///
  /// 返回 true 当 status == 0x00
  bool get isSuccess => status == 0x00;

  /// 获取电压（伏特，保留 2 位小数）
  ///
  /// 示例：4000 mV → 4.00 V
  double get voltageInVolts => voltage / 1000.0;

  // ==================== 重写方法 ====================

  @override
  String toString() {
    return 'BatteryTestResponse('
        'status=0x${status.toRadixString(16).padLeft(2, '0')}, '
        'isSuccess=$isSuccess, '
        'adData=$adData, '
        'voltage=${voltage}mV (${voltageInVolts.toStringAsFixed(2)}V), '
        'batteryLevel=$batteryLevel%'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is BatteryTestResponse &&
        other.status == status &&
        other.adData == adData &&
        other.voltage == voltage &&
        other.batteryLevel == batteryLevel;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        adData.hashCode ^
        voltage.hashCode ^
        batteryLevel.hashCode;
  }
}
