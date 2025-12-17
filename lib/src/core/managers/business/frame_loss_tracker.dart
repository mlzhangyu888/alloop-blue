import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue/src/core/managers/business/base/stream_manager.dart';

/// 丢帧信息
class FrameLossInfo {
  final int packCount;
  final int frameTotal;
  final Set<int> receivedFrames;
  final Set<int> expectedFrames;
  final DateTime firstFrameTime;
  final Duration timeout;

  FrameLossInfo({
    required this.packCount,
    required this.frameTotal,
    required this.receivedFrames,
    required this.expectedFrames,
    required this.firstFrameTime,
    this.timeout = const Duration(seconds: 5),
  });

  /// 是否有丢帧
  bool get hasLoss => expectedFrames.difference(receivedFrames).isNotEmpty;

  /// 丢失的帧列表
  List<int> get lostFrames {
    final lost = expectedFrames.difference(receivedFrames).toList();
    lost.sort();
    return lost;
  }

  /// 丢帧率
  double get lossRate {
    if (frameTotal == 0) return 0.0;
    return lostFrames.length / frameTotal;
  }

  /// 接收帧数
  int get receivedCount => receivedFrames.length;

  /// 是否超时
  bool get isTimeout => DateTime.now().difference(firstFrameTime) > timeout;

  /// 丢帧统计
  Map<String, dynamic> get statistics => {
    'packCount': packCount,
    'frameTotal': frameTotal,
    'receivedCount': receivedCount,
    'lostCount': lostFrames.length,
    'lossRate': lossRate,
    'lostFrames': lostFrames,
    'hasLoss': hasLoss,
    'isTimeout': isTimeout,
    'duration': DateTime.now().difference(firstFrameTime).inMilliseconds,
  };
}

/// 丢帧事件
class FrameLossEvent {
  final String deviceId;
  final int dataType; // 0x12=PPG, 0x13=ACC, 0x14=Gyro, 0x18=SFLP
  final int packCount;
  final int frameTotal;
  final List<int> lostFrames;
  final double lossRate;
  final DateTime timestamp;
  final Map<String, dynamic> statistics;

  FrameLossEvent({
    required this.deviceId,
    required this.dataType,
    required this.packCount,
    required this.frameTotal,
    required this.lostFrames,
    required this.lossRate,
    required this.statistics,
  }) : timestamp = DateTime.now();

  /// 数据类型名称
  String get dataTypeName {
    switch (dataType) {
      case 0x12:
        return 'PPG';
      case 0x13:
        return 'ACC';
      case 0x14:
        return 'Gyro';
      case 0x18:
        return 'SFLP';
      default:
        return 'Unknown';
    }
  }

  @override
  String toString() {
    return 'FrameLossEvent(deviceId=$deviceId, type=$dataTypeName, packCount=$packCount, '
        'lostFrames=${lostFrames.length}, lossRate=${(lossRate * 100).toStringAsFixed(1)}%)';
  }
}

/// 丢帧统计信息
class FrameLossStatistics {
  final String deviceId;
  final int totalPackets;
  final int lostPackets;
  final double lossRate;
  final Map<int, int> lossByDataType; // dataType -> lostCount
  final Duration averageLossInterval;
  final DateTime lastUpdateTime;

  FrameLossStatistics({
    required this.deviceId,
    required this.totalPackets,
    required this.lostPackets,
    required this.lossRate,
    required this.lossByDataType,
    required this.averageLossInterval,
    required this.lastUpdateTime,
  });

  @override
  String toString() {
    return 'FrameLossStatistics(deviceId=$deviceId, totalPackets=$totalPackets, '
        'lossRate=${(lossRate * 100).toStringAsFixed(2)}%)';
  }
}

/// 丢帧跟踪器
///
/// 根据PackCount连续性检测丢帧，符合协议要求
class FrameLossTracker {
  final StreamManager<FrameLossEvent> _lossStreamManager;

  // 每个设备的丢帧状态：deviceId -> packCount -> FrameLossInfo
  final Map<String, Map<int, FrameLossInfo>> _deviceFrameLoss = {};

  // 上次接收的PackCount：deviceId -> dataType -> lastPackCount
  final Map<String, Map<int, int>> _lastPackCount = {};

  // 统计信息：deviceId -> FrameLossStatistics
  final Map<String, FrameLossStatistics> _statistics = {};

