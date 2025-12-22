import 'package:alloop_blue/src/config/ble_logger_config.dart';
import 'package:alloop_blue/src/config/priority_queue_config.dart';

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

  /// 优先级队列配置
  ///
  /// SDK 使用优化的优先级队列系统，确保关键命令（如停止测量）立即执行
  final PriorityQueueConfig priorityQueueConfig;

  const AlloopBlueConfig({
    this.loggerConfig = const BleLoggerConfig(),
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
    this.connectionTimeout = const Duration(seconds: 15),
    this.commandTimeout = const Duration(seconds: 5),
    this.priorityQueueConfig = const PriorityQueueConfig.defaultConfig(),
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
