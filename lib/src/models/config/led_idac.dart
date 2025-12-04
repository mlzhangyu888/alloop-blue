/// LED IDAC 偏置配置模型
///
/// **用途**: LED 电流偏置校准
/// **场景**: 生产线测试、PPG 信号优化
///
/// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应修改此参数！
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x03
///
/// **IDAC 单位说明**:
/// - IDAC_Range=0: 单位 0.125 μA (±127*0.125 = ±15.875μA)
/// - IDAC_Range=1: 单位 0.25 μA (默认)
/// - IDAC_Range=2: 单位 0.5 μA
/// - IDAC_Range=3: 单位 1 μA
///
/// 示例:
/// ```dart
/// // 查询 LED IDAC 偏置
/// final ledIdac = await device.getLedIdac();
/// print('LED1 偏置: ${ledIdac.idacLed1}');
///
/// // 设置 LED IDAC 偏置（仅生产线）
/// await device.setLedIdac(
///   LedIdac(
///     idacLed1: 64,
///     idacLed2: 64,
///     idacLed3: 64,
///     idacLed4: 64,
///   ),
/// );
/// ```
class LedIdac {
  /// LED1 IDAC 偏置值
  ///
  /// **范围**: 0-127
  /// **单位**: 取决于 IDAC_Range 设置
  final int idacLed1;

  /// LED2 IDAC 偏置值
  ///
  /// **范围**: 0-127
  /// **单位**: 取决于 IDAC_Range 设置
  final int idacLed2;

  /// LED3 IDAC 偏置值
  ///
  /// **范围**: 0-127
  /// **单位**: 取决于 IDAC_Range 设置
  final int idacLed3;

  /// LED4 IDAC 偏置值
  ///
  /// **范围**: 0-127
  /// **单位**: 取决于 IDAC_Range 设置
  final int idacLed4;

  /// 创建 LED IDAC 偏置配置
  ///
  /// **参数范围**: 0-127
  ///
  /// 抛出:
  /// - [ArgumentError] 如果任何 IDAC 值超出范围 0-127
  const LedIdac({
    required this.idacLed1,
    required this.idacLed2,
    required this.idacLed3,
    required this.idacLed4,
  })  : assert(idacLed1 >= 0 && idacLed1 <= 127,
            'idacLed1 must be between 0 and 127'),
        assert(idacLed2 >= 0 && idacLed2 <= 127,
            'idacLed2 must be between 0 and 127'),
        assert(idacLed3 >= 0 && idacLed3 <= 127,
            'idacLed3 must be between 0 and 127'),
        assert(idacLed4 >= 0 && idacLed4 <= 127,
            'idacLed4 must be between 0 and 127');

  /// 从协议数据解析 LED IDAC 偏置
  ///
  /// **协议格式** (0x84 响应，type=0x03):
  /// ```
  /// ┌───────────┬───────────┬───────────┬───────────┐
  /// │ IDAC_Led1 │ IDAC_Led2 │ IDAC_Led3 │ IDAC_Led4 │
  /// │  1 byte   │  1 byte   │  1 byte   │  1 byte   │
  /// └───────────┴───────────┴───────────┴───────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// // 解析响应: [64, 64, 64, 64]
  /// final ledIdac = LedIdac.fromBytes(responseBytes);
  /// ```
  factory LedIdac.fromBytes(List<int> bytes) {
    if (bytes.length < 4) {
      throw ArgumentError(
        'Invalid LED IDAC data length: ${bytes.length}, expected at least 4 bytes',
      );
    }

    // 范围检查
    for (int i = 0; i < 4; i++) {
      if (bytes[i] < 0 || bytes[i] > 127) {
        throw ArgumentError(
          'Invalid IDAC value at LED${i + 1}: ${bytes[i]} (must be 0-127)',
        );
      }
    }

    return LedIdac(
      idacLed1: bytes[0],
      idacLed2: bytes[1],
      idacLed3: bytes[2],
      idacLed4: bytes[3],
    );
  }

  /// 转换为协议数据
  ///
  /// **协议格式** (0x05 指令，type=0x03):
  /// ```
  /// ┌───────────┬───────────┬───────────┬───────────┐
  /// │ IDAC_Led1 │ IDAC_Led2 │ IDAC_Led3 │ IDAC_Led4 │
  /// │  1 byte   │  1 byte   │  1 byte   │  1 byte   │
  /// └───────────┴───────────┴───────────┴───────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// final ledIdac = LedIdac(
  ///   idacLed1: 64,
  ///   idacLed2: 64,
  ///   idacLed3: 64,
  ///   idacLed4: 64,
  /// );
  /// final bytes = ledIdac.toBytes();
  /// // 输出: [64, 64, 64, 64]
  /// ```
  List<int> toBytes() {
    return [
      idacLed1,
      idacLed2,
      idacLed3,
      idacLed4,
    ];
  }

  @override
  String toString() {
    return 'LedIdac(led1=$idacLed1, led2=$idacLed2, led3=$idacLed3, led4=$idacLed4)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LedIdac &&
        other.idacLed1 == idacLed1 &&
        other.idacLed2 == idacLed2 &&
        other.idacLed3 == idacLed3 &&
        other.idacLed4 == idacLed4;
  }

  @override
  int get hashCode => Object.hash(idacLed1, idacLed2, idacLed3, idacLed4);
}
