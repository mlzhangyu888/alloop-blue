import 'package:alloop_blue/alloop_blue.dart';

/// 蓝牙适配器抽象接口
///
/// 职责：封装底层蓝牙库的核心功能
///
/// 设计原则：
/// - 只包含核心蓝牙功能（扫描、连接、通信）
/// - 不包含权限处理（由 flutter_blue_plus 自动处理）
/// - 不包含业务逻辑（由上层管理器实现）
/// - 捕获并转换底层库的异常
abstract class BleAdapter {
  // ==================== 适配器状态 ====================

  /// 蓝牙适配器状态流
  ///
  /// 监听蓝牙开关状态变化（开启、关闭、未知等）
  Stream<BleAdapterState> get adapterStateStream;

  /// 当前适配器状态（同步获取）
  BleAdapterState get currentAdapterState;

  /// 检查蓝牙是否可用
  ///
  /// 返回 true 表示蓝牙已开启且可用
  Future<bool> get isAvailable;

  // ==================== 设备扫描 ====================

  /// 开始扫描蓝牙设备
  ///
  /// [serviceUuids] 过滤的服务 UUID 列表，为空则扫描所有设备
  /// [timeout] 扫描超时时间，超时后自动停止扫描
  ///
  /// 权限处理：
  /// - flutter_blue_plus 会自动检查并请求权限
  /// - 如果权限不足，会抛出异常（由适配器捕获并转换）
  ///
  /// 抛出异常：
  /// - [BlePermissionException] 权限不足
  /// - [AlBleException] 其他错误
  Future<void> startScan({List<String>? serviceUuids, Duration? timeout});

  /// 停止扫描
  Future<void> stopScan();

  /// 扫描结果流
  ///
  /// 每发现一个设备就会触发一次流事件
  Stream<BleDevice> get scanResultStream;

  /// 扫描状态流
  ///
  /// 监听扫描状态变化（true=正在扫描, false=已停止）
  /// 当扫描开始、超时停止、手动停止或异常停止时触发
  Stream<bool> get isScanningStream;

  /// 是否正在扫描（同步获取）
  bool get isScanning;

  // ==================== 设备连接 ====================

  /// 连接设备
  ///
  /// [deviceId] 设备 ID（通常是 MAC 地址）
  /// [timeout] 连接超时时间，默认 15 秒
  ///
  /// 抛出异常：
  /// - [BlePermissionException] 权限不足（Android 12+ 需要 BLUETOOTH_CONNECT）
  /// - [BleConnectionException] 连接失败
  /// - [AlBleException] 其他错误
  Future<void> connect(String deviceId, {Duration? timeout});

  /// 断开设备连接
  ///
  /// [deviceId] 设备 ID
  Future<void> disconnect(String deviceId);

  /// 获取设备连接状态流
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回该设备的连接状态变化流
  Stream<BleConnectionState> connectionStateStream(String deviceId);

  /// 获取当前连接状态（同步）
  ///
  /// [deviceId] 设备 ID
  BleConnectionState getConnectionState(String deviceId);

  // ==================== 设备绑定 (Bonding) ====================

