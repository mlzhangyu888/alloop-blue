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