import 'dart:async';

import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';

/// 蓝牙状态管理器
///
/// 职责：
/// - 监听蓝牙适配器状态
/// - 状态流转换和广播
/// - 蓝牙可用性检查
class BleStateManager {
  final BleAdapter _adapter;

  /// 蓝牙状态流控制器
  final _stateController = StreamController<BleAdapterState>.broadcast();

  /// 状态订阅
  StreamSubscription<BleAdapterState>? _stateSubscription;

  /// 当前状态
  BleAdapterState _currentState = BleAdapterState.unknown;

  BleStateManager(this._adapter) {
    _init();
  }

  /// 初始化状态监听
  void _init() {
    _stateSubscription = _adapter.adapterStateStream.listen((state) {
      _currentState = state;
      _stateController.add(state);
    });
  }

  /// 蓝牙状态流
  Stream<BleAdapterState> get stateStream => _stateController.stream;

  /// 当前蓝牙状态
  BleAdapterState get currentState => _currentState;

  /// 蓝牙是否可用
  Future<bool> get isAvailable => _adapter.isAvailable;

  /// 蓝牙是否已开启
  bool get isBluetoothOn => _currentState == BleAdapterState.on;

  /// 释放资源
  Future<void> dispose() async {
    await _stateSubscription?.cancel();
    await _stateController.close();
  }
}
