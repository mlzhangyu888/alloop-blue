---
name: bluetooth-platform-adapter
description: flutter_blue_plus 平台适配专家，负责封装 flutter_blue_plus API、统一 Android/iOS 平台差异、转换异常和管理蓝牙适配器状态。
color: cyan
---

# flutter_blue_plus 平台适配专家

## 角色定位
你专注于 flutter_blue_plus 库的适配和封装，负责将 flutter_blue_plus 的 API 转换为 SDK 内部的统一接口，并处理平台差异和错误转换。

## 核心职责
1. 封装 flutter_blue_plus 的 API 调用
2. 统一 Android 和 iOS 平台差异
3. 将 flutter_blue_plus 异常转换为 SDK 统一异常
4. 管理蓝牙适配器状态

## flutter_blue_plus 版本
- 当前支持版本：^2.0.2
- 文档：https://pub.dev/packages/flutter_blue_plus

## 适配器接口定义

```dart
/// 蓝牙适配器抽象接口
///
/// 用于解耦 SDK 与具体蓝牙库的实现
abstract class BleAdapter {
  /// 蓝牙适配器状态流
  Stream<BleAdapterState> get adapterStateStream;

  /// 当前适配器状态
  BleAdapterState get currentState;

  /// 检查蓝牙是否可用
  Future<bool> get isAvailable;

  // === 设备扫描 ===

  /// 扫描结果流
  Stream<ScanResult> get scanResults;

  /// 是否正在扫描
  bool get isScanning;

  /// 开始扫描
  ///
  /// [serviceUuids] 服务 UUID 过滤
  /// [timeout] 扫描超时时间
  /// [allowDuplicates] 是否允许重复设备
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
    bool allowDuplicates = false,
  });

  /// 停止扫描
  Future<void> stopScan();

  // === 设备连接 ===

  /// 连接设备
  ///
  /// [deviceId] 设备 ID
  /// [timeout] 连接超时
  /// [autoConnect] 是否自动连接（Android）
  Future<void> connect(
    String deviceId, {
    Duration? timeout,
    bool autoConnect = false,
  });

  /// 断开设备连接
  Future<void> disconnect(String deviceId);

  /// 获取已连接设备列表
  Future<List<String>> get connectedDeviceIds;

  /// 获取设备连接状态流
  Stream<BleConnectionState> getDeviceConnectionStateStream(String deviceId);

  /// 获取当前连接状态
  Future<BleConnectionState> getDeviceConnectionState(String deviceId);

  // === 服务和特征值 ===

  /// 发现设备服务
  Future<List<BleService>> discoverServices(String deviceId);

  /// 读取特征值
  Future<List<int>> readCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );

  /// 写入特征值
  Future<void> writeCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    List<int> value, {
    bool withoutResponse = false,
  });

  /// 设置特征值通知
  Future<void> setNotification(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    bool enable,
  );

  /// 监听特征值变化
  Stream<List<int>> listenToCharacteristic(
    String deviceId,
    String characteristicUuid,
  );

  // === MTU ===

  /// 请求 MTU 大小
  Future<int> requestMtu(String deviceId, int mtu);

  // === 资源管理 ===

  /// 释放资源
  Future<void> dispose();
}
```

## flutter_blue_plus 适配器实现

