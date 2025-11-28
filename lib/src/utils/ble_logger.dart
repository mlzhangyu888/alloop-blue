/// Alloop ble SDK 统一日志系统
///
/// 提供可配置的日志输出，支持：
/// - 日志级别控制
/// - 自定义日志处理器
/// - 标签分类
///
/// 使用示例：
/// ```dart
/// // 方式1: 通过配置创建实例（推荐用于初始化）
/// final config = BleLoggerConfig.debug();
/// final logger = BleLogger(config);
/// BleLogger.setInstance(logger);
///
/// // 方式2: 使用静态方法（推荐用于日常使用）
/// BleLogger.d('BleQueue', 'Command sent: 0x01');
/// BleLogger.i('BleScanner', 'Device found');
/// ```
class BleLogger {
  /// 日志配置
  final BleLoggerConfig config;

  /// 全局实例（通过 setInstance 设置）
  static BleLogger? _instance;

  /// 构造函数
  const BleLogger(this.config);

  /// 设置全局实例（在 SDK 初始化时调用）
  static void setInstance(BleLogger instance) {
    _instance = instance;
  }

  /// 获取全局实例
  static BleLogger get instance {
    // 如果未初始化，使用默认配置
    _instance ??= const BleLogger(BleLoggerConfig());
    return _instance!;
  }

  // ==================== 实例方法 ====================

  /// 记录调试日志
  void debug(String tag, String message) {
    _log(BleLogLevel.debug, tag, message);
  }

  /// 记录信息日志
  void info(String tag, String message) {
    _log(BleLogLevel.info, tag, message);
  }

  /// 记录警告日志
  void warning(String tag, String message) {
    _log(BleLogLevel.warning, tag, message);
  }

  /// 记录错误日志
  void error(String tag, String message, [Object? error, StackTrace? stack]) {
    _log(BleLogLevel.error, tag, message);
    if (error != null) {
      _log(BleLogLevel.error, tag, 'Error: $error');
    }
    if (stack != null) {
      _log(BleLogLevel.error, tag, 'Stack: $stack');
    }
  }

  /// 记录字节数据（十六进制格式）
  void logBytes(String tag, String message, List<int> data) {
    if (!_shouldLog(BleLogLevel.debug)) return;
    final hexStr = data
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
    _log(BleLogLevel.debug, tag, '$message: $hexStr');
  }

  // ==================== 静态便捷方法 ====================

  /// 记录调试日志（静态方法）
  static void d(String tag, String message) {
    instance.debug(tag, message);
  }

  /// 记录信息日志（静态方法）
  static void i(String tag, String message) {
    instance.info(tag, message);
  }

  /// 记录警告日志（静态方法）
  static void w(String tag, String message) {
    instance.warning(tag, message);
  }

  /// 记录错误日志（静态方法）
  static void e(
    String tag,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    instance.error(tag, message, error, stack);
  }

  /// 记录字节数据（静态方法）
  static void bytes(String tag, String message, List<int> data) {
    instance.logBytes(tag, message, data);
  }

  // ==================== 内部实现 ====================

  /// 内部日志处理
  void _log(BleLogLevel logLevel, String tag, String message) {
    if (!_shouldLog(logLevel)) return;

    final timestamp = DateTime.now().toIso8601String().substring(11, 23);
    final levelStr = logLevel.name.toUpperCase().padRight(5);
    final formattedMessage = '$timestamp [$levelStr] [$tag] $message';

    if (config.handler != null) {
      config.handler!(logLevel, tag, message);
    } else {
      // ignore: avoid_print
      print(formattedMessage);
    }
  }

  /// 检查是否应该记录日志
  bool _shouldLog(BleLogLevel logLevel) {
    if (!config.enabled) return false;
    return logLevel.index >= config.level.index;
  }
}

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

/// 日志级别
enum BleLogLevel {
  /// 调试级别（最详细）
  debug,

  /// 信息级别
  info,

  /// 警告级别
  warning,

  /// 错误级别
  error,

  /// 关闭日志
  none,
}

/// 日志处理器类型
///
/// [level] 日志级别
/// [tag] 日志标签
/// [message] 日志消息
typedef BleLogHandler =
    void Function(BleLogLevel level, String tag, String message);