  /// 创建设备绑定
  ///
  /// [deviceId] 设备 ID
  ///
  /// 绑定说明：
  /// - Android: 创建系统级配对（Bonding）
  /// - iOS: iOS 自动处理配对，此方法为空实现
  ///
  /// 使用场景：
  /// - 在订阅需要加密的通知特征之前调用
  /// - 避免订阅时触发配对导致授权流程被中断
  ///
  /// 返回 true 表示绑定成功或已绑定
  ///
  /// 抛出异常：
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopBlueException] 绑定失败
  Future<bool> createBond(String deviceId);

  /// 获取设备绑定状态
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回：
  /// - [BleBondState.bonded] 已绑定
  /// - [BleBondState.bonding] 正在绑定
  /// - [BleBondState.none] 未绑定
  ///
  /// iOS 始终返回 [BleBondState.bonded]
  Future<BleBondState> getBondState(String deviceId);

  // ==================== 服务发现 ====================

  /// 发现设备服务
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回设备支持的所有 GATT 服务列表
  ///
  /// 注意：
  /// - 必须在设备连接后调用
  /// - 每次连接后必须重新调用此方法
  /// - 调用后结果会被缓存，可通过 [getCachedServices] 获取
  Future<List<BleService>> discoverServices(String deviceId);

  /// 获取已缓存的服务列表
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回已缓存的服务列表，如果未调用过 [discoverServices] 则返回空列表
  ///
  /// 与 [discoverServices] 的区别：
  /// - [discoverServices]: 调用原生层发现服务，耗时约 200-500ms
  /// - [getCachedServices]: 直接读取内存缓存，立即返回
  ///
  /// 推荐用法：
  /// - 连接后调用一次 [discoverServices]
  /// - 后续使用 [getCachedServices] 获取服务列表
  List<BleService> getCachedServices(String deviceId);

  // ==================== 特征值操作 ====================

  /// 读取特征值
  ///
  /// [deviceId] 设备 ID
  /// [serviceUuid] 服务 UUID
  /// [characteristicUuid] 特征值 UUID
  ///
  /// 返回读取到的字节数组
  ///
  /// 抛出异常：
  /// - [BleCharacteristicNotFoundException] 特征值不存在
  /// - [AlBleException] 读取失败
  Future<List<int>> readCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );

  /// 写入特征值
  ///
  /// [deviceId] 设备 ID
  /// [serviceUuid] 服务 UUID
  /// [characteristicUuid] 特征值 UUID
  /// [value] 要写入的字节数组
  /// [withoutResponse] 是否需要响应（默认 false）
  ///
  /// withoutResponse 说明：
  /// - false (Write with response): 等待设备确认，较慢但可靠
  /// - true (Write without response): 不等待确认，较快但可能丢失
  ///
  /// 抛出异常：
  /// - [BleCharacteristicNotFoundException] 特征值不存在
  /// - [AlBleException] 写入失败
  Future<void> writeCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    List<int> value, {
    bool withoutResponse = false,
  });

  /// 订阅特征值通知
  ///
  /// [deviceId] 设备 ID
  /// [serviceUuid] 服务 UUID
  /// [characteristicUuid] 特征值 UUID
  ///
  /// 返回通知数据流，每次设备发送通知都会触发流事件
  ///
  /// 注意：
  /// - 调用此方法会自动启用通知（设置 CCCD）
  /// - 取消订阅需要调用返回的 Stream 的 cancel()
  ///
  /// 抛出异常：
  /// - [BleCharacteristicNotFoundException] 特征值不存在
  /// - [AlBleException] 订阅失败
  Stream<List<int>> subscribeToCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );

  /// 取消订阅特征值通知
  ///
  /// [deviceId] 设备 ID
  /// [serviceUuid] 服务 UUID
  /// [characteristicUuid] 特征值 UUID
  Future<void> unsubscribeFromCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );

  // ==================== MTU 管理 ====================

  /// 请求更大的 MTU
  ///
  /// [deviceId] 设备 ID
  /// [mtu] 期望的 MTU 大小（通常为 512）
  ///
  /// 返回实际协商后的 MTU 大小
  ///
  /// MTU (Maximum Transmission Unit) 说明：
  /// - 默认 MTU: 23 字节（实际可用 20 字节）
  /// - 协商后通常可达 512 字节
  /// - 更大的 MTU 可以提高数据传输效率（如 OTA 升级）
  ///
  /// 注意：
  /// - 必须在设备连接后调用
  /// - 实际 MTU 取决于设备支持的最大值
  Future<int> requestMtu(String deviceId, int mtu);

  /// 获取当前 MTU
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回当前协商的 MTU 大小
  Future<int> getMtu(String deviceId);

  // ==================== 信号强度 ====================

  /// 读取设备信号强度 (RSSI)
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回 RSSI 值（dBm），通常在 -100 到 0 之间
  /// - -30 ~ 0: 信号极强
  /// - -60 ~ -30: 信号较强
  /// - -80 ~ -60: 信号中等
  /// - -100 ~ -80: 信号较弱
  ///
  /// 注意：必须在设备连接后调用
  Future<int> readRssi(String deviceId);

  // ==================== 资源释放 ====================

  /// 释放适配器资源
  ///
  /// 会断开所有连接，停止扫描，释放内部资源
  Future<void> dispose();
}

