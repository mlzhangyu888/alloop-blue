/// 测量间隔枚举
///
/// 用于切换设备的测量间隔模式，在数据密度和续航时间之间做出权衡。
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x20
///
/// **模式对比**:
/// - 正常模式: 2.5min心率 + 5min血氧，续航 3-5 天
/// - 节能模式: 15min心率 + 30min血氧，续航 7-10 天
///
/// **使用场景**:
/// - 日常佩戴：正常模式（数据密度高，适合日常监测）
/// - 长途旅行：节能模式（延长续航，减少充电频率）
/// - 运动场景：正常模式（实时监测）
/// - 睡眠监测：节能模式（夜间无需高频采样）
///
/// 示例:
/// ```dart
/// // 切换到节能模式以延长续航
/// await device.setMeasurementInterval(MeasurementInterval.eco);
///
/// // 查询当前模式
/// final interval = await device.getMeasurementInterval();
/// if (interval == MeasurementInterval.eco) {
///   print('当前处于节能模式，续航约 7-10 天');
/// }
/// ```
enum MeasurementInterval {
  /// 正常模式
  ///
  /// **测量频率**:
  /// - 心率: 每 2.5 分钟
  /// - 血氧: 每 5 分钟
  ///
  /// **续航**: 3-5 天
  ///
  /// **适用场景**:
  /// - 日常佩戴
  /// - 运动监测
  /// - 健康数据实时追踪
  normal(0x00),

  /// 节能模式
  ///
  /// **测量频率**:
  /// - 心率: 每 15 分钟
  /// - 血氧: 每 30 分钟
  ///
  /// **续航**: 7-10 天
  ///
  /// **适用场景**:
  /// - 长途旅行
  /// - 夜间睡眠（无需高频采样）
  /// - 减少充电频率
  eco(0x01);

  /// 测量间隔值（协议 Content 字段）
  final int value;

  const MeasurementInterval(this.value);

  /// 从协议 Content 值创建枚举
  ///
  /// 示例:
  /// ```dart
  /// final interval = MeasurementInterval.fromValue(0x00);
  /// print(interval); // MeasurementInterval.normal
  /// ```
  ///
  /// 抛出:
  /// - [ArgumentError] 如果 value 无效（不是 0x00 或 0x01）
  static MeasurementInterval fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid measurement interval value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (normal), 0x01 (eco)',
      ),
    );
  }

  /// 获取可读的模式名称
  ///
  /// 示例:
  /// ```dart
  /// print(MeasurementInterval.normal.getModeName()); // "正常模式"
  /// print(MeasurementInterval.eco.getModeName()); // "节能模式"
  /// ```
  String getModeName() {
    switch (this) {
      case MeasurementInterval.normal:
        return '正常模式';
      case MeasurementInterval.eco:
        return '节能模式';
    }
  }

  /// 获取详细说明
  ///
  /// 包含测量频率和续航信息。
  ///
  /// 示例:
  /// ```dart
  /// print(MeasurementInterval.normal.getDescription());
  /// // 输出: "2.5min心率 + 5min血氧，续航 3-5 天"
  /// ```
  String getDescription() {
    switch (this) {
      case MeasurementInterval.normal:
        return '2.5min心率 + 5min血氧，续航 3-5 天';
      case MeasurementInterval.eco:
        return '15min心率 + 30min血氧，续航 7-10 天';
    }
  }

  @override
  String toString() => name;
}
