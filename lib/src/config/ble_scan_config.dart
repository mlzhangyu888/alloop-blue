/// 蓝牙扫描配置
class BleScanConfig {
  /// 过滤的服务 UUID 列表
  /// 注意: 某些设备可能不在广播中包含服务 UUID，建议优先使用 deviceNameFilter
  final List<String>? serviceUuids;

  /// 扫描超时时间
  final Duration? timeout;

  /// RSSI 阈值（信号强度过滤）
  final int? rssiThreshold;

  /// 设备名称过滤（不区分大小写）
  /// 支持部分匹配，例如: "alloop" 可以匹配 "Alloop Ring"、"ALLOOP-001" 等
  /// 这是推荐的过滤方式，因为设备名称通常包含在广播数据中
  final String? deviceNameFilter;

  const BleScanConfig({
    this.serviceUuids,
    this.timeout,
    this.rssiThreshold,
    this.deviceNameFilter,
  });
}