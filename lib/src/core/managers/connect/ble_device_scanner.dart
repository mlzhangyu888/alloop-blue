import 'dart:async';

import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/models/config/config.dart';

/// 蓝牙设备扫描管理器
///
/// 职责：
/// - 启动/停止扫描
/// - 扫描结果过滤（按服务UUID、RSSI、设备名称）
/// - 设备去重
/// - 扫描结果流管理
/// - 扫描超时处理
class BleDeviceScanner {
  final BleAdapter _adapter;

  /// 扫描结果流控制器
  final _scanResultController = StreamController<BleDevice>.broadcast();

  /// 已扫描设备列表流控制器
  final _scannedDevicesController =
      StreamController<List<BleDevice>>.broadcast();

  /// 扫描订阅
  StreamSubscription<BleDevice>? _scanSubscription;

  /// 已扫描的设备（用于去重）
  final Map<String, BleDevice> _scannedDevices = {};

  /// 是否正在扫描
  bool _isScanning = false;

  /// 扫描配置
  BleScanConfig? _currentConfig;

  BleDeviceScanner(this._adapter);

  // ==================== 扫描控制 ====================

  /// 开始扫描
  ///
  /// [config] 扫描配置
  Future<void> startScan([BleScanConfig? config]) async {
    if (_isScanning) {
      await stopScan();
    }

    _currentConfig = config;
    _scannedDevices.clear();
    _isScanning = true;

    // 监听扫描结果
    _scanSubscription = _adapter.scanResultStream.listen((device) {
      // 1. 过滤设备名称（不区分大小写，支持部分匹配）
      if (_currentConfig?.deviceNameFilter != null &&
          _currentConfig!.deviceNameFilter!.isNotEmpty) {
        final filterLower = _currentConfig!.deviceNameFilter!.toLowerCase();
        final deviceNameLower = device.name.toLowerCase();
        if (!deviceNameLower.contains(filterLower)) {
          return; // 设备名称不匹配，过滤掉
        }
      }

      // 2. 过滤 RSSI
      if (_currentConfig?.rssiThreshold != null &&
          device.rssi < _currentConfig!.rssiThreshold!) {
        return; // RSSI 太弱，过滤掉
      }

      // 3. 设备去重
      if (_scannedDevices.containsKey(device.id)) {
        // 更新设备信息（RSSI 可能变化）
        _scannedDevices[device.id] = device;
      } else {
        // 新设备
        _scannedDevices[device.id] = device;
        _scanResultController.add(device);
      }

      // 4. 广播已扫描设备列表
      _scannedDevicesController.add(_scannedDevices.values.toList());
    });

    // 启动适配器扫描
    // 注意: 如果使用 deviceNameFilter，则不使用 serviceUuids 过滤
    // 因为设备名称过滤更可靠（设备名称通常包含在广播中）
    await _adapter.startScan(
      serviceUuids: config?.deviceNameFilter != null ? null : config?.serviceUuids,
      timeout: config?.timeout,
    );
  }

  /// 停止扫描
  Future<void> stopScan() async {
    await _adapter.stopScan();
    await _scanSubscription?.cancel();
    _scanSubscription = null;
    _isScanning = false;
  }

  // ==================== 扫描结果 ====================

  /// 设备发现流（每发现一个新设备触发一次）
  Stream<BleDevice> get deviceDiscoveredStream => _scanResultController.stream;

  /// 已扫描设备列表流（累积的设备列表）
  Stream<List<BleDevice>> get scannedDevicesStream =>
      _scannedDevicesController.stream;

  /// 扫描状态流（监听扫描状态变化）
  ///
  /// 当扫描开始、超时停止、手动停止或异常停止时触发
  /// - true: 正在扫描
  /// - false: 已停止
  Stream<bool> get isScanningStream => _adapter.isScanningStream;

  /// 当前已扫描的设备列表
  List<BleDevice> get scannedDevices => _scannedDevices.values.toList();

  /// 是否正在扫描（同步获取）
  bool get isScanning => _isScanning;

  // ==================== 设备查找 ====================

  /// 根据设备 ID 获取设备
  BleDevice? getDeviceById(String deviceId) {
    return _scannedDevices[deviceId];
  }

  /// 根据设备名称过滤设备
  List<BleDevice> filterByName(String name) {
    return _scannedDevices.values
        .where(
          (device) => device.name.toLowerCase().contains(name.toLowerCase()),
        )
        .toList();
  }

  /// 根据 RSSI 范围过滤设备
  List<BleDevice> filterByRssi(int minRssi, int maxRssi) {
    return _scannedDevices.values
        .where((device) => device.rssi >= minRssi && device.rssi <= maxRssi)
        .toList();
  }

  // ==================== 资源释放 ====================

  Future<void> dispose() async {
    await stopScan();
    await _scanResultController.close();
    await _scannedDevicesController.close();
    _scannedDevices.clear();
  }
}
