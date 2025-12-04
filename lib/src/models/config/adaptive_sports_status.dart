/// 自适应运动监测状态枚举
///
/// 自适应运动监测可以自动识别用户的运动类型。
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x23
///
/// **识别类型**:
/// 自适应运动监测可以自动识别以下运动类型：
/// - 自动健走
/// - 自动跑步
/// - 自动户外骑行
/// - 球类运动
///
/// **使用场景**:
/// - 启用后，设备会自动检测用户的运动活动并记录特征数据
/// - MeasurementManager: 用户主动启动的运动测量（点测模式）
/// - 自适应运动监测: 设备自动检测和记录运动活动（后台运行）
///
/// 示例:
/// ```dart
/// // 查询状态
/// final status = await device.getSportsMonitoringStatus();
/// if (status == AdaptiveSportsStatus.enabled) {
///   print('自适应运动监测已启用');
/// }
/// ```
enum AdaptiveSportsStatus {
  /// 监测计划关闭
  ///
  /// 设备不会自动识别运动活动。
  ///
  /// **状态值**: 0x00
  disabled(0x00),

  /// 监测计划启用
  ///
  /// 设备会自动检测用户的运动活动并记录特征数据。
  ///
  /// **状态值**: 0x01
  ///
  /// **识别类型**:
  /// - 自动健走
  /// - 自动跑步
  /// - 自动户外骑行
  /// - 球类运动
  enabled(0x01);

  /// 监测状态值（协议 Content 字段）
  final int value;

  const AdaptiveSportsStatus(this.value);

  /// 从协议 Content 值创建枚举
  ///
  /// 示例:
  /// ```dart
  /// final status = AdaptiveSportsStatus.fromValue(0x01);
  /// print(status); // AdaptiveSportsStatus.enabled
  /// ```
  ///
  /// 抛出:
  /// - [ArgumentError] 如果 value 无效（不是 0x00 或 0x01）
  static AdaptiveSportsStatus fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid adaptive sports status value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (disabled), 0x01 (enabled)',
      ),
    );
  }

  /// 获取可读的状态名称
  ///
  /// 示例:
  /// ```dart
  /// print(AdaptiveSportsStatus.disabled.getStatusName()); // "监测计划关闭"
  /// print(AdaptiveSportsStatus.enabled.getStatusName()); // "监测计划启用"
  /// ```
  String getStatusName() {
    switch (this) {
      case AdaptiveSportsStatus.disabled:
        return '监测计划关闭';
      case AdaptiveSportsStatus.enabled:
        return '监测计划启用';
    }
  }

  /// 获取详细说明
  ///
  /// 包含功能的详细解释。
  ///
  /// 示例:
  /// ```dart
  /// print(AdaptiveSportsStatus.enabled.getDescription());
  /// // 输出: "设备会自动识别运动活动"
  /// ```
  String getDescription() {
    switch (this) {
      case AdaptiveSportsStatus.disabled:
        return '设备不会自动识别运动活动';
      case AdaptiveSportsStatus.enabled:
        return '设备会自动识别运动活动';
    }
  }

  /// 判断监测是否启用
  bool get isEnabled => this == AdaptiveSportsStatus.enabled;

  /// 判断监测是否关闭
  bool get isDisabled => this == AdaptiveSportsStatus.disabled;

  @override
  String toString() => name;
}
