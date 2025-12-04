import 'package:alloop_blue/alloop_blue.dart';

/// 日志配置
class BleLoggerConfig {
  /// 当前日志级别
  ///
  /// 低于此级别的日志将被忽略
  final BleLogLevel level;

  /// 是否启用日志
  final bool enabled;

  /// 自定义日志处理器
  ///
  /// 设置后将替代默认的 print 输出
  final BleLogHandler? handler;

  const BleLoggerConfig({
    this.level = BleLogLevel.info,
    this.enabled = true,
    this.handler,
  });

  /// 调试配置
  const BleLoggerConfig.debug({this.enabled = true, this.handler})
    : level = BleLogLevel.debug;

  /// 生产配置
  const BleLoggerConfig.production({this.enabled = true, this.handler})
    : level = BleLogLevel.warning;

  /// 禁用日志
  const BleLoggerConfig.disabled()
    : level = BleLogLevel.none,
      enabled = false,
      handler = null;
}
