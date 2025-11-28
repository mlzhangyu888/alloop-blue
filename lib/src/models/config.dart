// 导入日志配置
import 'package:alloop_blue/src/utils/ble_logger.dart';

/// SDK 配置
class AlloopBlueConfig {
  /// 日志配置
  final BleLoggerConfig loggerConfig;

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
    this.loggerConfig = const BleLoggerConfig(),
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
    this.connectionTimeout = const Duration(seconds: 15),
    this.commandTimeout = const Duration(seconds: 5),
  });

  /// 生产环境配置
  factory AlloopBlueConfig.production() => const AlloopBlueConfig(
        loggerConfig: BleLoggerConfig.production(),
        autoReconnect: true,
      );

  /// 调试环境配置
  factory AlloopBlueConfig.debug() => const AlloopBlueConfig(
        loggerConfig: BleLoggerConfig.debug(),
        autoReconnect: false,
      );
}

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