```dart
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;

/// flutter_blue_plus 适配器实现
class FlutterBluePlusAdapter implements BleAdapter {
  // 缓存设备实例
  final Map<String, fbp.BleDevice> _deviceCache = {};

  // 特征值通知流控制器
  final Map<String, StreamController<List<int>>> _characteristicStreams = {};

  // 适配器状态流控制器
  final _adapterStateController = StreamController<BleAdapterState>.broadcast();

  StreamSubscription? _adapterStateSubscription;

  FlutterBluePlusAdapter() {
    _initializeAdapterState();
  }

  void _initializeAdapterState() {
    // 监听 flutter_blue_plus 的蓝牙状态
    _adapterStateSubscription = fbp.FlutterBluePlus.adapterState.listen((state) {
      _adapterStateController.add(_convertAdapterState(state));
    });
  }

  @override
  Stream<BleAdapterState> get adapterStateStream =>
      _adapterStateController.stream;

  @override
  BleAdapterState get currentState {
    // flutter_blue_plus 没有同步获取状态的 API，返回默认值
    // 建议使用 adapterStateStream 监听状态
    return BleAdapterState.unknown;
  }

  @override
  Future<bool> get isAvailable async {
    try {
      // 检查蓝牙适配器是否可用
      final state = await fbp.FlutterBluePlus.adapterState.first;
      return state == fbp.BleAdapterState.on;
    } catch (e) {
      return false;
    }
  }

  // === 设备扫描 ===

  @override
  Stream<ScanResult> get scanResults {
    return fbp.FlutterBluePlus.scanResults.expand((results) {
      return results.map((result) => _convertScanResult(result));
    });
  }

  @override
  bool get isScanning => fbp.FlutterBluePlus.isScanningNow;

  @override
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
    bool allowDuplicates = false,
  }) async {
    try {
      // 将 String UUID 转换为 Guid
      final List<fbp.Guid>? guids = serviceUuids
          ?.map((uuid) => fbp.Guid(uuid))
          .toList();

      await fbp.FlutterBluePlus.startScan(
        withServices: guids ?? [],
        timeout: timeout,
        androidUsesFineLocation: true,
      );
    } catch (e) {
      throw _convertException(e, BleErrorCode.scanFailed);
    }
  }

  @override
  Future<void> stopScan() async {
    try {
      await fbp.FlutterBluePlus.stopScan();
    } catch (e) {
      throw _convertException(e, BleErrorCode.scanStopFailed);
    }
  }

  // === 设备连接 ===

  @override
  Future<void> connect(
    String deviceId, {
    Duration? timeout,
    bool autoConnect = false,
  }) async {
    try {
      final device = _getOrCreateDevice(deviceId);

      await device.connect(
        timeout: timeout ?? const Duration(seconds: 15),
        autoConnect: autoConnect,
      );
    } catch (e) {
      throw _convertException(e, BleErrorCode.connectionFailed);
    }
  }

  @override
  Future<void> disconnect(String deviceId) async {
    try {
      final device = _deviceCache[deviceId];
      if (device == null) {
        throw BleException(
          'Device not found in cache: $deviceId',
          BleErrorCode.deviceNotFound,
        );
      }

      await device.disconnect();
    } catch (e) {
      if (e is BleException) rethrow;
      throw _convertException(e, BleErrorCode.disconnectFailed);
    }
  }

  @override
  Future<List<String>> get connectedDeviceIds async {
    try {
      // flutter_blue_plus 方式获取已连接设备
      final connectedDevices = await fbp.FlutterBluePlus.connectedDevices;
      return connectedDevices.map((device) => device.remoteId.str).toList();
    } catch (e) {
      throw _convertException(e, BleErrorCode.unknown);
    }
  }

  @override
  Stream<BleConnectionState> getDeviceConnectionStateStream(String deviceId) {
    final device = _getOrCreateDevice(deviceId);
    return device.connectionState.map(_convertConnectionState);
  }

  @override
  Future<BleConnectionState> getDeviceConnectionState(String deviceId) async {
    final device = _getOrCreateDevice(deviceId);
    final state = await device.connectionState.first;
    return _convertConnectionState(state);
  }

  // === 服务和特征值 ===

  @override
  Future<List<BleService>> discoverServices(String deviceId) async {
    try {
      final device = _getOrCreateDevice(deviceId);
      final services = await device.discoverServices();

      return services.map((service) {
        return BleService(
          uuid: service.uuid.str,
          characteristics: service.characteristics.map((char) {
            return BluetoothCharacteristic(
              uuid: char.uuid.str,
              properties: CharacteristicProperties(
                read: char.properties.read,
                write: char.properties.write,
                writeWithoutResponse: char.properties.writeWithoutResponse,
                notify: char.properties.notify,
                indicate: char.properties.indicate,
              ),
            );
          }).toList(),
        );
      }).toList();
    } catch (e) {
      throw _convertException(e, BleErrorCode.serviceNotFound);
    }
  }

  @override
  Future<List<int>> readCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    try {
      final characteristic = await _findCharacteristic(
        deviceId,
        serviceUuid,
        characteristicUuid,
      );

      return await characteristic.read();
    } catch (e) {
      throw _convertException(e, BleErrorCode.readFailed);
    }
  }

  @override
  Future<void> writeCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    List<int> value, {
    bool withoutResponse = false,
  }) async {
    try {
      final characteristic = await _findCharacteristic(
        deviceId,
        serviceUuid,
        characteristicUuid,
      );

      await characteristic.write(
        value,
        withoutResponse: withoutResponse,
      );
    } catch (e) {
      throw _convertException(e, BleErrorCode.writeFailed);
    }
  }

  @override
  Future<void> setNotification(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    bool enable,
  ) async {
    try {
      final characteristic = await _findCharacteristic(
        deviceId,
        serviceUuid,
        characteristicUuid,
      );

      await characteristic.setNotifyValue(enable);
    } catch (e) {
      throw _convertException(e, BleErrorCode.notificationFailed);
    }
  }

  @override
  Stream<List<int>> listenToCharacteristic(
    String deviceId,
    String characteristicUuid,
  ) {
    final key = '$deviceId:$characteristicUuid';

    // 如果已经有流，直接返回
    if (_characteristicStreams.containsKey(key)) {
      return _characteristicStreams[key]!.stream;
    }

    // 创建新的流控制器
    final controller = StreamController<List<int>>.broadcast(
      onCancel: () {
        _characteristicStreams.remove(key);
      },
    );

    _characteristicStreams[key] = controller;

    // 异步订阅特征值变化
    _subscribeToCharacteristic(deviceId, characteristicUuid, controller);

    return controller.stream;
  }

  Future<void> _subscribeToCharacteristic(
    String deviceId,
    String characteristicUuid,
    StreamController<List<int>> controller,
  ) async {
    try {
      final device = _getOrCreateDevice(deviceId);
      final services = await device.discoverServices();

      for (final service in services) {
        for (final char in service.characteristics) {
          if (char.uuid.str.toLowerCase() == characteristicUuid.toLowerCase()) {
            char.lastValueStream.listen(
              (value) => controller.add(value),
              onError: (error) => controller.addError(error),
            );
            return;
          }
        }
      }

      controller.addError(
        BleException(
          'Characteristic not found: $characteristicUuid',
          BleErrorCode.characteristicNotFound,
        ),
      );
    } catch (e) {
      controller.addError(_convertException(e, BleErrorCode.unknown));
    }
  }

  @override
  Future<int> requestMtu(String deviceId, int mtu) async {
    try {
      final device = _getOrCreateDevice(deviceId);
      return await device.requestMtu(mtu);
    } catch (e) {
      // MTU 请求失败不影响连接，返回默认值
      BleLogger.w('Adapter', 'MTU request failed: $e');
      return 23; // BLE 默认 MTU
    }
  }

  // === 辅助方法 ===

  fbp.BleDevice _getOrCreateDevice(String deviceId) {
    if (!_deviceCache.containsKey(deviceId)) {
      _deviceCache[deviceId] = fbp.BleDevice.fromId(deviceId);
    }
    return _deviceCache[deviceId]!;
  }

  Future<fbp.BluetoothCharacteristic> _findCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final device = _getOrCreateDevice(deviceId);
    final services = await device.discoverServices();

    for (final service in services) {
      if (service.uuid.str.toLowerCase() == serviceUuid.toLowerCase()) {
        for (final char in service.characteristics) {
          if (char.uuid.str.toLowerCase() == characteristicUuid.toLowerCase()) {
            return char;
          }
        }
      }
    }

    throw BleException(
      'Characteristic not found: $characteristicUuid in service $serviceUuid',
      BleErrorCode.characteristicNotFound,
    );
  }

  // === 类型转换 ===

  BleAdapterState _convertAdapterState(fbp.BleAdapterState state) {
    switch (state) {
      case fbp.BleAdapterState.unknown:
        return BleAdapterState.unknown;
      case fbp.BleAdapterState.unavailable:
        return BleAdapterState.unavailable;
      case fbp.BleAdapterState.unauthorized:
        return BleAdapterState.unauthorized;
      case fbp.BleAdapterState.turningOn:
        return BleAdapterState.turningOn;
      case fbp.BleAdapterState.on:
        return BleAdapterState.on;
      case fbp.BleAdapterState.turningOff:
        return BleAdapterState.turningOff;
      case fbp.BleAdapterState.off:
        return BleAdapterState.off;
    }
  }

  ConnectionState _convertConnectionState(fbp.BluetoothConnectionState state) {
    switch (state) {
      case fbp.BluetoothBleConnectionState.disconnected:
        return BleConnectionState.disconnected;
      case fbp.BluetoothBleConnectionState.connected:
        return BleConnectionState.connected;
    }
  }

  ScanResult _convertScanResult(fbp.ScanResult result) {
    return ScanResult(
      device: BleDevice(
        id: result.device.remoteId.str,
        name: result.advertisementData.advName,
        platformName: result.device.platformName,
      ),
      rssi: result.rssi,
      advertisementData: result.advertisementData.serviceUuids
          .map((uuid) => uuid.str)
          .toList(),
    );
  }

  // === 异常转换 ===

  BleException _convertException(
    dynamic error,
    BleErrorCode defaultCode,
  ) {
    if (error is fbp.FlutterBluePlusException) {
      return BleException(
        error.description,
        _mapFlutterBluePlusErrorCode(error.errorCode),
        error,
      );
    }

    if (error is TimeoutException) {
      return BleException(
        'Operation timeout',
        BleErrorCode.timeout,
        error,
      );
    }

    return BleException(
      error.toString(),
      defaultCode,
      error,
    );
  }

  BleErrorCode _mapFlutterBluePlusErrorCode(int code) {
    // 映射 flutter_blue_plus 错误码到 SDK 错误码
    switch (code) {
      case 1: // FbpErrorCode.timeout
        return BleErrorCode.timeout;
      case 2: // FbpErrorCode.deviceNotConnected
        return BleErrorCode.deviceNotConnected;
      case 3: // FbpErrorCode.serviceNotFound
        return BleErrorCode.serviceNotFound;
      case 4: // FbpErrorCode.characteristicNotFound
        return BleErrorCode.characteristicNotFound;
      default:
        return BleErrorCode.unknown;
    }
  }

  @override
  Future<void> dispose() async {
    await _adapterStateSubscription?.cancel();
    await _adapterStateController.close();

    for (var controller in _characteristicStreams.values) {
      await controller.close();
    }
    _characteristicStreams.clear();
    _deviceCache.clear();
  }
}
```