/// 蓝牙适配器状态枚举
enum BleAdapterState {
  /// 未知状态
  unknown,

  /// 不可用（设备不支持蓝牙）
  unavailable,

  /// 未授权（权限不足）
  unauthorized,

  /// 正在开启
  turningOn,

  /// 已开启
  on,

  /// 正在关闭
  turningOff,

  /// 已关闭
  off,
}

/// 蓝牙连接状态枚举
enum BleConnectionState {
  /// 已断开
  disconnected,

  /// 已连接
  connected,
}

/// 蓝牙绑定状态枚举
enum BleBondState {
  /// 未绑定
  none,

  /// 正在绑定
  bonding,

  /// 已绑定
  bonded,
}

/// 蓝牙设备
class BleDevice {
  /// 设备 ID
  ///
  /// - Android: MAC 地址，如 `06:E5:28:3B:FD:E0`
  /// - iOS: 系统生成的 128-bit UUID，如 `e006b3a7-ef7b-4980-a668-1f8005f84383`
  final String id;

  /// 设备名称
  final String name;

  /// 信号强度 (dBm)
  final int rssi;

  /// 广播数据（可选）
  final Map<String, dynamic>? advertisementData;

  /// MAC 地址（可选）
  ///
  /// - Android: 与 id 相同
  /// - iOS: 从广播数据中解析（如果设备固件广播了 MAC），否则为 null
  final String? macAddress;

  const BleDevice({
    required this.id,
    required this.name,
    required this.rssi,
    this.advertisementData,
    this.macAddress,
  });

  /// 获取可用的 MAC 地址
  ///
  /// 优先返回 macAddress 字段，如果为 null 且 id 是 MAC 格式则返回 id
  /// 如果都无法获取，返回 null
  String? get resolvedMacAddress {
    if (macAddress != null) return macAddress;
    if (!ByteUtils.isIosUuidFormat(id)) return id; // Android 的 id 就是 MAC
    return null;
  }

  BleDevice copyWith({
    String? id,
    String? name,
    int? rssi,
    Map<String, dynamic>? advertisementData,
    String? macAddress,
  }) {
    return BleDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      rssi: rssi ?? this.rssi,
      advertisementData: advertisementData ?? this.advertisementData,
      macAddress: macAddress ?? this.macAddress,
    );
  }

  @override
  String toString() {
    return 'BleDevice(id: $id, name: $name, rssi: $rssi, mac: $resolvedMacAddress)';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BleDevice && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// 蓝牙服务
class BleService {
  /// 服务 UUID
  final String uuid;

  /// 特征值列表
  final List<BleCharacteristic> characteristics;

  const BleService({required this.uuid, required this.characteristics});
}

/// 蓝牙特征值
class BleCharacteristic {
  /// 特征值 UUID
  final String uuid;

  /// 属性（可读、可写、可通知等）
  final BleCharacteristicProperties properties;

  const BleCharacteristic({required this.uuid, required this.properties});
}

/// 特征值属性
class BleCharacteristicProperties {
  final bool read;
  final bool write;
  final bool writeWithoutResponse;
  final bool notify;
  final bool indicate;

  const BleCharacteristicProperties({
    required this.read,
    required this.write,
    required this.writeWithoutResponse,
    required this.notify,
    required this.indicate,
  });
}
