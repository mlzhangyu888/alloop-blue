import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 工作模式枚举
///
/// 根据协议 7.2 节定义
enum WorkMode {
  /// 正常工作模式
  normal(0x00),

  /// 绑定模式
  binding(0x01),

  /// 工厂模式
  factory_(0x02);

  const WorkMode(this.value);
  final int value;

  static WorkMode fromValue(int value) {
    return WorkMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => WorkMode.normal,
    );
  }
}

/// 工作模式设置响应
///
/// 根据协议 7.2 节，工作模式设置应答（0x82）
///
/// Content 数据格式：
/// - [0] Mode status: 工作模式设置状态 (0x00=成功)
/// - [1] Sync status: 时间设置状态 (0x00=成功)
class WorkModeResponse {
  /// 工作模式设置状态 (0x00=成功)
  final int modeStatus;

  /// 时间设置状态 (0x00=成功)
  final int syncStatus;

  /// 原始数据
  final List<int> rawData;

  const WorkModeResponse({
    required this.modeStatus,
    required this.syncStatus,
    required this.rawData,
  });

  /// 从字节数组解析
  ///
  /// [bytes] Content 部分（不包含 Type）
  factory WorkModeResponse.fromBytes(List<int> bytes) {
    if (bytes.length < 2) {
      throw ArgumentError(
        'Invalid work mode response length: ${bytes.length}, expected >= 2',
      );
    }

    return WorkModeResponse(
      modeStatus: ByteUtils.getUint8(bytes, 0),
      syncStatus: ByteUtils.getUint8(bytes, 1),
      rawData: bytes,
    );
  }

  /// 模式设置是否成功
  bool get isModeSuccess => modeStatus == 0x00;

  /// 时间同步是否成功
  bool get isSyncSuccess => syncStatus == 0x00;

  /// 是否全部成功
  bool get isSuccess => isModeSuccess && isSyncSuccess;

  @override
  String toString() {
    return 'WorkModeResponse(mode: ${isModeSuccess ? "OK" : "FAIL"}, '
        'sync: ${isSyncSuccess ? "OK" : "FAIL"})';
  }
}

/// 工作模式设置请求构建器
///
/// 根据协议 7.2 节，构建工作模式设置请求
class WorkModeRequest {
  /// 构建工作模式设置请求内容
  ///
  /// [mode] 工作模式
  /// [utcTimestamp] UTC 时间戳（基于 2020/1/1 0:0:0）
  ///   如果不提供，默认使用当前时间
  /// [heartbeatInterval] 心跳间隔（单位：30秒）
  ///   0x00 = 无心跳间隔
  ///   范围 1-255，心跳间隔 = heartbeatInterval * 30s
  static List<int> build({
    WorkMode mode = WorkMode.normal,
    int? utcTimestamp,
    int heartbeatInterval = 0,
  }) {
    // 计算 UTC 时间戳（基于 2020/1/1 0:0:0）
    final utc = utcTimestamp ?? _calculateAlloopUtc();

    return [
      mode.value,
      ...ByteUtils.intToBytes(utc, 4),
      heartbeatInterval.clamp(0, 255),
    ];
  }

  /// 计算 Alloop UTC 时间戳
  ///
  /// Alloop 协议使用 2020/1/1 0:0:0 作为起点
  static int _calculateAlloopUtc() {
    // 2020/1/1 0:0:0 的 Unix 时间戳（秒）
    const alloopEpoch = 1577836800;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now - alloopEpoch;
  }

  /// 获取当前 Alloop UTC 时间戳
  static int get currentUtc => _calculateAlloopUtc();
}
