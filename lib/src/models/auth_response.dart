import 'dart:typed_data';

/// 授权响应数据
///
/// 根据协议规范 7.1 节，授权成功后设备会一次性返回完整的设备状态信息
///
/// 数据格式（42 字节）：
/// - Result(1B): 结果码，0x00 表示成功
/// - Battery(1B): 电量 (0-100)
/// - State(1B): 设备状态
/// - Steps(4B): 步数
/// - Distance(4B): 距离 (单位: 米)
/// - Calorie(4B): 卡路里 (单位: 千卡)
/// - Heart Rate Data(3B): 心率数据
/// - SpO2 Data(3B): 血氧数据
/// - Temp A(2B): 温度 A (单位: 0.01°C)
/// - Temp B(2B): 温度 B (单位: 0.01°C)
/// - History Data Flags(4B): 历史数据标志位
/// - 其他状态信息...
class AuthResponse {
  /// 结果码 (0x00 = 成功)
  final int result;

  /// 电量 (0-100)
  final int batteryLevel;

  /// 设备状态
  final int deviceState;

  /// 步数
  final int steps;

  /// 距离 (米)
  final int distance;

  /// 卡路里 (千卡)
  final int calorie;

  /// 心率 (bpm)
  final int? heartRate;

  /// 血氧 (%)
  final int? spo2;

  /// 温度 A (°C)
  final double? tempA;

  /// 温度 B (°C)
  final double? tempB;

  /// 历史数据标志位
  final int historyDataFlags;

  /// 原始数据
  final List<int> rawData;

  const AuthResponse({
    required this.result,
    required this.batteryLevel,
    required this.deviceState,
    required this.steps,
    required this.distance,
    required this.calorie,
    this.heartRate,
    this.spo2,
    this.tempA,
    this.tempB,
    required this.historyDataFlags,
    required this.rawData,
  });

  /// 从字节数组解析授权响应
  factory AuthResponse.fromBytes(List<int> bytes) {
    if (bytes.length < 42) {
      throw ArgumentError('Invalid auth response data length: ${bytes.length}, expected >= 42');
    }

    final buffer = ByteData.sublistView(Uint8List.fromList(bytes));

    // 解析数据
    final result = bytes[0];
    final batteryLevel = bytes[1];
    final deviceState = bytes[2];

    // 步数、距离、卡路里 (小端序)
    final steps = buffer.getUint32(3, Endian.little);
    final distance = buffer.getUint32(7, Endian.little);
    final calorie = buffer.getUint32(11, Endian.little);

    // 心率数据 (3 字节)
    int? heartRate;
    if (bytes[15] != 0xFF) {
      heartRate = bytes[15];
    }

    // 血氧数据 (3 字节)
    int? spo2;
    if (bytes[18] != 0xFF) {
      spo2 = bytes[18];
    }

    // 温度 A (2 字节, 小端序, 单位 0.01°C)
    double? tempA;
    final tempAValue = buffer.getUint16(21, Endian.little);
    if (tempAValue != 0xFFFF) {
      tempA = tempAValue / 100.0;
    }

    // 温度 B (2 字节, 小端序, 单位 0.01°C)
    double? tempB;
    final tempBValue = buffer.getUint16(23, Endian.little);
    if (tempBValue != 0xFFFF) {
      tempB = tempBValue / 100.0;
    }

    // 历史数据标志位 (4 字节, 小端序)
    final historyDataFlags = buffer.getUint32(25, Endian.little);

    return AuthResponse(
      result: result,
      batteryLevel: batteryLevel,
      deviceState: deviceState,
      steps: steps,
      distance: distance,
      calorie: calorie,
      heartRate: heartRate,
      spo2: spo2,
      tempA: tempA,
      tempB: tempB,
      historyDataFlags: historyDataFlags,
      rawData: bytes,
    );
  }

  /// 授权是否成功
  bool get isSuccess => result == 0x00;

  /// 是否有历史测量数据
  bool get hasMeasurementHistory => (historyDataFlags & 0x01) != 0;

  /// 是否有历史运动记录
  bool get hasSportsHistory => (historyDataFlags & 0x02) != 0;

  /// 是否有历史活动数据
  bool get hasActivityHistory => (historyDataFlags & 0x04) != 0;

  @override
  String toString() {
    return 'AuthResponse('
        'result: ${isSuccess ? "Success" : "Failed (0x${result.toRadixString(16)})"}, '
        'battery: $batteryLevel%, '
        'steps: $steps, '
        'distance: ${distance}m, '
        'calorie: ${calorie}kcal, '
        'heartRate: $heartRate, '
        'spo2: $spo2%, '
        'tempA: $tempA°C, '
        'tempB: $tempB°C, '
        'hasHistory: {measurements: $hasMeasurementHistory, sports: $hasSportsHistory, activities: $hasActivityHistory}'
        ')';
  }
}