  // 配置
  final Duration _timeout;
  final double _lossRateWarningThreshold;

  final String _tag = 'FrameLossTracker';

  FrameLossTracker({
    Duration timeout = const Duration(seconds: 5),
    double lossRateWarningThreshold = 0.1,
  }) : _timeout = timeout,
       _lossRateWarningThreshold = lossRateWarningThreshold,
       _lossStreamManager = StreamManager<FrameLossEvent>('FrameLossEvent');

  /// 获取丢帧事件流
  Stream<FrameLossEvent> getLossStream(String deviceId) {
    return _lossStreamManager.getStream(deviceId);
  }

  /// 记录接收到的帧
  void recordReceivedFrame(
    String deviceId,
    int dataType,
    int packCount,
    int frameSeq,
    int frameTotal,
  ) {
    // 检测连续性丢帧
    _checkContinuityLoss(deviceId, dataType, packCount);

    // 更新当前包的跟踪状态
    _updateCurrentPackTracking(
      deviceId,
      dataType,
      packCount,
      frameSeq,
      frameTotal,
    );

    // 检查超时的包
    _checkTimeoutPacks(deviceId, dataType);

    // 更新统计信息
    _updateStatistics(deviceId);
  }

  /// 检测连续性丢帧
  void _checkContinuityLoss(
    String deviceId,
    int dataType,
    int currentPackCount,
  ) {
    final lastCounts = _lastPackCount[deviceId] ?? {};
    final lastPackCount = lastCounts[dataType];

    if (lastPackCount != null && currentPackCount > lastPackCount + 1) {
      // 发现连续性丢帧：从 lastPackCount+1 到 currentPackCount-1
      final lostPackets = List<int>.generate(
        currentPackCount - lastPackCount - 1,
        (index) => lastPackCount + 1 + index,
      );

      BleLogger.i(
        _tag,
        'Frame loss detected: deviceId=$deviceId, dataType=0x${dataType.toRadixString(16)}, '
        'last=$lastPackCount, current=$currentPackCount, lost=$lostPackets',
      );

      // 创建丢帧事件
      final lossEvent = FrameLossEvent(
        deviceId: deviceId,
        dataType: dataType,
        packCount: currentPackCount,
        frameTotal: 0,
        // 连续性丢帧时frameTotal未知
        lostFrames: lostPackets,
        lossRate: lostPackets.length / (currentPackCount - lastPackCount),
        statistics: {
          'lossType': 'continuity',
          'lastReceived': lastPackCount,
          'currentReceived': currentPackCount,
          'lostPackets': lostPackets,
        },
      );

      _lossStreamManager.add(deviceId, lossEvent);
    }

    // 更新上次接收的PackCount
    lastCounts[dataType] = currentPackCount;
    _lastPackCount[deviceId] = lastCounts;
  }

  /// 更新当前包的跟踪状态
  void _updateCurrentPackTracking(
    String deviceId,
    int dataType,
    int packCount,
    int frameSeq,
    int frameTotal,
  ) {
    final deviceLoss = _deviceFrameLoss[deviceId] ?? {};
    var lossInfo = deviceLoss[packCount];

    if (lossInfo == null) {
      // 创建新的丢帧跟踪信息
      // 防止 frameTotal 为 0 时导致 generate 报错
      if (frameTotal == 0) {
        BleLogger.i(
          _tag,
          'Warning: frameTotal is 0 for dataType=0x${dataType.toRadixString(16)}, packCount=$packCount, frameSeq=$frameSeq',
        );
      }

      final expectedFrames = frameTotal > 0
          ? Set<int>.from(List<int>.generate(frameTotal, (index) => index))
          : <int>{};

      lossInfo = FrameLossInfo(
        packCount: packCount,
        frameTotal: frameTotal,
        receivedFrames: <int>{},
        expectedFrames: expectedFrames,
        firstFrameTime: DateTime.now(),
        timeout: _timeout,
      );
      deviceLoss[packCount] = lossInfo;
      _deviceFrameLoss[deviceId] = deviceLoss;
    }

    // 记录接收到的帧
    lossInfo.receivedFrames.add(frameSeq);

    // 检查是否完成接收
    if (lossInfo.receivedFrames.length == frameTotal || lossInfo.isTimeout) {
      _checkPackCompletion(deviceId, dataType, lossInfo);
    }
  }

