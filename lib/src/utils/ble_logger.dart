/// Alloop ble SDK 统一日志系统
///
/// 提供可配置的日志输出，支持：
/// - 日志级别控制
/// - 自定义日志处理器
/// - 标签分类
///
/// 使用示例：
/// ```dart
/// // 配置日志级别
/// BleLogger.level = BleLogLevel.debug;
///
/// // 设置自定义日志处理器
/// BleLogger.handler = (level, tag, message) {
///   // 自定义处理，如写入文件或上报
/// };
///
/// // 记录日志
/// BleLogger.d('BleQueue', 'Command sent: 0x01');
/// ```
class BleLogger {
  BleLogger._();

  /// 当前日志级别
  ///
  /// 低于此级别的日志将被忽略
  static BleLogLevel level = BleLogLevel.debug;

  /// 是否启用日志
  static bool enabled = true;

  /// 自定义日志处理器
  ///
  /// 设置后将替代默认的 print 输出
  static BleLogHandler? handler;

  /// 记录调试日志
  static void d(String tag, String message) {
    _log(BleLogLevel.debug, tag, message);
  }

  /// 记录信息日志
  static void i(String tag, String message) {
    _log(BleLogLevel.info, tag, message);
  }

  /// 记录警告日志
  static void w(String tag, String message) {
    _log(BleLogLevel.warning, tag, message);
  }

  /// 记录错误日志
  static void e(
    String tag,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    _log(BleLogLevel.error, tag, message);
    if (error != null) {
      _log(BleLogLevel.error, tag, 'Error: $error');
    }
    if (stack != null) {
      _log(BleLogLevel.error, tag, 'Stack: $stack');
    }
  }

  /// 记录字节数据（十六进制格式）
  static void bytes(String tag, String message, List<int> data) {
    if (!_shouldLog(BleLogLevel.debug)) return;
    final hexStr = data
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
    _log(BleLogLevel.debug, tag, '$message: $hexStr');
  }

  /// 内部日志处理
  static void _log(BleLogLevel logLevel, String tag, String message) {
    if (!_shouldLog(logLevel)) return;

    final timestamp = DateTime.now().toIso8601String().substring(11, 23);
    final levelStr = logLevel.name.toUpperCase().padRight(5);
    final formattedMessage = '$timestamp [$levelStr] [$tag] $message';

    if (handler != null) {
      handler!(logLevel, tag, message);
    } else {
      // ignore: avoid_print
      print(formattedMessage);
    }
  }

  /// 检查是否应该记录日志
  static bool _shouldLog(BleLogLevel logLevel) {
    if (!enabled) return false;
    return logLevel.index >= level.index;
  }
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
