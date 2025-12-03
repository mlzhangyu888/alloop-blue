import 'dart:async';
import 'dart:io';

import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/interfaces/ble_adapter.dart';
import 'package:alloop_blue/src/utils/byte_utils.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// flutter_blue_plus 适配器实现
///
/// 实现 BleAdapter 接口，封装 flutter_blue_plus 的具体调用
class FlutterBluePlusAdapter implements BleAdapter {
  /// 设备缓存 (deviceId -> BluetoothDevice)
  final Map<String, BluetoothDevice> _deviceCache = {};

  /// 扫描结果控制器
  final _scanResultController = StreamController<BleDevice>.broadcast();

  /// 适配器状态控制器
  final _adapterStateController = StreamController<BleAdapterState>.broadcast();

  /// 扫描状态控制器
  final _isScanningController = StreamController<bool>.broadcast();

  /// 当前适配器状态
  BleAdapterState _currentAdapterState = BleAdapterState.unknown;

  /// 是否正在扫描
  bool _isScanning = false;

  /// 扫描订阅
  StreamSubscription? _scanSubscription;

  /// 蓝牙状态订阅
  StreamSubscription<BluetoothAdapterState>? _adapterStateSubscription;

  FlutterBluePlusAdapter() {
    _initAdapterStateListener();
  }

  /// 初始化适配器状态监听
  void _initAdapterStateListener() {
    _adapterStateSubscription = FlutterBluePlus.adapterState.listen((state) {
      _currentAdapterState = _convertAdapterState(state);
      _adapterStateController.add(_currentAdapterState);
    });
  }

  // ==================== 适配器状态 ====================

  @override
  Stream<BleAdapterState> get adapterStateStream =>
      _adapterStateController.stream;

  @override
  BleAdapterState get currentAdapterState => _currentAdapterState;