  /// 检查包是否完成接收
  void _checkPackCompletion(
    String deviceId,
    int dataType,
    FrameLossInfo lossInfo,
  ) {
    if (lossInfo.hasLoss) {
      // 创建丢帧事件
      final lossEvent = FrameLossEvent(
        deviceId: deviceId,
        dataType: dataType,
        packCount: lossInfo.packCount,
        frameTotal: lossInfo.frameTotal,
        lostFrames: lossInfo.lostFrames,
        lossRate: lossInfo.lossRate,
        statistics: lossInfo.statistics,
      );

      _lossStreamManager.add(deviceId, lossEvent);

      // 记录警告
      if (lossInfo.lossRate > _lossRateWarningThreshold) {
        BleLogger.i(
          _tag,
          'High frame loss rate warning: ${(lossInfo.lossRate * 100).toStringAsFixed(1)}% '
          'for packCount=${lossInfo.packCount}, deviceId=$deviceId',
        );
      }
    }

    // 清理已完成的包跟踪
    _clearPackCount(deviceId, lossInfo.packCount);
  }

  /// 检查超时的包
  void _checkTimeoutPacks(String deviceId, int dataType) {
    final deviceLoss = _deviceFrameLoss[deviceId] ?? {};
    final now = DateTime.now();

    final timeoutPacks = <int>[];
    for (final entry in deviceLoss.entries) {
      if (entry.value.isTimeout) {
        timeoutPacks.add(entry.key);
      }
    }

    for (final packCount in timeoutPacks) {
      final lossInfo = deviceLoss[packCount]!;
      if (lossInfo.hasLoss) {
        // 创建超时丢帧事件
        final lossEvent = FrameLossEvent(
          deviceId: deviceId,
          dataType: dataType,
          packCount: lossInfo.packCount,
          frameTotal: lossInfo.frameTotal,
          lostFrames: lossInfo.lostFrames,
          lossRate: lossInfo.lossRate,
          statistics: {
            ...lossInfo.statistics,
            'timeout': true,
            'duration': now.difference(lossInfo.firstFrameTime).inMilliseconds,
          },
        );

        _lossStreamManager.add(deviceId, lossEvent);
      }

      // 清理超时的包
      _clearPackCount(deviceId, packCount);
    }
  }

  /// 清理指定包的跟踪信息
  void _clearPackCount(String deviceId, int packCount) {
    final deviceLoss = _deviceFrameLoss[deviceId];
    if (deviceLoss != null) {
      deviceLoss.remove(packCount);
      if (deviceLoss.isEmpty) {
        _deviceFrameLoss.remove(deviceId);
      }
    }
  }

  /// 获取丢帧统计信息
  FrameLossStatistics? getFrameLossStatistics(String deviceId) {
    return _statistics[deviceId];
  }

  /// 更新统计信息
  void _updateStatistics(String deviceId) {
    final deviceLoss = _deviceFrameLoss[deviceId] ?? {};
    var totalPackets = 0;
    var totalLostPackets = 0;
    final lossByDataType = <int, int>{};
    var lastLossTime = DateTime.now();

    // 计算统计数据
    for (final lossInfo in deviceLoss.values) {
      totalPackets++;
      if (lossInfo.hasLoss) {
        totalLostPackets++;
      }
    }

    final lossRate = totalPackets > 0 ? totalLostPackets / totalPackets : 0.0;

    _statistics[deviceId] = FrameLossStatistics(
      deviceId: deviceId,
      totalPackets: totalPackets,
      lostPackets: totalLostPackets,
      lossRate: lossRate,
      lossByDataType: lossByDataType,
      averageLossInterval: Duration.zero,
      // 需要更复杂的计算
      lastUpdateTime: lastLossTime,
    );
  }

  /// 清理设备的所有跟踪信息
  void clearDevice(String deviceId) {
    _deviceFrameLoss.remove(deviceId);
    _lastPackCount.remove(deviceId);
    _statistics.remove(deviceId);
    _lossStreamManager.clearDevice(deviceId);
  }

  /// 获取所有设备的丢帧统计
  Map<String, FrameLossStatistics> getAllStatistics() {
    return Map.from(_statistics);
  }

  /// 释放资源
  void dispose() {
    _lossStreamManager.dispose();
    _deviceFrameLoss.clear();
    _lastPackCount.clear();
    _statistics.clear();
  }
}
