/// TIA（跨阻放大器）配置模型
///
/// **用途**: PPG 传感器信号放大参数配置
/// **场景**: 生产线测试、信号优化
///
/// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应修改此参数！
///
/// **协议支持**: Alloop 协议01 § 7.5, type=0x05
///
/// 示例:
/// ```dart
/// // 查询 TIA 配置（需要通过 DeviceConfigManager 实现）
/// final tiaConfig = await device.getTiaConfig(TiaChannel.channel0);
///
/// // 设置 TIA 配置（仅生产线）
/// await device.setTiaConfig(
///   TiaConfig(
///     channel: TiaChannel.channel0,
///     rf: TiaRf.rf500K,
///     cf: TiaCf.cf5p,
///   ),
/// );
/// ```
library;

/// TIA 通道枚举
enum TiaChannel {
  /// 通道0: LED1、LED4
  channel0(0x00),

  /// 通道1: LED2、LED3
  channel1(0x01);

  final int value;
  const TiaChannel(this.value);

  /// 从协议值创建枚举
  static TiaChannel fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid TIA channel value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (channel0/LED1,LED4), 0x01 (channel1/LED2,LED3)',
      ),
    );
  }

  String getDisplayName() {
    switch (this) {
      case TiaChannel.channel0:
        return 'LED1, LED4';
      case TiaChannel.channel1:
        return 'LED2, LED3';
    }
  }
}

/// TIA 反馈电阻枚举
enum TiaRf {
  /// 500 kΩ
  rf500K(0x00),

  /// 250 kΩ
  rf250K(0x01),

  /// 100 kΩ
  rf100K(0x02),

  /// 50 kΩ
  rf50K(0x03),

  /// 25 kΩ
  rf25K(0x04),

  /// 10 kΩ
  rf10K(0x05),

  /// 1 MΩ
  rf1M(0x06),

  /// 2 MΩ
  rf2M(0x07),

  /// 1.5 MΩ
  rf1_5M(0x08);

  final int value;
  const TiaRf(this.value);

  /// 从协议值创建枚举
  static TiaRf fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid TIA Rf value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00-0x08',
      ),
    );
  }

  String getDisplayName() {
    switch (this) {
      case TiaRf.rf500K:
        return '500 kΩ';
      case TiaRf.rf250K:
        return '250 kΩ';
      case TiaRf.rf100K:
        return '100 kΩ';
      case TiaRf.rf50K:
        return '50 kΩ';
      case TiaRf.rf25K:
        return '25 kΩ';
      case TiaRf.rf10K:
        return '10 kΩ';
      case TiaRf.rf1M:
        return '1 MΩ';
      case TiaRf.rf2M:
        return '2 MΩ';
      case TiaRf.rf1_5M:
        return '1.5 MΩ';
    }
  }
}

/// TIA 反馈电容枚举
enum TiaCf {
  /// 5 pF
  cf5p(0x00),

  /// 2.5 pF
  cf2_5p(0x01),

  /// 10 pF
  cf10p(0x02),

  /// 7.5 pF
  cf7_5p(0x03),

  /// 20 pF
  cf20p(0x04),

  /// 17.5 pF
  cf17_5p(0x05),

  /// 25 pF
  cf25p(0x06),

  /// 22.5 pF
  cf22_5p(0x07);

  final int value;
  const TiaCf(this.value);

  /// 从协议值创建枚举
  static TiaCf fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid TIA Cf value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00-0x07',
      ),
    );
  }

  String getDisplayName() {
    switch (this) {
      case TiaCf.cf5p:
        return '5 pF';
      case TiaCf.cf2_5p:
        return '2.5 pF';
      case TiaCf.cf10p:
        return '10 pF';
      case TiaCf.cf7_5p:
        return '7.5 pF';
      case TiaCf.cf20p:
        return '20 pF';
      case TiaCf.cf17_5p:
        return '17.5 pF';
      case TiaCf.cf25p:
        return '25 pF';
      case TiaCf.cf22_5p:
        return '22.5 pF';
    }
  }
}

/// TIA 配置类
///
/// **⚠️ 警告**: 仅供生产线/工程师使用！
///
/// TIA（Trans-Impedance Amplifier，跨阻放大器）用于将 PPG 传感器的
/// 微弱电流信号转换为电压信号并放大。不正确的配置可能导致信号失真或饱和。
class TiaConfig {
  /// TIA 通道
  final TiaChannel channel;

  /// 反馈电阻（决定放大倍数）
  final TiaRf rf;

  /// 反馈电容（决定滤波特性）
  final TiaCf cf;

  const TiaConfig({
    required this.channel,
    required this.rf,
    required this.cf,
  });

  /// 从协议数据解析 TIA 配置
  ///
  /// **协议格式** (0x84 响应，type=0x05):
  /// ```
  /// ┌─────────┬────────┬────────┐
  /// │ Channel │   RF   │   CF   │
  /// │ 1 byte  │ 1 byte │ 1 byte │
  /// └─────────┴────────┴────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// // 解析响应: [0x00, 0x00, 0x00]
  /// // → 通道0（LED1,LED4），500kΩ，5pF
  /// final tiaConfig = TiaConfig.fromBytes(responseBytes);
  /// ```
  factory TiaConfig.fromBytes(List<int> bytes) {
    if (bytes.length < 3) {
      throw ArgumentError(
        'Invalid TIA config data length: ${bytes.length}, expected at least 3 bytes',
      );
    }

    final channel = TiaChannel.fromValue(bytes[0]);
    final rf = TiaRf.fromValue(bytes[1]);
    final cf = TiaCf.fromValue(bytes[2]);

    return TiaConfig(
      channel: channel,
      rf: rf,
      cf: cf,
    );
  }

  /// 转换为协议数据
  ///
  /// **协议格式** (0x05 指令，type=0x05):
  /// ```
  /// ┌─────────┬────────┬────────┐
  /// │ Channel │   RF   │   CF   │
  /// │ 1 byte  │ 1 byte │ 1 byte │
  /// └─────────┴────────┴────────┘
  /// ```
  ///
  /// 示例:
  /// ```dart
  /// final tiaConfig = TiaConfig(
  ///   channel: TiaChannel.channel0,
  ///   rf: TiaRf.rf500K,
  ///   cf: TiaCf.cf5p,
  /// );
  /// final bytes = tiaConfig.toBytes();
  /// // 输出: [0x00, 0x00, 0x00]
  /// ```
  List<int> toBytes() {
    return [
      channel.value,
      rf.value,
      cf.value,
    ];
  }

  @override
  String toString() {
    return 'TiaConfig('
        'channel=${channel.getDisplayName()}, '
        'rf=${rf.getDisplayName()}, '
        'cf=${cf.getDisplayName()})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TiaConfig &&
        other.channel == channel &&
        other.rf == rf &&
        other.cf == cf;
  }

  @override
  int get hashCode => Object.hash(channel, rf, cf);
}
