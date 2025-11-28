import 'dart:async';

import 'package:alloop_blue/src/utils/ble_logger.dart';

/// 流管理器（泛型）
///
/// 管理设备级别的数据流，提供：
/// - 自动创建和销毁流控制器
/// - 订阅管理（支持多个订阅）
/// - 设备级资源清理
/// - 全局资源释放
///
/// ## 核心特性
///
/// 1. **泛型支持**: 可管理任意类型的数据流（DeviceStatus、EventStatus、PPG 数据等）
/// 2. **多设备管理**: 每个设备独立的流控制器和订阅列表
/// 3. **懒加载**: 首次获取流时才创建控制器
/// 4. **自动清理**: 支持单设备清理和全局清理
/// 5. **广播流**: 使用 broadcast 流，支持多个监听器
///
/// ## 使用示例
///
/// ### 示例 1: 单一数据流管理
///
/// ```dart
/// class DeviceStatusManager {
///   late final StreamManager<DeviceStatus> _statusStreamManager;
///
///   DeviceStatusManager() {
///     _statusStreamManager = StreamManager<DeviceStatus>('DeviceStatus');
///   }
///
///   Stream<DeviceStatus> getDeviceStatusStream(String deviceId) {
///     return _statusStreamManager.getStream(
///       deviceId,
///       onFirstSubscribe: (deviceId) {
///         // 首次订阅时的初始化逻辑
///         _subscribeToDeviceStatus(deviceId);
///       },
///     );
///   }
///
///   void _subscribeToDeviceStatus(String deviceId) {
///     final subscription = _protocolHandler
///         .listenToCommandType(deviceId, AlloopCommand.deviceStatusSync)
///         .listen((response) {
///           final status = DeviceStatus.fromBytes(response.content);
///           _statusStreamManager.add(deviceId, status);
///         });
///
///     _statusStreamManager.addSubscription(deviceId, subscription);
///   }
///
///   Future<void> dispose() async {
///     await _statusStreamManager.dispose();
///   }
/// }
/// ```
///
/// ### 示例 2: 多数据流管理
///
/// ```dart
/// class RealtimeDataManager {
///   late final StreamManager<PpgData> _ppgStreamManager;
///   late final StreamManager<AccData> _accStreamManager;
///
///   RealtimeDataManager() {
///     _ppgStreamManager = StreamManager<PpgData>('PPG');
///     _accStreamManager = StreamManager<AccData>('ACC');
///   }
///
///   Stream<PpgData> getPpgDataStream(String deviceId) {
///     return _ppgStreamManager.getStream(deviceId);
///   }
///
///   Stream<AccData> getAccDataStream(String deviceId) {
///     return _accStreamManager.getStream(deviceId);
///   }
///
///   Future<void> dispose() async {
///     await _ppgStreamManager.dispose();
///     await _accStreamManager.dispose();
///   }
/// }
/// ```
class StreamManager<T> {
  /// 日志标签（用于区分不同的流管理器）
  final String _tag;

  /// 设备流控制器映射 (deviceId -> `StreamController<T>`)
  final Map<String, StreamController<T>> _controllers = {};

  /// 订阅管理映射 (deviceId -> `List<StreamSubscription>`)
  final Map<String, List<StreamSubscription>> _subscriptions = {};

  /// 构造函数
  ///
  /// [tag] 日志标签，用于标识流类型（如 "DeviceStatus", "PPG" 等）
  StreamManager(this._tag);

  // ==================== 流管理 ====================

  /// 获取设备的数据流
  ///
  /// 如果流尚未创建，则自动创建；如果是首次订阅，则调用初始化回调。
  ///
  /// [deviceId] 设备 ID
  /// [onFirstSubscribe] 首次订阅时的初始化回调（可选）
  ///
  /// 返回 `Stream<T>`，可被多次订阅（广播流）
  ///
  /// 使用示例：
  /// ```dart
  /// final stream = streamManager.getStream(
  ///   deviceId,
  ///   onFirstSubscribe: (deviceId) {
  ///     // 订阅蓝牙通知
  ///     final subscription = protocolHandler
  ///         .listenToCommandType(deviceId, commandType)
  ///         .listen((data) {
  ///           streamManager.add(deviceId, parseData(data));
  ///         });
  ///     streamManager.addSubscription(deviceId, subscription);
  ///   },
  /// );
  /// ```
  Stream<T> getStream(
    String deviceId, {
    void Function(String deviceId)? onFirstSubscribe,
  }) {
    // 如果流控制器不存在，则创建并调用初始化回调
    if (!_controllers.containsKey(deviceId)) {
      _initStream(deviceId);
      onFirstSubscribe?.call(deviceId);
    }

    return _controllers[deviceId]!.stream;
  }

