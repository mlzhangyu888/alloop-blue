/// OSA 监测计划状态枚举
///
/// 睡眠呼吸暂停综合症（OSA）监测计划的状态。
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5, type=0x22
///
/// **状态机**:
/// ```
/// off (关闭)
///   ↓ 用户启动监测
/// monitoring (监测中)
///   ↓ 用户关闭监测（睡眠中）
/// pendingClose (待关闭)
///   ↓ 用户醒来，自动关闭
/// off (关闭)
/// ```
///
/// **睡眠保护机制**:
/// - 如果用户在睡眠中关闭 OSA 监测，设备会进入 `pendingClose` 状态
/// - 等待用户醒来后自动关闭，避免打断睡眠
/// - 如果需要立即关闭，可以使用 `setOsaMonitoring(enable: false, forceClose: true)`
///
/// 示例:
/// ```dart
/// // 查询当前状态
/// final status = await device.getOsaMonitoringStatus();
/// if (status == OsaStatus.monitoring) {
///   print('OSA 监测进行中');
/// } else if (status == OsaStatus.pendingClose) {
///   print('OSA 监测待关闭（等待用户醒来）');
/// }
/// ```
enum OsaStatus {
  /// 监测计划关闭
  ///
  /// 设备未启动 OSA 监测，睡眠呼吸暂停数据不会被记录。
  ///
  /// **状态值**: 0x00
  off(0x00),

  /// 正在监测中
  ///
  /// 设备正在监测睡眠呼吸暂停，会记录离线 OSA 数据。
  ///
  /// **状态值**: 0x01
  ///
  /// **注意事项**:
  /// - 蓝牙断开后会自动停止 OSA 监测
  /// - 监测期间设备会持续记录 PPG 和血氧数据
  monitoring(0x01),

  /// 待关闭（睡眠保护）
  ///
  /// 用户在睡眠中关闭了 OSA 监测，设备进入待关闭状态，
  /// 等待用户醒来后自动关闭，避免打断睡眠。
  ///
  /// **状态值**: 0x02
  ///
  /// **触发条件**:
  /// - 用户在睡眠中调用 `setOsaMonitoring(enable: false)`
  /// - 设备检测到用户仍在睡眠状态
  ///
  /// **自动关闭**:
  /// - 等待用户醒来（退出睡眠状态）后自动关闭
  ///
  /// **强制关闭**:
  /// - 可以使用 `setOsaMonitoring(enable: false, forceClose: true)` 立即关闭
  pendingClose(0x02);

  /// OSA 状态值（协议 Content 字段）
  final int value;

  const OsaStatus(this.value);

  /// 从协议 Content 值创建枚举
  ///
  /// 示例:
  /// ```dart
  /// final status = OsaStatus.fromValue(0x01);
  /// print(status); // OsaStatus.monitoring
  /// ```
  ///
  /// 抛出:
  /// - [ArgumentError] 如果 value 无效（不是 0x00, 0x01, 0x02）
  static OsaStatus fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid OSA status value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid values: 0x00 (off), 0x01 (monitoring), 0x02 (pendingClose)',
      ),
    );
  }

  /// 获取可读的状态名称
  ///
  /// 示例:
  /// ```dart
  /// print(OsaStatus.off.getStatusName()); // "监测计划关闭"
  /// print(OsaStatus.monitoring.getStatusName()); // "正在监测中"
  /// print(OsaStatus.pendingClose.getStatusName()); // "待关闭（睡眠保护）"
  /// ```
  String getStatusName() {
    switch (this) {
      case OsaStatus.off:
        return '监测计划关闭';
      case OsaStatus.monitoring:
        return '正在监测中';
      case OsaStatus.pendingClose:
        return '待关闭（睡眠保护）';
    }
  }

  /// 获取详细说明
  ///
  /// 包含状态的详细解释。
  ///
  /// 示例:
  /// ```dart
  /// print(OsaStatus.pendingClose.getDescription());
  /// // 输出: "用户在睡眠中关闭了监测，等待醒来后自动关闭"
  /// ```
  String getDescription() {
    switch (this) {
      case OsaStatus.off:
        return '未启动 OSA 监测';
      case OsaStatus.monitoring:
        return '设备正在监测睡眠呼吸暂停';
      case OsaStatus.pendingClose:
        return '用户在睡眠中关闭了监测，等待醒来后自动关闭';
    }
  }

  /// 判断是否正在监测
  ///
  /// **注意**: `monitoring` 和 `pendingClose` 都算作监测中
  /// （`pendingClose` 状态下设备仍在记录数据，只是计划关闭）
  bool get isMonitoring {
    return this == OsaStatus.monitoring || this == OsaStatus.pendingClose;
  }

  /// 判断监测是否已完全关闭
  bool get isClosed {
    return this == OsaStatus.off;
  }

  @override
  String toString() => name;
}