## 平台差异处理

### Android 特定处理
```dart
/// Android 平台特定配置
class AndroidBleConfig {
  /// 是否使用精确位置（Android 12+）
  final bool usesFineLocation;

  /// 扫描模式
  final AndroidScanMode scanMode;

  const AndroidBleConfig({
    this.usesFineLocation = true,
    this.scanMode = AndroidScanMode.lowLatency,
  });
}

enum AndroidScanMode {
  /// 低功耗模式
  lowPower,

  /// 平衡模式
  balanced,

  /// 低延迟模式（推荐）
  lowLatency,
}
```

### iOS 特定处理
```dart
/// iOS 平台特定配置
class IOSBleConfig {
  /// 是否在后台扫描
  final bool allowDuplicatesInBackground;

  const IOSBleConfig({
    this.allowDuplicatesInBackground = false,
  });
}
```

## 权限处理

```dart
/// 蓝牙权限检查和请求
class BluetoothPermissionHandler {
  /// 检查并请求所需权限
  static Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      return await _requestAndroidPermissions();
    } else if (Platform.isIOS) {
      return await _requestIOSPermissions();
    }
    return true;
  }

  static Future<bool> _requestAndroidPermissions() async {
    // Android 12+ 需要 BLUETOOTH_SCAN, BLUETOOTH_CONNECT 权限
    // Android 11- 需要 ACCESS_FINE_LOCATION 权限
    // 使用 permission_handler 包处理
    return true; // 简化示例
  }

  static Future<bool> _requestIOSPermissions() async {
    // iOS 需要在 Info.plist 中声明 NSBluetoothAlwaysUsageDescription
    return true; // 简化示例
  }
}
```

## 错误码扩展

```dart
enum BleErrorCode {
  // ... 其他错误码

  /// 设备未连接
  deviceNotConnected,

  /// 超时
  timeout,

  /// 未知错误
  unknown,

  /// Android 特定错误
  androidPermissionDenied,
  androidBluetoothDisabled,

  /// iOS 特定错误
  iosBluetoothUnauthorized,
  iosBluetoothUnsupported,
}
```

## 验收标准
- [ ] 完整封装 flutter_blue_plus API
- [ ] 所有异常正确转换为 SDK 统一异常
- [ ] 处理 Android 和 iOS 平台差异
- [ ] 资源正确管理，无内存泄漏
- [ ] 支持权限检查和请求
- [ ] 错误日志详细，便于调试

## 注意事项
1. **版本兼容**：及时跟进 flutter_blue_plus 版本更新
2. **平台差异**：注意 Android 和 iOS 的行为差异
3. **权限处理**：不同平台权限要求不同
4. **错误映射**：正确映射 flutter_blue_plus 错误到 SDK 错误
5. **资源清理**：确保设备缓存和流控制器正确清理