  @override
  Future<bool> get isAvailable async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      return state == BluetoothAdapterState.on;
    } catch (e) {
      return false;
    }
  }

  // ==================== 设备扫描 ====================

  @override
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
  }) async {
    try {
      // 停止之前的扫描
      if (_isScanning) {
        await stopScan();
      }

      _updateScanningState(true);

      // 监听扫描结果
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (final result in results) {
          final bleDevice = _convertScanResult(result);
          if (bleDevice.name.isNotEmpty) {
            _scanResultController.add(bleDevice);
            // 缓存设备
            _deviceCache[bleDevice.id] = result.device;
          }
        }
      });

      // 开始扫描
      await FlutterBluePlus.startScan(
        withServices: serviceUuids?.map((uuid) => Guid(uuid)).toList() ?? [],
        timeout: timeout,
      );

      // 等待扫描完成
      if (timeout != null) {
        await Future.delayed(timeout);
        await stopScan();
      }
    } on FlutterBluePlusException catch (e) {
      _updateScanningState(false);
      throw _convertException(e);
    } catch (e) {
      _updateScanningState(false);
      throw AlloopBlueException('Failed to start scan: $e', e);
    }
  }

  @override
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
      await _scanSubscription?.cancel();
      _scanSubscription = null;
      _updateScanningState(false);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e);
    }
  }

  @override
  Stream<BleDevice> get scanResultStream => _scanResultController.stream;

  @override
  Stream<bool> get isScanningStream => _isScanningController.stream;

  @override
  bool get isScanning => _isScanning;

  // ==================== 设备连接 ====================

  @override
  Future<void> connect(String deviceId, {Duration? timeout}) async {
    try {
      final device = _getDevice(deviceId);
      await device.connect(
        timeout: timeout ?? const Duration(seconds: 15),
        autoConnect: false,
        license: License.free,
      );
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } on TimeoutException {
      throw BleTimeoutException(
        'Device connection',
        timeout ?? const Duration(seconds: 15),
      );
    } catch (e) {
      throw BleConnectionException('Failed to connect: $e', deviceId, e);
    }
  }

  @override
  Future<void> disconnect(String deviceId) async {
    try {
      final device = _getDevice(deviceId);

      // 使用 queue = false 立即断开连接，跳过队列
      // 使用较小的 androidDelay（1000ms）加快断开速度
      await device.disconnect(queue: false, androidDelay: 1000);

      // 清理设备缓存
      _deviceCache.remove(deviceId);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    }
  }

  @override
  Stream<BleConnectionState> connectionStateStream(String deviceId) {
    final device = _getDevice(deviceId);
    return device.connectionState.map(
      (state) => _convertConnectionState(state),
    );
  }

  @override
  BleConnectionState getConnectionState(String deviceId) {
    final device = _getDevice(deviceId);
    // 使用 isConnected 属性判断连接状态
    if (device.isConnected) {
      return BleConnectionState.connected;
    } else {
      return BleConnectionState.disconnected;
    }
  }

  // ==================== 设备绑定 ====================

  @override
  Future<bool> createBond(String deviceId) async {
    // iOS 不需要手动绑定，系统自动处理
    if (Platform.isIOS) {
      return true;
    }

    // Android 需要手动创建绑定
    try {
      final device = _getDevice(deviceId);

      // 检查是否已经绑定
      final bondState = await device.bondState.first;
      if (bondState == BluetoothBondState.bonded) {
        return true;
      }

      // 创建绑定
      await device.createBond();

      // 等待绑定完成（最多 30 秒）
      final completer = Completer<bool>();
      StreamSubscription? subscription;

      final timeout = Timer(const Duration(seconds: 30), () {
        subscription?.cancel();
        if (!completer.isCompleted) {
          completer.completeError(
            AlloopBlueException('Bond timeout for device: $deviceId'),
          );
        }
      });

      subscription = device.bondState.listen((state) {
        if (state == BluetoothBondState.bonded) {
          timeout.cancel();
          subscription?.cancel();
          if (!completer.isCompleted) {
            completer.complete(true);
          }
        }
      });

      return await completer.future;
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } catch (e) {
      throw AlloopBlueException('Failed to create bond: $e', e);
    }
  }

  @override
  Future<BleBondState> getBondState(String deviceId) async {
    // iOS 始终返回已绑定
    if (Platform.isIOS) {
      return BleBondState.bonded;
    }

    // Android 查询实际绑定状态
    try {
      final device = _getDevice(deviceId);
      final bondState = await device.bondState.first;
      return _convertBondState(bondState);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } catch (e) {
      throw AlloopBlueException('Failed to get bond state: $e', e);
    }
  }

  /// 转换绑定状态
  BleBondState _convertBondState(BluetoothBondState state) {
    switch (state) {
      case BluetoothBondState.none:
        return BleBondState.none;
      case BluetoothBondState.bonding:
        return BleBondState.bonding;
      case BluetoothBondState.bonded:
        return BleBondState.bonded;
    }
  }

  // ==================== 服务发现 ====================

  @override
  Future<List<BleService>> discoverServices(String deviceId) async {
    try {
      final device = _getDevice(deviceId);
      final services = await device.discoverServices();

      return _convertServices(services);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    }
  }

  @override
  List<BleService> getCachedServices(String deviceId) {
    final device = _getDevice(deviceId);
    final services = device.servicesList;
    return _convertServices(services);
  }

  /// 转换服务列表
  List<BleService> _convertServices(List<BluetoothService> services) {
    return services.map((service) {
      final characteristics = service.characteristics.map((char) {
        return BleCharacteristic(
          uuid: char.uuid.toString(),
          properties: BleCharacteristicProperties(
            read: char.properties.read,
            write: char.properties.write,
            writeWithoutResponse: char.properties.writeWithoutResponse,
            notify: char.properties.notify,
            indicate: char.properties.indicate,
          ),
        );
      }).toList();

      return BleService(
        uuid: service.uuid.toString(),
        characteristics: characteristics,
      );
    }).toList();
  }

  // ==================== 特征值操作 ====================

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
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } catch (e) {
      if (e is BleCharacteristicNotFoundException) {
        rethrow;
      }
      throw AlloopBlueException('Failed to read characteristic: $e', e);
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
      await characteristic.write(value, withoutResponse: withoutResponse);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } catch (e) {
      if (e is BleCharacteristicNotFoundException) {
        rethrow;
      }
      throw AlloopBlueException('Failed to write characteristic: $e', e);
    }
  }

  @override
  Stream<List<int>> subscribeToCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) {
    return _findCharacteristic(deviceId, serviceUuid, characteristicUuid)
        .asStream()
        .asyncMap((characteristic) async {
          try {
            await characteristic.setNotifyValue(true);
            return characteristic;
          } on FlutterBluePlusException catch (e) {
            throw _convertException(e, deviceId: deviceId);
          }
        })
        .asyncExpand((characteristic) => characteristic.lastValueStream);
  }

  @override
  Future<void> unsubscribeFromCharacteristic(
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
      await characteristic.setNotifyValue(false);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } catch (e) {
      if (e is BleCharacteristicNotFoundException) {
        rethrow;
      }
      throw AlloopBlueException('Failed to unsubscribe characteristic: $e', e);
    }
  }

  // ==================== MTU 管理 ====================

  @override
  Future<int> requestMtu(String deviceId, int mtu) async {
    try {
      final device = _getDevice(deviceId);
      return await device.requestMtu(mtu);
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    }
  }

  @override
  Future<int> getMtu(String deviceId) async {
    try {
      final device = _getDevice(deviceId);
      return device.mtuNow;
    } catch (e) {
      throw AlloopBlueException('Failed to get MTU: $e', e);
    }
  }

  // ==================== 信号强度 ====================

  @override
  Future<int> readRssi(String deviceId) async {
    try {
      final device = _getDevice(deviceId);
      return await device.readRssi();
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    }
  }

  // ==================== 资源释放 ====================

  @override
  Future<void> dispose() async {
    await stopScan();
    await _scanSubscription?.cancel();
    await _adapterStateSubscription?.cancel();
    await _scanResultController.close();
    await _adapterStateController.close();
    await _isScanningController.close();
    _deviceCache.clear();
  }

  // ==================== 私有辅助方法 ====================

  /// 更新扫描状态并通知监听者
  void _updateScanningState(bool isScanning) {
    if (_isScanning != isScanning) {
      _isScanning = isScanning;
      _isScanningController.add(_isScanning);
    }
  }

  /// 获取设备实例
  BluetoothDevice _getDevice(String deviceId) {
    // 先从缓存获取
    if (_deviceCache.containsKey(deviceId)) {
      return _deviceCache[deviceId]!;
    }

    // 创建新实例并缓存
    final device = BluetoothDevice.fromId(deviceId);
    _deviceCache[deviceId] = device;
    return device;
  }

  /// 查找特征值
  ///
  /// 优先使用缓存的服务列表，如果缓存为空则调用 discoverServices
  Future<BluetoothCharacteristic> _findCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final device = _getDevice(deviceId);

    // 优先使用缓存的服务列表
    var services = device.servicesList;

    // 如果缓存为空，则调用 discoverServices
    if (services.isEmpty) {
      services = await device.discoverServices();
    }

    for (final service in services) {
      // 规范化 UUID 用于比较（统一转换为小写，移除连字符）
      final normalizedServiceUuid = _normalizeUuid(service.uuid.toString());
      final targetServiceUuid = _normalizeUuid(serviceUuid);

      if (normalizedServiceUuid == targetServiceUuid) {
        for (final characteristic in service.characteristics) {
          final normalizedCharUuid = _normalizeUuid(
            characteristic.uuid.toString(),
          );
          final targetCharUuid = _normalizeUuid(characteristicUuid);

          if (normalizedCharUuid == targetCharUuid) {
            return characteristic;
          }
        }
      }
    }

    throw BleCharacteristicNotFoundException(characteristicUuid);
  }

  /// 规范化 UUID 用于比较
  ///
  /// - 转换为小写
  /// - 移除连字符
  /// - 如果是短 UUID（4 位），补全为完整 UUID（保留蓝牙 SIG 基础 UUID）
  String _normalizeUuid(String uuid) {
    // 转换为小写并移除连字符
    String normalized = uuid.toLowerCase().replaceAll('-', '');

    // 如果是短 UUID（4 位），补全为完整 UUID
    // 蓝牙 SIG 基础 UUID: 0000xxxx-0000-1000-8000-00805f9b34fb
    if (normalized.length == 4) {
      normalized =
          '0000$normalized'
          '00001000800000805f9b34fb';
    }

    return normalized;
  }

  /// 转换扫描结果
  BleDevice _convertScanResult(ScanResult result) {
    final deviceId = result.device.remoteId.toString();
    final deviceName = result.device.advName.isEmpty
        ? result.device.platformName.isEmpty
              ? ''
              : result.device.platformName
        : result.device.advName;

    final advertisementData = {
      'serviceUuids': result.advertisementData.serviceUuids
          .map((uuid) => uuid.toString())
          .toList(),
      'manufacturerData': result.advertisementData.manufacturerData,
      'serviceData': result.advertisementData.serviceData,
      'txPowerLevel': result.advertisementData.txPowerLevel,
      'connectable': result.advertisementData.connectable,
    };

    // 尝试解析 MAC 地址
    String? macAddress = _extractMacAddress(
      deviceId,
      deviceName,
      result.advertisementData.manufacturerData,
    );

    return BleDevice(
      id: deviceId,
      name: deviceName,
      rssi: result.rssi,
      advertisementData: advertisementData,
      macAddress: macAddress,
    );
  }

  /// 从扫描结果中提取 MAC 地址
  ///
  /// 获取逻辑：
  /// 1. Android: deviceId 本身就是 MAC 地址
  /// 2. iOS OTA 模式: 从 manufacturerData[0xFFFF] 前 6 字节获取
  /// 3. iOS 正常模式: 返回 null，需要连接后读取 0x2A23 特征
  String? _extractMacAddress(
    String deviceId,
    String deviceName,
    Map<int, List<int>> manufacturerData,
  ) {
    // Android: deviceId 就是 MAC 地址
    if (!ByteUtils.isIosUuidFormat(deviceId)) {
      return deviceId;
    }

    // iOS OTA 模式: 从 manufacturerData 获取
    // OTA 设备名称以 "JZ_OTA" 开头
    if (deviceName.startsWith('JZ_OTA')) {
      final customData = manufacturerData[0xFFFF]; // Company Code: 0xFFFF
      if (customData != null && customData.length >= 6) {
        // 前 6 字节是 MAC 地址
        return ByteUtils.bytesToMacAddress(customData.sublist(0, 6));
      }
    }

    // iOS 正常模式: 需要连接后读取特征
    return null;
  }

  /// 转换适配器状态
  BleAdapterState _convertAdapterState(BluetoothAdapterState state) {
    switch (state) {
      case BluetoothAdapterState.unknown:
        return BleAdapterState.unknown;
      case BluetoothAdapterState.unavailable:
        return BleAdapterState.unavailable;
      case BluetoothAdapterState.unauthorized:
        return BleAdapterState.unauthorized;
      case BluetoothAdapterState.turningOn:
        return BleAdapterState.turningOn;
      case BluetoothAdapterState.on:
        return BleAdapterState.on;
      case BluetoothAdapterState.turningOff:
        return BleAdapterState.turningOff;
      case BluetoothAdapterState.off:
        return BleAdapterState.off;
    }
  }

  /// 转换连接状态
  BleConnectionState _convertConnectionState(BluetoothConnectionState state) {
    if (state == BluetoothConnectionState.connected) {
      return BleConnectionState.connected;
    } else {
      return BleConnectionState.disconnected;
    }
  }

  // ==================== 异常转换 ====================

  /// 转换 flutter_blue_plus 异常为 SDK 异常
  AlloopBlueException _convertException(
    FlutterBluePlusException e, {
    String? deviceId,
  }) {
    final msg = e.description?.toLowerCase() ?? '';

    // 1. 判断是否为权限错误
    if (msg.contains('permission') ||
        msg.contains('unauthorized') ||
        msg.contains('denied')) {
      return BlePermissionException(
        e.description ?? 'Permission denied',
        _getMissingPermissions(),
      );
    }

    // 2. 判断是否为蓝牙未开启
    if (msg.contains('bluetooth') &&
        (msg.contains('off') || msg.contains('disabled'))) {
      return BleAdapterDisabledException();
    }

    // 3. 判断是否为连接错误
    if (deviceId != null && msg.contains('connect')) {
      return BleConnectionException(
        e.description ?? 'Connection failed',
        deviceId,
        e,
      );
    }

    // 4. 其他错误
    return AlloopBlueException(e.description ?? 'Unknown error', e);
  }

  /// 获取当前平台可能缺失的权限列表
  List<String> _getMissingPermissions() {
    if (Platform.isAndroid) {
      final sdkInt = int.tryParse(Platform.version.split('.').first) ?? 0;
      if (sdkInt >= 31) {
        return [
          'android.permission.BLUETOOTH_SCAN',
          'android.permission.BLUETOOTH_CONNECT',
          'android.permission.ACCESS_FINE_LOCATION',
        ];
      }
      return ['android.permission.ACCESS_FINE_LOCATION'];
    } else if (Platform.isIOS) {
      return ['NSBluetoothAlwaysUsageDescription'];
    }
    return [];
  }
}
