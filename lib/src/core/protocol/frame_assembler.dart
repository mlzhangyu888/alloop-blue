import 'dart:async';
import 'dart:ui';

/// 分帧数据重组器
///
/// 用于处理需要分帧传输的大数据包（如 PPG、ACC、Gyro、Quaternion），
/// 将多个帧重组为完整的数据包。
///
/// **功能特性**：
/// - 支持乱序帧接收（按 frameSeq 组装）
/// - 超时机制（默认 5 秒）
/// - 帧序校验（检查 frameSeq < frameTotal）
/// - 完整性检查（所有帧接收完成）
///
/// **使用示例**：
/// ```dart
/// final assembler = FrameAssembler(
///   packCount: 1,
///   frameTotal: 3,
///   timeout: Duration(seconds: 5),
///   onTimeout: () => print('Frame timeout'),
/// );
///
/// assembler.addFrame(0, [1, 2, 3]);
/// assembler.addFrame(1, [4, 5, 6]);
/// assembler.addFrame(2, [7, 8, 9]);
///
/// if (assembler.isComplete) {
///   final fullData = assembler.reassemble(); // [1, 2, 3, 4, 5, 6, 7, 8, 9]
/// }
/// ```
class FrameAssembler {
  /// 数据包序号（唯一标识一个分帧数据包）
  final int packCount;

  /// 总帧数
  final int frameTotal;

  /// 超时时长
  final Duration timeout;

  /// 超时回调
  final VoidCallback onTimeout;

  /// 已接收的帧数据（frameSeq -> frameData）
  final Map<int, List<int>> _frames = {};

  /// 超时定时器
  Timer? _timeoutTimer;

  /// 是否已释放
  bool _disposed = false;

  FrameAssembler({
    required this.packCount,
    required this.frameTotal,
    required this.timeout,
    required this.onTimeout,
  }) {
    if (frameTotal <= 0) {
      throw ArgumentError('frameTotal must be positive: $frameTotal');
    }
    _startTimeout();
  }

  /// 添加一帧数据
  ///
  /// [frameSeq] 帧序号（0 ~ frameTotal-1）
  /// [frameData] 帧数据内容
  ///
  /// **异常**：
  /// - `ArgumentError`: frameSeq 超出范围
  /// - `StateError`: assembler 已释放
  void addFrame(int frameSeq, List<int> frameData) {
    if (_disposed) {
      throw StateError('FrameAssembler has been disposed');
    }

    if (frameSeq < 0 || frameSeq >= frameTotal) {
      throw ArgumentError(
        'Invalid frameSeq: $frameSeq (expected 0-${frameTotal - 1})',
      );
    }

    // 记录帧数据（允许覆盖，处理重复帧）
    _frames[frameSeq] = frameData;

    // 重置超时定时器
    _resetTimeout();
  }

  /// 是否接收完整（所有帧都已接收）
  bool get isComplete => _frames.length == frameTotal && !_disposed;

  /// 获取已接收的帧数
  int get receivedFrames => _frames.length;

  /// 重组完整数据
  ///
  /// 将所有帧按序拼接为完整的字节数组。
  ///
  /// **异常**：
  /// - `StateError`: 未接收完整或已释放
  List<int> reassemble() {
    if (!isComplete) {
      throw StateError('Not all frames received: $receivedFrames/$frameTotal');
    }

    // 取消超时定时器
    _cancelTimeout();

    // 按序拼接所有帧
    final buffer = <int>[];
    for (int i = 0; i < frameTotal; i++) {
      final frameData = _frames[i];
      if (frameData == null) {
        throw StateError('Missing frame: $i');
      }
      buffer.addAll(frameData);
    }

    return buffer;
  }

  /// 启动超时定时器
  void _startTimeout() {
    _timeoutTimer = Timer(timeout, () {
      if (!_disposed) {
        onTimeout();
      }
    });
  }

  /// 重置超时定时器
  void _resetTimeout() {
    _cancelTimeout();
    if (!_disposed) {
      _startTimeout();
    }
  }

  /// 取消超时定时器
  void _cancelTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
  }

  /// 释放资源
  void dispose() {
    if (_disposed) return;

    _cancelTimeout();
    _frames.clear();
    _disposed = true;
  }

  @override
  String toString() {
    return 'FrameAssembler('
        'packCount=$packCount, received=$receivedFrames/$frameTotal, '
        'isComplete=$isComplete)';
  }
}
