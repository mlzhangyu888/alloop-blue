/// SDK 配置
class AlloopBlueConfig {
  /// 日志级别
  final LogLevel logLevel;

  /// 是否自动重连
  final bool autoReconnect;

  /// 重连最大次数
  final int maxReconnectAttempts;

  /// 重连间隔
  final Duration reconnectInterval;

  /// 默认连接超时
  final Duration connectionTimeout;

  /// 默认命令超时
  final Duration commandTimeout;

  const AlloopBlueConfig({
    this.logLevel = LogLevel.info,
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
    this.connectionTimeout = const Duration(seconds: 15),
    this.commandTimeout = const Duration(seconds: 5),
  });

  /// 生产环境配置
  factory AlloopBlueConfig.production() => const AlloopBlueConfig(
        logLevel: LogLevel.warning,
        autoReconnect: true,
      );

  /// 调试环境配置
  factory AlloopBlueConfig.debug() => const AlloopBlueConfig(
        logLevel: LogLevel.debug,
        autoReconnect: false,
      );
}

/// 日志级别
enum LogLevel {
  debug,
  info,
  warning,
  error,
  none,
}

/// 蓝牙扫描配置
class BleScanConfig {
  /// 过滤的服务 UUID 列表
  final List<String>? serviceUuids;

  /// 扫描超时时间
  final Duration? timeout;

  /// RSSI 阈值（信号强度过滤）
  final int? rssiThreshold;

  const BleScanConfig({
    this.serviceUuids,
    this.timeout,
    this.rssiThreshold,
  });
}

/// 蓝牙连接配置
class BleConnectionConfig {
  /// 连接超时时间
  final Duration timeout;

  /// 是否自动重连
  final bool autoReconnect;

  /// 重连最大次数
  final int maxReconnectAttempts;

  /// 重连间隔
  final Duration reconnectInterval;

  const BleConnectionConfig({
    this.timeout = const Duration(seconds: 15),
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
  });
}
