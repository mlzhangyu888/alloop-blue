/// LED 电流配置模型
///
/// **用途**: LED 电流设置
/// **场景**: 生产线测试、PPG 信号强度调整
///
/// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应修改此参数！
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x04
///
/// **电流单位**: 0.2 mA
/// - 最小值: 0 (0 mA)
/// - 最大值: 250 (50 mA)
///
/// 示例:
/// ```dart
/// // 查询 LED 电流
/// final ledCurrent = await device.getLedCurrent();
/// print('LED1 电流: ${ledCurrent.getLed1CurrentInMa()} mA');
///
/// // 设置 LED 电流（仅生产线）
/// await device.setLedCurrent(
///   LedCurrent(
///     curLed1: 100,  // 20.0 mA
///     curLed2: 100,
///     curLed3: 100,
///     curLed4: 100,
///   ),
/// );
/// ```
class LedCurrent {
  /// LED1 电流值
  ///
  /// **范围**: 0-250
  /// **单位**: 0.2 mA（即 0-50 mA）
  final int curLed1;

  /// LED2 电流值
  ///
  /// **范围**: 0-250
  /// **单位**: 0.2 mA（即 0-50 mA）
  final int curLed2;

  /// LED3 电流值
  ///
  /// **范围**: 0-250
  /// **单位**: 0.2 mA（即 0-50 mA）
  final int curLed3;

  /// LED4 电流值
  ///
  /// **范围**: 0-250
  /// **单位**: 0.2 mA（即 0-50 mA）
  final int curLed4;

  /// 创建 LED 电流配置
  ///
  /// **参数范围**: 0-250（对应 0-50 mA）
  ///
  /// 抛出:
  /// - [ArgumentError] 如果任何电流值超出范围 0-250
  const LedCurrent({
    required this.curLed1,
    required this.curLed2,
    required this.curLed3,
    required this.curLed4,
  })  : assert(curLed1 >= 0 && curLed1 <= 250,
            'curLed1 must be between 0 and 250'),
        assert(curLed2 >= 0 && curLed2 <= 250,
            'curLed2 must be between 0 and 250'),
        assert(curLed3 >= 0 && curLed3 <= 250,
            'curLed3 must be between 0 and 250'),
        assert(curLed4 >= 0 && curLed4 <= 250,
            'curLed4 must be between 0 and 250');

  /// 从协议数据解析 LED 电流
  ///
  /// **协议格式** (0x84 响应，type=0x04):
  /// ```
  /// ┌──────────┬──────────┬──────────┬──────────┐
  /// │ Cur_Led1 │ Cur_Led2 │ Cur_Led3 │ Cur_Led4 │
  /// │  1 byte  │  1 byte  │  1 byte  │  1 byte  │
  /// └──────────┴──────────┴──────────┴──────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// // 解析响应: [100, 100, 100, 100]
  /// // → 每个 LED 电流 20.0 mA
  /// final ledCurrent = LedCurrent.fromBytes(responseBytes);
  /// ```
  factory LedCurrent.fromBytes(List<int> bytes) {
    if (bytes.length < 4) {
      throw ArgumentError(
        'Invalid LED current data length: ${bytes.length}, expected at least 4 bytes',
      );
    }

    // 范围检查
    for (int i = 0; i < 4; i++) {
      if (bytes[i] < 0 || bytes[i] > 250) {
        throw ArgumentError(
          'Invalid current value at LED${i + 1}: ${bytes[i]} (must be 0-250)',
        );
      }
    }

    return LedCurrent(
      curLed1: bytes[0],
      curLed2: bytes[1],
      curLed3: bytes[2],
      curLed4: bytes[3],
    );
  }

  /// 转换为协议数据
  ///
  /// **协议格式** (0x05 指令，type=0x04):
  /// ```
  /// ┌──────────┬──────────┬──────────┬──────────┐
  /// │ Cur_Led1 │ Cur_Led2 │ Cur_Led3 │ Cur_Led4 │
  /// │  1 byte  │  1 byte  │  1 byte  │  1 byte  │
  /// └──────────┴──────────┴──────────┴──────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// final ledCurrent = LedCurrent(
  ///   curLed1: 100,
  ///   curLed2: 100,
  ///   curLed3: 100,
  ///   curLed4: 100,
  /// );
  /// final bytes = ledCurrent.toBytes();
  /// // 输出: [100, 100, 100, 100]
  /// ```
  List<int> toBytes() {
    return [
      curLed1,
      curLed2,
      curLed3,
      curLed4,
    ];
  }

  // ==================== 便捷方法 ====================

  /// 获取 LED1 电流（mA）
  ///
  /// 示例:
  /// ```dart
  /// final current = ledCurrent.getLed1CurrentInMa();
  /// print('LED1 电流: $current mA');  // 输出: LED1 电流: 20.0 mA
  /// ```
  double getLed1CurrentInMa() => curLed1 * 0.2;

  /// 获取 LED2 电流（mA）
  double getLed2CurrentInMa() => curLed2 * 0.2;

  /// 获取 LED3 电流（mA）
  double getLed3CurrentInMa() => curLed3 * 0.2;

  /// 获取 LED4 电流（mA）
  double getLed4CurrentInMa() => curLed4 * 0.2;

  @override
  String toString() {
    return 'LedCurrent('
        'led1=${getLed1CurrentInMa()}mA, '
        'led2=${getLed2CurrentInMa()}mA, '
        'led3=${getLed3CurrentInMa()}mA, '
        'led4=${getLed4CurrentInMa()}mA)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LedCurrent &&
        other.curLed1 == curLed1 &&
        other.curLed2 == curLed2 &&
        other.curLed3 == curLed3 &&
        other.curLed4 == curLed4;
  }

  @override
  int get hashCode => Object.hash(curLed1, curLed2, curLed3, curLed4);
}