  /// 初始化流控制器
  ///
  /// 创建设备的广播流控制器
  void _initStream(String deviceId) {
    final controller = StreamController<T>.broadcast();
    _controllers[deviceId] = controller;
    _log('Stream initialized for device: $deviceId');
  }

  // ==================== 数据发送 ====================

  /// 发送数据到流
  ///
  /// 如果设备的流控制器不存在，则忽略此操作。
  ///
  /// [deviceId] 设备 ID
  /// [data] 要发送的数据
  ///
  /// 使用示例：
  /// ```dart
  /// streamManager.add(deviceId, DeviceStatus(...));
  /// ```
  void add(String deviceId, T data) {
    _controllers[deviceId]?.add(data);
  }

  /// 发送错误到流
  ///
  /// 如果设备的流控制器不存在，则忽略此操作。
  ///
  /// [deviceId] 设备 ID
  /// [error] 错误对象
  /// [stackTrace] 堆栈跟踪（可选）
  ///
  /// 使用示例：
  /// ```dart
  /// streamManager.addError(deviceId, AlloopProtocolException('Parse error'));
  /// ```
  void addError(String deviceId, Object error, [StackTrace? stackTrace]) {
    _controllers[deviceId]?.addError(error, stackTrace);
  }

  // ==================== 订阅管理 ====================

  /// 添加订阅
  ///
  /// 将订阅添加到设备的订阅列表，以便后续统一取消。
  ///
  /// [deviceId] 设备 ID
  /// [subscription] 订阅对象
  ///
  /// 使用示例：
  /// ```dart
  /// final subscription = protocolHandler
  ///     .listenToCommandType(deviceId, commandType)
  ///     .listen((data) { ... });
  ///
  /// streamManager.addSubscription(deviceId, subscription);
  /// ```
  void addSubscription(String deviceId, StreamSubscription subscription) {
    _subscriptions.putIfAbsent(deviceId, () => []).add(subscription);
  }

  // ==================== 设备清理 ====================

  /// 清除设备的流和订阅
  ///
  /// 当设备断开连接时，应调用此方法释放资源。
  ///
  /// 操作包括：
  /// 1. 取消所有相关订阅
  /// 2. 关闭流控制器
  /// 3. 从映射中移除设备
  ///
  /// [deviceId] 设备 ID
  ///
  /// 使用示例：
  /// ```dart
  /// // 设备断开连接时
  /// await streamManager.clearDevice(deviceId);
  /// ```
  Future<void> clearDevice(String deviceId) async {
    _log('Clearing device: $deviceId');

    // 取消所有订阅
    if (_subscriptions.containsKey(deviceId)) {
      for (final subscription in _subscriptions[deviceId]!) {
        await subscription.cancel();
      }
      _subscriptions.remove(deviceId);
    }

    // 关闭流控制器
    await _controllers[deviceId]?.close();
    _controllers.remove(deviceId);
  }

  // ==================== 全局清理 ====================

  /// 释放所有资源
  ///
  /// 管理器销毁时调用此方法，清理所有设备的资源。
  ///
  /// 操作包括：
  /// 1. 取消所有订阅
  /// 2. 关闭所有流控制器
  /// 3. 清空所有映射
  ///
  /// 使用示例：
  /// ```dart
  /// @override
  /// Future<void> dispose() async {
  ///   await _statusStreamManager.dispose();
  ///   await _eventStreamManager.dispose();
  /// }
  /// ```
  Future<void> dispose() async {
    _log('Disposing StreamManager');

    // 取消所有订阅
    for (final subscriptionList in _subscriptions.values) {
      for (final subscription in subscriptionList) {
        await subscription.cancel();
      }
    }
    _subscriptions.clear();

    // 关闭所有流控制器
    for (final controller in _controllers.values) {
      await controller.close();
    }
    _controllers.clear();
  }

  // ==================== 状态查询 ====================

  /// 检查设备是否有活跃的流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回 true 表示设备有活跃的流，false 表示没有
  bool hasStream(String deviceId) {
    return _controllers.containsKey(deviceId);
  }

  /// 获取当前管理的设备数量
  int get deviceCount => _controllers.length;

  // ==================== 日志 ====================

  void _log(String message) {
    BleLogger.i('StreamManager<$_tag>', message);
  }
}
