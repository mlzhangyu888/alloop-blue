/// IDAC（数字模拟转换器）配置模型
///
/// **用途**: PPG 传感器校准
/// **场景**: 生产线测试、硬件调试
///
/// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应修改此参数！
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x02
///
/// 示例:
/// ```dart
/// // 查询 IDAC 配置
/// final config = await device.getIdacConfig();
/// print('极性: ${config.polarity}');
/// print('范围: ${config.range}');
///
/// // 设置 IDAC 配置（仅生产线）
/// await device.setIdacConfig(
///   IdacConfig(
///     polarity: IdacPolarity.negative,
///     range: IdacRange.range31_75uA,
///     switchEnabled: true,
///   ),
/// );
/// ```
library;

/// IDAC 极性枚举
enum IdacPolarity {
  /// 正极性 (+)
  positive(0x00),

  /// 负极性 (-) - 默认值
  negative(0x01);

  final int value;
  const IdacPolarity(this.value);

  /// 从协议值创建枚举
  static IdacPolarity fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid IDAC polarity value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (positive), 0x01 (negative)',
      ),
    );
  }

  String getDisplayName() {
    switch (this) {
      case IdacPolarity.positive:
        return '正极性 (+)';
      case IdacPolarity.negative:
        return '负极性 (-)';
    }
  }
}

/// IDAC 范围枚举
enum IdacRange {
  /// ±15.875 μA
  range15_875uA(0x00),

  /// ±31.75 μA - 默认值
  range31_75uA(0x01),

  /// ±63.5 μA
  range63_5uA(0x02),

  /// ±127 μA
  range127uA(0x03);

  final int value;
  const IdacRange(this.value);

  /// 从协议值创建枚举
  static IdacRange fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid IDAC range value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (±15.875μA), 0x01 (±31.75μA), 0x02 (±63.5μA), 0x03 (±127μA)',
      ),
    );
  }

  String getDisplayName() {
    switch (this) {
      case IdacRange.range15_875uA:
        return '±15.875 μA';
      case IdacRange.range31_75uA:
        return '±31.75 μA';
      case IdacRange.range63_5uA:
        return '±63.5 μA';
      case IdacRange.range127uA:
        return '±127 μA';
    }
  }
}

/// IDAC 配置类
///
/// **⚠️ 警告**: 仅供生产线/工程师使用！
///
/// IDAC（Integrated Digital-to-Analog Converter）用于 PPG 传感器校准。
/// 不正确的配置可能导致传感器数据异常。
class IdacConfig {
  /// IDAC 极性
  final IdacPolarity polarity;

  /// IDAC 范围
  final IdacRange range;

  /// 开关使能
  ///
  /// - `true`: 使能（0x00）
  /// - `false`: 禁用（0x01）
  final bool switchEnabled;

  const IdacConfig({
    required this.polarity,
    required this.range,
    required this.switchEnabled,
  });

  /// 从协议数据解析 IDAC 配置
  ///
  /// **协议格式** (0x84 响应，type=0x02):
  /// ```
  /// ┌─────────┬─────────────┬────┐
  /// │ Pol     │ IDAC_Range  │ SW │
  /// │ 1 byte  │ 1 byte      │1 b │
  /// └─────────┴─────────────┴────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// // 解析响应: [0x01, 0x01, 0x00]
  /// // → 负极性，±31.75μA，使能
  /// final config = IdacConfig.fromBytes(responseBytes);
  /// ```
  factory IdacConfig.fromBytes(List<int> bytes) {
    if (bytes.length < 3) {
      throw ArgumentError(
        'Invalid IDAC config data length: ${bytes.length}, expected at least 3 bytes',
      );
    }

    final polarity = IdacPolarity.fromValue(bytes[0]);
    final range = IdacRange.fromValue(bytes[1]);
    final switchValue = bytes[2];
    final switchEnabled = switchValue == 0x00; // 0x00 = enable, 0x01 = disable

    return IdacConfig(
      polarity: polarity,
      range: range,
      switchEnabled: switchEnabled,
    );
  }

  /// 转换为协议数据
  ///
  /// **协议格式** (0x05 指令，type=0x02):
  /// ```
  /// ┌─────────┬─────────────┬────┐
  /// │ Pol     │ IDAC_Range  │ SW │
  /// │ 1 byte  │ 1 byte      │1 b │
  /// └─────────┴─────────────┴────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// final config = IdacConfig(
  ///   polarity: IdacPolarity.negative,
  ///   range: IdacRange.range31_75uA,
  ///   switchEnabled: true,
  /// );
  /// final bytes = config.toBytes();
  /// // 输出: [0x01, 0x01, 0x00]
  /// ```
  List<int> toBytes() {
    return [
      polarity.value,
      range.value,
      switchEnabled ? 0x00 : 0x01, // enable = 0x00, disable = 0x01
    ];
  }

  @override
  String toString() {
    return 'IdacConfig(polarity=${polarity.getDisplayName()}, '
        'range=${range.getDisplayName()}, '
        'switchEnabled=$switchEnabled)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IdacConfig &&
        other.polarity == polarity &&
        other.range == range &&
        other.switchEnabled == switchEnabled;
  }

  @override
  int get hashCode => Object.hash(polarity, range, switchEnabled);
}
