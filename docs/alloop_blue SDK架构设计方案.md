# alloop_blue SDK 架构设计方案

> 基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK
> 项目名称：alloop_blue (Alloop Bluetooth)
> 版本：v1.0.0
> 日期：2025-11-20

## 目录
- [1. 概述](#1-概述)
- [2. 架构设计](#2-架构设计)
- [3. 核心模块](#3-核心模块)
- [4. Alloop 协议实现](#4-alloop-协议实现)
- [5. API 设计](#5-api-设计)
- [6. 项目结构](#6-项目结构)
- [7. 使用示例](#7-使用示例)
- [8. 技术约束](#8-技术约束)
- [9. 实施计划](#9-实施计划)
- [10. 更新日志](#10-更新日志)
- [11. 总结](#11-总结)

---

## 1. 概述

### 1.1 项目背景
**alloop_blue** 是基于 flutter_blue_plus 插件封装的企业级低功耗蓝牙通信 SDK，专门针对 Alloop 蓝牙协议优化，为公司内部项目提供统一、稳定、易用的蓝牙通信能力。

项目命名：
- **alloop_blue** = **alloop** + **blue**tooth
- 符合 Dart/Flutter 包命名规范（snake_case）
- 简洁明了，体现核心功能

### 1.2 设计目标
1. **业务解耦**：SDK 与具体业务逻辑完全解耦，可在多个项目中复用
2. **功能边界清晰**：职责明确，模块化设计，易于维护和扩展
3. **接口友好**：API 设计简洁直观，降低集成成本
4. **协议专用**：深度集成 Alloop 协议，提供协议级别的封装
5. **质量保证**：高测试覆盖率，稳定可靠

### 1.3 核心功能
- 蓝牙适配器状态管理
- 设备扫描与过滤
- 设备连接与自动重连
- **设备授权（必须）**
- Alloop 协议编解码
- 命令发送与响应处理
- 数据通知监听
- 完善的错误处理和日志

### 1.4 蓝牙交互流程

根据 Alloop 蓝牙协议规范 5.7 节，SDK 的标准工作流程如下：

```
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│  扫描设备  │ -> │  连接设备  │ -> │  授权设备  │ -> │  数据交互  │
└──────────┘    └──────────┘    └──────────┘    └──────────┘
     ↓               ↓               ↓               ↓
  发现Alloop     建立BLE连接    两步授权流程    参数设置/数据读取
   设备广播                     (必须步骤)      /实时监测/OTA等
```

#### 重要说明

1. **授权是必须步骤**
   - 设备连接成功后，**必须先完成授权**才能进行后续操作
   - 未授权的设备无法进行参数设置、数据读取等操作
   - 授权失败会导致后续所有指令失败

2. **授权流程**（协议 7.1 节）
   - **Step 0**: APP 请求随机密钥 KS
   - **Step 1**: APP 发送 HashedId3 验证身份
   - 授权成功后，设备会一次性返回完整的设备状态信息

3. **授权后的操作**
   - 设备信息读取
   - 参数配置（工作模式、测量参数等）
   - 实时数据监测（PPG、ACC、心率等）
   - 历史数据同步
   - OTA 固件升级

4. **断开重连**
   - 设备断开连接后，授权状态失效
   - 重新连接需要再次执行授权流程

---

## 2. 架构设计

### 2.1 整体架构

```
┌───────────────────────────────────────────────────────────┐
│                    业务层 (User App)                       │
│              由 SDK 使用方实现                              │
│          MyApp, Controllers, ViewModels                   │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│                  SDK 外部 API 层                           │
│                                                           │
│  AlloopBlue (主入口 - 单例)                                │
│  ├─ initialize(config)      初始化SDK                      │
│  ├─ dispose()               释放资源                       │
│  ├─ startScan(config)       开始扫描                       │
│  ├─ stopScan()              停止扫描                       │
│  ├─ deviceDiscoveredStream  发现设备流                     │
│  ├─ isBluetoothAvailable    蓝牙是否可用                   │
│  ├─ bluetoothStateStream    蓝牙状态流                     │
│  ├─ getDevice(deviceId)     获取设备实例（核心方法）       │
│  ├─ connectedDevices        已连接设备列表                 │
│  ├─ [便捷方法]              单步操作便捷调用                │
│  │   ├─ connectDevice(deviceId, config)                   │
│  │   ├─ disconnectDevice(deviceId)                        │
│  │   ├─ authorizeDevice(deviceId, macAddress)             │
│  │   ├─ syncHistoryData(deviceId, type, onProgress)       │
│  │   └─ startOta(deviceId, gblFilePath, onProgress)       │
│  └─ [组合方法] ⭐         多步骤组合，简化调用              │
│      ├─ connectAndAuthorizeDevice(deviceId, macAddress)   │
│      ├─ quickStartDevice(deviceId, macAddress)            │
│      └─ scanAndConnectFirst(macAddress, filter)           │
│                                                           │
│  AlloopDevice (设备实例)                                   │
│  ├─ id                      设备ID                         │
│  ├─ name                    设备名称                       │
│  ├─ connectionState         连接状态                       │
│  ├─ isAuthorized            是否已授权                     │
│  ├─ [基础方法]              单步操作                       │
│  │   ├─ connect(config)         连接设备                   │
│  │   ├─ disconnect()            断开连接                   │
│  │   ├─ authorize(macAddress)   设备授权                   │
│  │   ├─ getDeviceInfo()         获取设备信息               │
│  │   ├─ setWorkMode(mode)       设置工作模式               │
│  │   ├─ setParameters(params)   设置参数                   │
│  │   ├─ startMeasure(type)      开始测量                   │
│  │   ├─ getDeviceStatus()       获取设备状态               │
│  │   ├─ syncHistory(type, onProgress) 同步历史数据         │
│  │   ├─ startOta(gblPath, onProgress)  OTA升级            │
│  │   ├─ listenRealTimeData()    监听实时数据               │
│  │   └─ systemControl(command)  系统控制                   │
│  └─ [组合方法] ⭐         快捷方式                         │
│      ├─ connectAndAuthorize(macAddress)                   │
│      └─ quickStart(macAddress)                            │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│                 核心层 (Core Layer)                        │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │ State        │  │ Scanner      │  │ Device       │   │
│  │ Manager      │  │              │  │ Manager      │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │ Protocol     │  │ Auth         │  │ OTA          │   │
│  │ Handler      │  │ Manager      │  │ Manager      │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │ Fragment     │  │ DeviceInfo   │  │ History      │   │
│  │ Handler      │  │ Service      │  │ DataSync     │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│              适配器层 (Adapter Layer)                      │
│          FlutterBluePlusAdapter                          │
│          (实现 BleAdapter 接口)                            │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│              依赖层 (Dependency Layer)                     │
│              flutter_blue_plus                            │
└───────────────────────────────────────────────────────────┘
```

### 2.2 设计原则

#### 2.2.1 SOLID 原则

1. **单一职责原则 (SRP - Single Responsibility Principle)**
   - 每个类只负责一个功能领域
   - `BleDeviceScanner` 只负责设备扫描
   - `BleDeviceManager` 只负责连接管理
   - `AlloopProtocolHandler` 只负责协议编解码

2. **开闭原则 (OCP - Open/Closed Principle)**
   - 对扩展开放，对修改关闭
   - 通过接口和抽象类实现可扩展性
   - 例如：新增设备类型无需修改核心代码

3. **里氏替换原则 (LSP - Liskov Substitution Principle)**
   - `BleAdapter` 接口可以被任意蓝牙库适配器实现替换
   - 从 `flutter_blue_plus` 切换到其他库无需改动上层代码

4. **接口隔离原则 (ISP - Interface Segregation Principle)**
   - 提供细粒度的接口，客户端只依赖需要的接口
   - 避免臃肿的"万能接口"

5. **依赖倒置原则 (DIP - Dependency Inversion Principle)**
   - 高层模块不依赖低层模块，都依赖抽象接口
   - 核心层依赖 `BleAdapter` 接口，而非具体实现

#### 2.2.2 设计模式

1. **适配器模式 (Adapter Pattern)**
   - `FlutterBluePlusAdapter` 实现 `BleAdapter` 接口
   - 隔离对第三方库的依赖，便于切换底层实现

2. **单例模式 (Singleton Pattern)**
   - `AlloopBlue.instance` 提供全局访问点
   - 确保SDK资源的统一管理

3. **构建器模式 (Builder Pattern)**
   - `AlloopBlueConfig.builder()` 提供流式配置API
   - 支持可选参数的优雅设置

4. **策略模式 (Strategy Pattern)**
   - 预设配置：`AlloopBlueConfig.production()`, `AlloopBlueConfig.debug()`
   - 支持不同场景的配置策略

5. **观察者模式 (Observer Pattern)**
   - 使用 Stream 进行状态和数据通知
   - 蓝牙状态、扫描结果、设备通知等

#### 2.2.3 其他原则

- **关注点分离 (Separation of Concerns)**
  - 协议处理、连接管理、状态管理等职责清晰分离

- **最小知识原则 (Law of Demeter)**
  - 模块之间通过接口交互，减少耦合
  - 避免链式调用暴露内部结构

- **组合优于继承 (Composition over Inheritance)**
  - 使用组合而非继承来复用代码
  - 更灵活，避免继承层次过深

- **接口优于实现 (Program to Interface)**
  - 面向接口编程，而非具体实现
  - 提高代码的可测试性和可维护性

---

### 2.3 适配器层设计

#### 2.3.1 设计目标

适配器层是 SDK 架构中的关键抽象层，其设计目标是：

1. **隔离第三方蓝牙库依赖**
   - 封装 `flutter_blue_plus` 的具体实现
   - 提供统一的蓝牙操作接口
   - 便于未来切换到其他蓝牙库（如有需要）

2. **职责边界清晰**
   - **只负责核心蓝牙功能**：扫描、连接、读写、通知
   - **不负责业务逻辑**：协议解析、授权流程、数据同步等
   - **不负责权限处理**：权限管理由 `flutter_blue_plus` 自动处理

3. **异常转换与统一**
   - 捕获 `flutter_blue_plus` 的异常
   - 转换为 SDK 统一的异常类型
   - 提供清晰的错误信息给上层

#### 2.3.2 BleAdapter 接口定义

```dart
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
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
  });

  /// 停止扫描
  Future<void> stopScan();

  /// 扫描结果流
  ///
  /// 每发现一个设备就会触发一次流事件
  Stream<BleDevice> get scanResultStream;

  /// 是否正在扫描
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

  // ==================== 服务发现 ====================

  /// 发现设备服务
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回设备支持的所有 GATT 服务列表
  ///
  /// 注意：必须在设备连接后调用
  Future<List<BleService>> discoverServices(String deviceId);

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

  /// 连接中
  connecting,

  /// 已连接
  connected,

  /// 断开连接中
  disconnecting,
}

/// 蓝牙设备
class BleDevice {
  /// 设备 ID（通常是 MAC 地址）
  final String id;

  /// 设备名称
  final String name;

  /// 信号强度 (dBm)
  final int rssi;

  /// 广播数据（可选）
  final Map<String, dynamic>? advertisementData;

  const BleDevice({
    required this.id,
    required this.name,
    required this.rssi,
    this.advertisementData,
  });
}

/// 蓝牙服务
class BleService {
  /// 服务 UUID
  final String uuid;

  /// 特征值列表
  final List<BleCharacteristic> characteristics;

  const BleService({
    required this.uuid,
    required this.characteristics,
  });
}

/// 蓝牙特征值
class BleCharacteristic {
  /// 特征值 UUID
  final String uuid;

  /// 属性（可读、可写、可通知等）
  final BleCharacteristicProperties properties;

  const BleCharacteristic({
    required this.uuid,
    required this.properties,
  });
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
```

#### 2.3.3 异常体系

```dart
/// SDK 基础异常
abstract class AlBleException implements Exception {
  final String message;
  final dynamic originalError;

  AlBleException(this.message, [this.originalError]);

  @override
  String toString() => 'AlBleException: $message';
}

/// 蓝牙权限异常
///
/// 当 flutter_blue_plus 因权限不足抛出异常时，适配器会捕获并转换为此异常
class BlePermissionException extends AlBleException {
  /// 缺失的权限列表
  final List<String> missingPermissions;

  BlePermissionException(String message, this.missingPermissions)
      : super(message);

  @override
  String toString() => 'BlePermissionException: $message\n'
      'Missing permissions: ${missingPermissions.join(", ")}';
}

/// 蓝牙适配器未开启异常
class BleAdapterDisabledException extends AlBleException {
  BleAdapterDisabledException() : super('Bluetooth adapter is disabled');

  @override
  String toString() => 'BleAdapterDisabledException: Bluetooth is turned off';
}

/// 设备连接异常
class BleConnectionException extends AlBleException {
  final String deviceId;

  BleConnectionException(String message, this.deviceId, [dynamic originalError])
      : super(message, originalError);

  @override
  String toString() => 'BleConnectionException: $message (deviceId: $deviceId)';
}

/// 特征值未找到异常
class BleCharacteristicNotFoundException extends AlBleException {
  final String characteristicUuid;

  BleCharacteristicNotFoundException(this.characteristicUuid)
      : super('Characteristic not found: $characteristicUuid');
}

/// 超时异常
class BleTimeoutException extends AlBleException {
  final Duration timeout;

  BleTimeoutException(String operation, this.timeout)
      : super('$operation timeout after ${timeout.inSeconds}s');
}
```

#### 2.3.4 FlutterBluePlusAdapter 实现要点

```dart
/// flutter_blue_plus 适配器实现
///
/// 实现 BleAdapter 接口，封装 flutter_blue_plus 的具体调用
class FlutterBluePlusAdapter implements BleAdapter {

  @override
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
  }) async {
    try {
      // 直接调用 flutter_blue_plus
      // flutter_blue_plus 会自动检查并请求权限
      await FlutterBluePlus.startScan(
        withServices: serviceUuids?.map((uuid) => Guid(uuid)).toList() ?? [],
        timeout: timeout,
      );
    } on FlutterBluePlusException catch (e) {
      // 捕获并转换异常
      throw _convertException(e);
    }
  }

  @override
  Future<void> connect(String deviceId, {Duration? timeout}) async {
    try {
      final device = BluetoothDevice.fromId(deviceId);
      await device.connect(timeout: timeout ?? Duration(seconds: 15));
    } on FlutterBluePlusException catch (e) {
      throw _convertException(e, deviceId: deviceId);
    } on TimeoutException catch (e) {
      throw BleTimeoutException('Device connection', timeout ?? Duration(seconds: 15));
    }
  }

  // ==================== 异常转换（核心）====================

  /// 转换 flutter_blue_plus 异常为 SDK 异常
  Exception _convertException(FlutterBluePlusException e, {String? deviceId}) {
    final msg = e.description.toLowerCase();

    // 1. 判断是否为权限错误
    if (msg.contains('permission') ||
        msg.contains('unauthorized') ||
        msg.contains('denied')) {
      return BlePermissionException(
        e.description,
        _getMissingPermissions(),
      );
    }

    // 2. 判断是否为连接错误
    if (deviceId != null && msg.contains('connect')) {
      return BleConnectionException(e.description, deviceId, e);
    }

    // 3. 其他错误
    return AlBleException(e.description, e);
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

  // ... 其他方法的实现
}
```

#### 2.3.5 适配器层的职责边界

**✅ 适配器层负责：**

1. **封装蓝牙库 API**
   - 将 flutter_blue_plus 的 API 转换为统一的接口
   - 提供类型安全的方法签名

2. **异常捕获与转换**
   - 捕获 flutter_blue_plus 抛出的所有异常
   - 转换为 SDK 统一的异常类型
   - 提供清晰的错误信息

3. **数据类型转换**
   - 将 flutter_blue_plus 的数据类型（如 `ScanResult`）转换为 SDK 的数据类型（如 `BleDevice`）
   - 保持上层代码不依赖具体的蓝牙库

**❌ 适配器层不负责：**

1. **权限管理**
   - 不检查权限状态
   - 不请求权限
   - 完全依赖 flutter_blue_plus 的自动权限处理

2. **业务逻辑**
   - 不处理 Alloop 协议
   - 不处理授权流程
   - 不处理数据同步

3. **状态管理**
   - 不维护设备列表
   - 不管理连接池
   - 这些由上层管理器（如 `BleDeviceManager`）负责

**设计哲学**：适配器层是一个"透明"的转换层，上层不应该感知到底层蓝牙库的存在。

#### 2.3.6 权限处理策略

根据前面的讨论，SDK 采用以下权限处理策略：

**方式1：默认自动（推荐）**

```dart
// flutter_blue_plus 会自动弹出系统权限对话框
await AlloopBlue.initialize();
final devices = await AlloopBlue.instance.scan(); // 自动处理权限
```

**方式2：自定义 UI**

```dart
// 调用者可以提前处理权限，避免触发系统对话框
final hasPermission = await _checkAndRequestPermissions();

if (!hasPermission) {
  // 显示自定义 UI
  showCustomPermissionDialog();
  return;
}

// 已有权限，不会触发权限异常
final devices = await AlloopBlue.instance.scan();
```

**异常处理：**

```dart
try {
  final devices = await AlloopBlue.instance.scan();
} on BlePermissionException catch (e) {
  // 用户拒绝了权限
  print('缺少权限: ${e.missingPermissions}');
  // 引导用户到设置页面
} on BleAdapterDisabledException {
  // 蓝牙未开启
  print('请打开蓝牙');
}
```

这种设计让 SDK 保持简洁，同时给调用者最大的灵活性。

---

### 2.4 SDK 外部 API 层详细设计

SDK 外部 API 层是用户直接调用的接口，采用两层设计：

1. **AlloopBlue**：SDK 主入口（单例），提供全局功能和便捷方法
2. **AlloopDevice**：设备实例，提供设备级别的操作

#### 2.4.1 设计理念

**双重调用方式支持**：

为了提供最大的灵活性，SDK 支持两种调用方式：

```dart
// 方式1: 通过设备实例调用（推荐）
final device = AlloopBlue.instance.getDevice(deviceId);
await device.authorize(macAddress);
await device.syncHistory(HistoryType.measurements);

// 方式2: 通过 SDK 便捷方法调用
await AlloopBlue.instance.authorizeDevice(deviceId, macAddress);
await AlloopBlue.instance.syncHistoryData(deviceId, HistoryType.measurements);
```

**实现方式**：
- `AlloopBlue` 的便捷方法内部会调用 `getDevice(deviceId)` 获取设备实例
- 然后委托给设备实例的对应方法执行
- 两种方式本质上执行相同的代码，只是调用形式不同

#### 2.4.2 AlloopBlue API

```dart
/// AlloopBlue SDK 主入口（单例）
///
/// 提供 SDK 全局功能和设备管理
class AlloopBlue {
  /// 获取单例实例
  static AlloopBlue get instance => _instance;

  // ==================== SDK 生命周期 ====================

  /// 初始化 SDK
  ///
  /// [config] SDK 配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.initialize(
  ///   AlloopBlueConfig(
  ///     logLevel: LogLevel.debug,
  ///     autoReconnect: true,
  ///   ),
  /// );
  /// ```
  Future<void> initialize([AlloopBlueConfig? config]);

  /// 释放 SDK 资源
  ///
  /// 会断开所有连接，停止扫描，释放内部资源
  Future<void> dispose();

  // ==================== 蓝牙状态 ====================

  /// 蓝牙是否可用
  ///
  /// 返回 true 表示蓝牙已开启且可用
  Future<bool> get isBluetoothAvailable;

  /// 蓝牙状态流
  ///
  /// 监听蓝牙开关状态变化
  Stream<BleAdapterState> get bluetoothStateStream;

  // ==================== 设备扫描 ====================

  /// 开始扫描设备
  ///
  /// [config] 扫描配置
  ///
  /// 使用示例：
  /// ```dart
  /// await AlloopBlue.instance.startScan(
  ///   BleScanConfig(
  ///     serviceUuids: [AlloopUuids.ringService],
  ///     timeout: Duration(seconds: 10),
  ///     rssiThreshold: -80,
  ///   ),
  /// );
  /// ```
  Future<void> startScan([BleScanConfig? config]);

  /// 停止扫描
  Future<void> stopScan();

  /// 设备发现流
  ///
  /// 每发现一个设备就会触发一次
  Stream<AlloopDevice> get deviceDiscoveredStream;

  /// 扫描到的设备列表流
  ///
  /// 返回累积的设备列表
  Stream<List<AlloopDevice>> get scannedDevicesStream;

  /// 是否正在扫描
  bool get isScanning;

  // ==================== 设备管理 ====================

  /// 获取设备实例
  ///
  /// [deviceId] 设备 ID
  ///
  /// 返回设备实例，如果设备不存在则创建新实例
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// await device.connect();
  /// ```
  AlloopDevice getDevice(String deviceId);

  /// 已连接设备列表
  ///
  /// 返回所有已连接的设备
  List<AlloopDevice> get connectedDevices;

  /// 已连接设备流
  ///
  /// 监听已连接设备列表的变化
  Stream<List<AlloopDevice>> get connectedDevicesStream;

  // ==================== 便捷方法 ====================
  // 以下方法内部会调用 getDevice(deviceId).method() 执行

  /// 连接设备（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [config] 连接配置
  ///
  /// 等价于：`getDevice(deviceId).connect(config)`
  Future<void> connectDevice(String deviceId, [BleConnectionConfig? config]);

  /// 断开设备（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 等价于：`getDevice(deviceId).disconnect()`
  Future<void> disconnectDevice(String deviceId);

  /// 授权设备（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [macAddress] 设备 MAC 地址
  ///
  /// 等价于：`getDevice(deviceId).authorize(macAddress)`
  Future<AuthResponse> authorizeDevice(String deviceId, String macAddress);

  /// 获取设备信息（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 等价于：`getDevice(deviceId).getDeviceInfo()`
  Future<DeviceInfo> getDeviceInfo(String deviceId);

  /// 设置工作模式（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [mode] 工作模式
  ///
  /// 等价于：`getDevice(deviceId).setWorkMode(mode)`
  Future<void> setWorkMode(String deviceId, WorkMode mode);

  /// 设置参数（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [params] 参数配置
  ///
  /// 等价于：`getDevice(deviceId).setParameters(params)`
  Future<void> setParameters(String deviceId, DeviceParameters params);

  /// 开始测量（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [type] 测量类型
  ///
  /// 等价于：`getDevice(deviceId).startMeasure(type)`
  Future<void> startMeasure(String deviceId, MeasureType type);

  /// 获取设备状态（便捷方法）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 等价于：`getDevice(deviceId).getDeviceStatus()`
  Future<DeviceStatus> getDeviceStatus(String deviceId);

  /// 同步历史数据（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [type] 历史数据类型
  /// [onProgress] 进度回调
  ///
  /// 等价于：`getDevice(deviceId).syncHistory(type, onProgress: onProgress)`
  Future<List<dynamic>> syncHistoryData(
    String deviceId,
    HistoryType type, {
    void Function(int received, int total)? onProgress,
  });

  /// 开始 OTA 升级（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [gblFilePath] 固件文件路径
  /// [onProgress] 进度回调
  /// [onStateChange] 状态变化回调
  ///
  /// 等价于：`getDevice(deviceId).startOta(gblFilePath, onProgress, onStateChange)`
  Future<void> startOta(
    String deviceId,
    String gblFilePath, {
    void Function(double progress)? onProgress,
    void Function(OtaState state)? onStateChange,
  });

  /// 系统控制（便捷方法）
  ///
  /// [deviceId] 设备 ID
  /// [command] 控制命令
  ///
  /// 等价于：`getDevice(deviceId).systemControl(command)`
  Future<void> systemControl(String deviceId, SystemCommand command);

  // ==================== 组合便捷方法 ====================
  // 将多个常用步骤合并为一个方法，简化调用

  /// 连接并授权设备（组合方法）
  ///
  /// [deviceId] 设备 ID
  /// [macAddress] 设备 MAC 地址
  /// [config] 连接配置（可选）
  ///
  /// 这是最常用的操作序列：
  /// 1. 连接设备
  /// 2. 授权设备
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await AlloopBlue.instance.connectAndAuthorizeDevice(
  ///   deviceId,
  ///   macAddress,
  /// );
  /// print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
  /// ```
  ///
  /// 等价于：
  /// ```dart
  /// await AlloopBlue.instance.connectDevice(deviceId, config);
  /// final authResponse = await AlloopBlue.instance.authorizeDevice(deviceId, macAddress);
  /// ```
  Future<AuthResponse> connectAndAuthorizeDevice(
    String deviceId,
    String macAddress, {
    BleConnectionConfig? config,
  });

  /// 快速启动设备（组合方法）
  ///
  /// [deviceId] 设备 ID
  /// [macAddress] 设备 MAC 地址
  /// [config] 连接配置（可选）
  ///
  /// 完整的设备初始化流程：
  /// 1. 连接设备
  /// 2. 授权设备
  /// 3. 获取设备状态
  ///
  /// 返回设备状态和授权响应
  ///
  /// 使用示例：
  /// ```dart
  /// final result = await AlloopBlue.instance.quickStartDevice(
  ///   deviceId,
  ///   macAddress,
  /// );
  /// print('电量: ${result.authResponse.batteryLevel}%');
  /// print('步数: ${result.authResponse.steps}');
  /// ```
  Future<QuickStartResult> quickStartDevice(
    String deviceId,
    String macAddress, {
    BleConnectionConfig? config,
  });

  /// 扫描并连接第一个设备（组合方法）
  ///
  /// [macAddress] 设备 MAC 地址（用于授权）
  /// [scanConfig] 扫描配置（可选）
  /// [connectionConfig] 连接配置（可选）
  /// [deviceFilter] 设备过滤器（可选，用于选择特定设备）
  ///
  /// 快速测试场景：
  /// 1. 开始扫描
  /// 2. 等待发现第一个匹配的设备
  /// 3. 连接该设备
  /// 4. 授权设备
  ///
  /// 返回已连接并授权的设备实例
  ///
  /// 使用示例：
  /// ```dart
  /// // 连接第一个发现的设备
  /// final device = await AlloopBlue.instance.scanAndConnectFirst(
  ///   macAddress,
  ///   deviceFilter: (device) => device.name.startsWith('Alloop'),
  /// );
  /// ```
  Future<AlloopDevice> scanAndConnectFirst(
    String macAddress, {
    BleScanConfig? scanConfig,
    BleConnectionConfig? connectionConfig,
    bool Function(AlloopDevice device)? deviceFilter,
  });

  // ==================== 高级功能（可选）====================

  /// 获取底层状态管理器（高级用户）
  BleStateManager get stateManager;

  /// 获取底层扫描管理器（高级用户）
  BleDeviceScanner get scanner;

  /// 获取底层设备管理器（高级用户）
  BleDeviceManager get deviceManager;
}

/// SDK 配置
class AlloopBlueConfig {
  /// 日志级别
  final LogLevel logLevel;

  /// 是否自动重连
  final bool autoReconnect;

  /// 重连最大次数
  final int maxReconnectAttempts;

  /// 重连间隔
  final Duration reconnectInterval;

  /// 默认连接超时
  final Duration connectionTimeout;

  /// 默认命令超时
  final Duration commandTimeout;

  const AlloopBlueConfig({
    this.logLevel = LogLevel.info,
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
    this.connectionTimeout = const Duration(seconds: 15),
    this.commandTimeout = const Duration(seconds: 5),
  });

  /// 生产环境配置
  factory AlloopBlueConfig.production() => const AlloopBlueConfig(
    logLevel: LogLevel.warning,
    autoReconnect: true,
  );

  /// 调试环境配置
  factory AlloopBlueConfig.debug() => const AlloopBlueConfig(
    logLevel: LogLevel.debug,
    autoReconnect: false,
  );
}

/// 日志级别
enum LogLevel {
  debug,
  info,
  warning,
  error,
  none,
}

/// 快速启动结果
///
/// 包含授权响应和设备状态
class QuickStartResult {
  /// 授权响应
  final AuthResponse authResponse;

  /// 设备状态
  final DeviceStatus deviceStatus;

  const QuickStartResult({
    required this.authResponse,
    required this.deviceStatus,
  });
}
```

#### 2.4.3 AlloopDevice API

```dart
/// Alloop 设备实例
///
/// 代表一个 Alloop 蓝牙设备，提供所有设备级别的操作
class AlloopDevice {
  // ==================== 设备信息 ====================

  /// 设备 ID（通常是 MAC 地址）
  final String id;

  /// 设备名称
  final String name;

  /// 设备 RSSI（信号强度）
  int get rssi;

  /// 连接状态
  BleConnectionState get connectionState;

  /// 连接状态流
  Stream<BleConnectionState> get connectionStateStream;

  /// 是否已连接
  bool get isConnected;

  /// 是否已授权
  bool get isAuthorized;

  // ==================== 连接管理 ====================

  /// 连接设备
  ///
  /// [config] 连接配置（可选）
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// await device.connect(
  ///   BleConnectionConfig(
  ///     timeout: Duration(seconds: 15),
  ///     autoReconnect: true,
  ///   ),
  /// );
  /// ```
  Future<void> connect([BleConnectionConfig? config]);

  /// 断开连接
  Future<void> disconnect();

  // ==================== 授权 ====================

  /// 授权设备
  ///
  /// [macAddress] 设备 MAC 地址（用于计算公钥）
  ///
  /// 根据协议 5.7 节，设备连接后必须先授权才能进行后续操作
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final authResponse = await device.authorize('AA:BB:CC:DD:EE:FF');
  /// print('电量: ${authResponse.batteryLevel}%');
  /// print('步数: ${authResponse.steps}');
  /// ```
  Future<AuthResponse> authorize(String macAddress);

  // ==================== 设备信息 ====================

  /// 获取设备信息
  ///
  /// 读取 Device Information Service (0x180A)
  ///
  /// 返回设备信息，包括制造商、序列号、固件版本等
  Future<DeviceInfo> getDeviceInfo();

  // ==================== 工作模式与参数 ====================

  /// 设置工作模式
  ///
  /// [mode] 工作模式
  ///
  /// 工作模式包括：
  /// - WorkMode.sleep：睡眠模式
  /// - WorkMode.normal：正常模式
  /// - WorkMode.sport：运动模式
  /// - WorkMode.charging：充电模式
  Future<void> setWorkMode(WorkMode mode);

  /// 设置设备参数
  ///
  /// [params] 参数配置
  ///
  /// 参数包括：用户信息、测量参数、节能模式等
  ///
  /// 使用示例：
  /// ```dart
  /// await device.setParameters(DeviceParameters(
  ///   gender: Gender.male,
  ///   age: 30,
  ///   height: 175,
  ///   weight: 70,
  ///   ringSize: 10,
  /// ));
  /// ```
  Future<void> setParameters(DeviceParameters params);

  /// 获取参数
  Future<DeviceParameters> getParameters();

  // ==================== 测量控制 ====================

  /// 开始测量
  ///
  /// [type] 测量类型
  ///
  /// 测量类型包括：
  /// - MeasureType.heartRate：心率测量
  /// - MeasureType.bloodOxygen：血氧测量
  /// - MeasureType.temperature：体温测量
  /// - MeasureType.sleep：睡眠监测
  Future<void> startMeasure(MeasureType type);

  /// 停止测量
  ///
  /// [type] 测量类型
  Future<void> stopMeasure(MeasureType type);

  // ==================== 设备状态 ====================

  /// 获取设备状态
  ///
  /// 返回设备当前状态，包括电量、步数、温度等
  Future<DeviceStatus> getDeviceStatus();

  /// 设备状态同步流
  ///
  /// 监听设备主动上报的状态变化
  Stream<DeviceStatus> get deviceStatusStream;

  // ==================== 实时数据 ====================

  /// 监听实时数据
  ///
  /// 返回实时数据流，包括 PPG、ACC、心率、血氧等
  ///
  /// 使用示例：
  /// ```dart
  /// final stream = device.listenRealTimeData();
  /// await for (final data in stream) {
  ///   if (data is RealTimePpgData) {
  ///     print('PPG: ${data.ppgValues}');
  ///   } else if (data is RealTimeAccData) {
  ///     print('ACC: ${data.x}, ${data.y}, ${data.z}');
  ///   } else if (data is RealTimeMeasurements) {
  ///     print('心率: ${data.heartRate}, 血氧: ${data.spo2}');
  ///   }
  /// }
  /// ```
  Stream<RealTimeData> listenRealTimeData();

  // ==================== 历史数据同步 ====================

  /// 同步历史数据
  ///
  /// [type] 历史数据类型
  /// [onProgress] 进度回调（已接收数量/总数量）
  ///
  /// 历史数据类型包括：
  /// - HistoryType.measurements：历史心率血氧测量
  /// - HistoryType.activities：历史活动数据
  /// - HistoryType.sportsRecords：历史运动记录
  ///
  /// 使用示例：
  /// ```dart
  /// final measurements = await device.syncHistory(
  ///   HistoryType.measurements,
  ///   onProgress: (received, total) {
  ///     print('进度: $received/$total');
  ///   },
  /// );
  /// ```
  Future<List<dynamic>> syncHistory(
    HistoryType type, {
    void Function(int received, int total)? onProgress,
  });

  /// 检查历史数据标志
  ///
  /// 返回设备是否有各类历史数据
  Future<HistoryDataFlags> checkHistoryData();

  // ==================== OTA 升级 ====================

  /// 开始 OTA 升级
  ///
  /// [gblFilePath] .gbl 固件文件路径
  /// [onProgress] 进度回调（0.0-1.0）
  /// [onStateChange] 状态变化回调
  ///
  /// 使用示例：
  /// ```dart
  /// await device.startOta(
  ///   '/path/to/firmware.gbl',
  ///   onProgress: (progress) {
  ///     print('OTA进度: ${(progress * 100).toStringAsFixed(1)}%');
  ///   },
  ///   onStateChange: (state) {
  ///     print('OTA状态: $state');
  ///   },
  /// );
  /// ```
  Future<void> startOta(
    String gblFilePath, {
    void Function(double progress)? onProgress,
    void Function(OtaState state)? onStateChange,
  });

  /// 取消 OTA 升级
  Future<void> cancelOta();

  /// 当前 OTA 状态
  OtaState get otaState;

  // ==================== 系统控制 ====================

  /// 系统控制
  ///
  /// [command] 控制命令
  ///
  /// 控制命令包括：
  /// - SystemCommand.reboot：重启设备
  /// - SystemCommand.shutdown：关机
  /// - SystemCommand.factoryReset：恢复出厂设置
  /// - SystemCommand.findDevice：查找设备（振动/LED）
  Future<void> systemControl(SystemCommand command);

  // ==================== 绑定管理 ====================

  /// 绑定设备
  ///
  /// [userId] 用户 ID
  Future<void> bind(String userId);

  /// 解绑设备
  Future<void> unbind();

  /// 是否已绑定
  bool get isBound;

  // ==================== 组合便捷方法 ====================
  // 将多个常用步骤合并为一个方法，简化调用

  /// 连接并授权（组合方法）
  ///
  /// [macAddress] 设备 MAC 地址（用于授权）
  /// [config] 连接配置（可选）
  ///
  /// 这是最常用的操作序列：
  /// 1. 连接设备
  /// 2. 授权设备
  ///
  /// 返回授权响应，包含设备完整状态信息
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// final authResponse = await device.connectAndAuthorize(macAddress);
  /// print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
  /// ```
  ///
  /// 等价于：
  /// ```dart
  /// await device.connect(config);
  /// final authResponse = await device.authorize(macAddress);
  /// ```
  Future<AuthResponse> connectAndAuthorize(
    String macAddress, {
    BleConnectionConfig? config,
  });

  /// 快速启动（组合方法）
  ///
  /// [macAddress] 设备 MAC 地址（用于授权）
  /// [config] 连接配置（可选）
  ///
  /// 完整的设备初始化流程：
  /// 1. 连接设备
  /// 2. 授权设备
  /// 3. 获取设备状态
  ///
  /// 返回设备状态和授权响应
  ///
  /// 使用示例：
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// final result = await device.quickStart(macAddress);
  /// print('电量: ${result.authResponse.batteryLevel}%');
  /// print('步数: ${result.authResponse.steps}');
  /// ```
  Future<QuickStartResult> quickStart(
    String macAddress, {
    BleConnectionConfig? config,
  });
}
```

#### 2.4.4 使用示例

**示例1：设备扫描与连接**

```dart
// 初始化 SDK
await AlloopBlue.instance.initialize();

// 监听蓝牙状态
AlloopBlue.instance.bluetoothStateStream.listen((state) {
  print('蓝牙状态: $state');
});

// 开始扫描
await AlloopBlue.instance.startScan(
  BleScanConfig(
    serviceUuids: [AlloopUuids.ringService],
    timeout: Duration(seconds: 10),
  ),
);

// 监听发现的设备
AlloopBlue.instance.deviceDiscoveredStream.listen((device) {
  print('发现设备: ${device.name} (${device.id})');

  // 连接第一个发现的设备
  device.connect().then((_) {
    print('设备已连接');
  });
});
```

**示例2：设备授权与数据同步（方式1 - 设备实例）**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 连接设备
await device.connect();

// 授权设备
final authResponse = await device.authorize(macAddress);
print('电量: ${authResponse.batteryLevel}%');
print('步数: ${authResponse.steps}');

// 同步历史数据
final measurements = await device.syncHistory(
  HistoryType.measurements,
  onProgress: (received, total) {
    print('同步进度: $received/$total');
  },
);

print('同步了 ${measurements.length} 条历史记录');
```

**示例3：设备授权与数据同步（方式2 - SDK 便捷方法）**

```dart
// 连接设备
await AlloopBlue.instance.connectDevice(deviceId);

// 授权设备
final authResponse = await AlloopBlue.instance.authorizeDevice(
  deviceId,
  macAddress,
);
print('电量: ${authResponse.batteryLevel}%');

// 同步历史数据
final measurements = await AlloopBlue.instance.syncHistoryData(
  deviceId,
  HistoryType.measurements,
  onProgress: (received, total) {
    print('同步进度: $received/$total');
  },
);

print('同步了 ${measurements.length} 条历史记录');
```

**示例4：实时数据监听**

```dart
final device = AlloopBlue.instance.getDevice(deviceId);
await device.connect();
await device.authorize(macAddress);

// 监听实时数据
final subscription = device.listenRealTimeData().listen((data) {
  if (data is RealTimePpgData) {
    print('PPG数据: ${data.ppgValues}');
  } else if (data is RealTimeAccData) {
    print('加速度: X=${data.x}, Y=${data.y}, Z=${data.z}');
  } else if (data is RealTimeMeasurements) {
    print('心率: ${data.heartRate} bpm, 血氧: ${data.spo2}%');
  }
});

// 停止监听
await subscription.cancel();
```

**示例5：OTA 升级**

```dart
final device = AlloopBlue.instance.getDevice(deviceId);
await device.connect();
await device.authorize(macAddress);

// 开始 OTA 升级
await device.startOta(
  '/path/to/firmware.gbl',
  onProgress: (progress) {
    print('升级进度: ${(progress * 100).toStringAsFixed(1)}%');
  },
  onStateChange: (state) {
    print('升级状态: $state');
    if (state == OtaState.success) {
      print('升级成功！');
    } else if (state == OtaState.failed) {
      print('升级失败！');
    }
  },
);
```

**示例6：使用组合方法简化操作**

```dart
// ========== 方式1: 使用设备实例的组合方法 ==========

// 连接并授权
final device = AlloopBlue.instance.getDevice(deviceId);
final authResponse = await device.connectAndAuthorize(macAddress);
print('设备已就绪，电量: ${authResponse.batteryLevel}%');

// 快速启动（连接+授权+获取状态）
final result = await device.quickStart(macAddress);
print('电量: ${result.authResponse.batteryLevel}%');
print('步数: ${result.authResponse.steps}');
print('设备状态: ${result.deviceStatus}');

// ========== 方式2: 使用 SDK 的组合便捷方法 ==========

// 连接并授权
final authResponse2 = await AlloopBlue.instance.connectAndAuthorizeDevice(
  deviceId,
  macAddress,
);
print('设备已就绪，电量: ${authResponse2.batteryLevel}%');

// 快速启动
final result2 = await AlloopBlue.instance.quickStartDevice(
  deviceId,
  macAddress,
);

// ========== 方式3: 扫描并自动连接第一个设备 ==========

// 适合快速测试场景
final device2 = await AlloopBlue.instance.scanAndConnectFirst(
  macAddress,
  deviceFilter: (device) => device.name.startsWith('Alloop'),
);
print('已自动连接设备: ${device2.name}');

// 设备已连接并授权，可直接使用
final measurements = await device2.syncHistory(HistoryType.measurements);
```

**组合方法的优势**：

1. **代码更简洁**：多个步骤合并为一次调用
2. **错误处理统一**：内部统一处理连接、授权等错误
3. **最佳实践**：按照协议规定的正确流程执行
4. **开发效率高**：快速上手，减少样板代码

**何时使用组合方法**：

- ✅ 快速原型开发和测试
- ✅ 简单的应用场景
- ✅ 标准的连接授权流程

**何时使用单步方法**：

- ✅ 需要在中间步骤插入自定义逻辑
- ✅ 需要更细粒度的错误处理
- ✅ 复杂的状态管理场景

---

### 2.5 数据发送与接收完整流程

本节详细说明 SDK 从发送指令到接收数据的完整链路，以**同步历史测量数据**为例。

#### 2.5.1 架构层次与数据流向

```
┌─────────────────────────────────────────────────────────────┐
│                     业务层 (User App)                        │
│                                                             │
│  final measurements = await device.syncHistory(             │
│    HistoryType.measurements,                                │
│    onProgress: (received, total) => ...,                    │
│  );                                                         │
└─────────────────────────────────────────────────────────────┘
                            ↓ 调用
┌─────────────────────────────────────────────────────────────┐
│                  SDK 外部 API 层                             │
│                  (AlloopDevice)                             │
│                                                             │
│  Future<List<HistoryMeasurement>> syncHistory(              │
│    HistoryType type, {onProgress}                           │
│  )                                                          │
└─────────────────────────────────────────────────────────────┘
                            ↓ 委托
┌─────────────────────────────────────────────────────────────┐
│                     核心层                                   │
│              (HistoryDataSyncService)                        │
│                                                             │
│  1. 发送历史数据请求指令                                     │
│  2. 等待设备响应                                            │
│  3. 接收分包数据                                            │
│  4. 解析并返回结果                                           │
└─────────────────────────────────────────────────────────────┘
        ↓                    ↓                    ↓
┌──────────────┐  ┌──────────────────┐  ┌──────────────────┐
│ Protocol     │  │ Fragment         │  │ Connection       │
│ Handler      │  │ Handler          │  │ Manager          │
│              │  │                  │  │                  │
│ 编码/解码    │  │ 分包重组         │  │ BLE 通信         │
└──────────────┘  └──────────────────┘  └──────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                    适配器层                                  │
│              (FlutterBluePlusAdapter)                        │
│                                                             │
│  writeCharacteristic() / subscribeToCharacteristic()        │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                    依赖层                                    │
│              (flutter_blue_plus)                            │
└─────────────────────────────────────────────────────────────┘
```

#### 2.5.2 发送数据流程（下行：APP → 设备）

以 **同步历史测量数据请求** 为例：

```
用户调用
    ↓
device.syncHistory(HistoryType.measurements)
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤1: AlloopDevice (外部API层)                             │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ Future<List<HistoryMeasurement>> syncHistory(type) {       │
│   // 委托给历史数据同步服务                                 │
│   return _historyDataSyncService.syncHistoryMeasurements(  │
│     deviceId,                                              │
│     onProgress: onProgress,                                │
│   );                                                       │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤2: HistoryDataSyncService (核心层)                      │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ Future<List<HistoryMeasurement>> syncHistoryMeasurements(  │
│   String deviceId, {onProgress}                            │
│ ) async {                                                  │
│   // 1. 构建协议数据包                                     │
│   final packet = AlloopPacket(                             │
│     type: AlloopCommand.historyMeasurementsSync,  // 0x40  │
│     content: [],  // 请求无需内容                          │
│   );                                                       │
│                                                            │
│   // 2. 发送命令并等待响应                                  │
│   final response = await _protocolHandler.sendCommand(     │
│     deviceId,                                              │
│     packet,                                                │
│     timeout: Duration(seconds: 5),                         │
│   );                                                       │
│                                                            │
│   // 3. 解析响应，获取总数                                  │
│   final total = response.getTotalCount();                  │
│                                                            │
│   // 4. 监听后续数据分包                                    │
│   final measurements = <HistoryMeasurement>[];             │
│   await for (final data in _listenHistoryData()) {         │
│     measurements.add(data);                                │
│     onProgress?.call(measurements.length, total);          │
│     if (measurements.length >= total) break;               │
│   }                                                        │
│                                                            │
│   return measurements;                                     │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤3: AlloopProtocolHandler (核心层)                       │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ Future<AlloopResponse> sendCommand(                        │
│   String deviceId, AlloopPacket packet, {timeout}          │
│ ) async {                                                  │
│   // 1. 编码数据包                                         │
│   final bytes = packet.toBytes();  // [Type, Content, BCC] │
│                                                            │
│   // 2. 发送到设备                                         │
│   await _adapter.writeCharacteristic(                      │
│     deviceId,                                              │
│     AlloopUuids.ringService,                               │
│     AlloopUuids.writeCharacteristic,                       │
│     bytes,                                                 │
│     withoutResponse: false,  // 需要响应                   │
│   );                                                       │
│                                                            │
│   // 3. 等待响应（超时5秒）                                 │
│   final responseCommand = AlloopCommand.getResponseCommand(│
│     packet.type,  // 0x40 -> 0xC0                          │
│   );                                                       │
│                                                            │
│   final response = await _waitForResponse(                 │
│     deviceId,                                              │
│     responseCommand,                                       │
│     timeout,                                               │
│   );                                                       │
│                                                            │
│   return response;                                         │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤4: FlutterBluePlusAdapter (适配器层)                    │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ Future<void> writeCharacteristic(                          │
│   String deviceId,                                         │
│   String serviceUuid,                                      │
│   String characteristicUuid,                               │
│   List<int> value,                                         │
│   {bool withoutResponse}                                   │
│ ) async {                                                  │
│   try {                                                    │
│     final device = BluetoothDevice.fromId(deviceId);       │
│     final services = await device.discoverServices();      │
│     final characteristic = _findCharacteristic(            │
│       services,                                            │
│       serviceUuid,                                         │
│       characteristicUuid,                                  │
│     );                                                     │
│                                                            │
│     // 写入数据                                            │
│     await characteristic.write(                            │
│       value,                                               │
│       withoutResponse: withoutResponse,                    │
│     );                                                     │
│   } on FlutterBluePlusException catch (e) {                │
│     throw _convertException(e, deviceId: deviceId);        │
│   }                                                        │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤5: flutter_blue_plus (依赖层)                           │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ 通过 BLE 协议栈发送数据到设备                               │
└────────────────────────────────────────────────────────────┘
    ↓
  [设备端]
```

#### 2.5.3 接收数据流程（上行：设备 → APP）

设备响应后的数据流向：

```
  [设备端]
    ↓ 发送响应和数据分包
┌────────────────────────────────────────────────────────────┐
│ 步骤1: flutter_blue_plus (依赖层)                           │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ 通过 BLE 协议栈接收设备通知数据                             │
│ onValueReceived 事件触发                                   │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤2: FlutterBluePlusAdapter (适配器层)                    │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ Stream<List<int>> subscribeToCharacteristic(               │
│   String deviceId,                                         │
│   String serviceUuid,                                      │
│   String characteristicUuid,                               │
│ ) {                                                        │
│   final characteristic = _findCharacteristic(...);         │
│                                                            │
│   // 订阅通知                                              │
│   await characteristic.setNotifyValue(true);               │
│                                                            │
│   // 返回数据流                                            │
│   return characteristic.onValueReceived.map((bytes) {      │
│     return bytes;  // List<int>                            │
│   });                                                      │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓ 原始字节流
┌────────────────────────────────────────────────────────────┐
│ 步骤3: AlloopProtocolHandler (核心层)                       │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ // 在初始化时订阅通知                                       │
│ void _initNotifications(String deviceId) {                 │
│   _adapter.subscribeToCharacteristic(                      │
│     deviceId,                                              │
│     AlloopUuids.ringService,                               │
│     AlloopUuids.notifyCharacteristic,                      │
│   ).listen((bytes) {                                       │
│     // 1. 解码数据包                                       │
│     final packet = AlloopPacket.fromBytes(bytes);          │
│     if (packet == null) {                                  │
│       // BCC 校验失败，丢弃                                 │
│       return;                                              │
│     }                                                      │
│                                                            │
│     // 2. 根据命令类型分发                                  │
│     _handleReceivedPacket(deviceId, packet);               │
│   });                                                      │
│ }                                                          │
│                                                            │
│ void _handleReceivedPacket(                                │
│   String deviceId,                                         │
│   AlloopPacket packet,                                     │
│ ) {                                                        │
│   // 判断是响应还是主动上报                                 │
│   if (AlloopCommand.isResponseCommand(packet.type)) {      │
│     // 响应指令：触发等待的 Future                          │
│     _responseCompleter[packet.type]?.complete(             │
│       AlloopResponse.fromPacket(packet),                   │
│     );                                                     │
│   } else {                                                 │
│     // 主动上报：分发到对应的 Stream                        │
│     _notificationController.add(                           │
│       AlloopResponse.fromPacket(packet),                   │
│     );                                                     │
│   }                                                        │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓ 解码后的数据包
┌────────────────────────────────────────────────────────────┐
│ 步骤4: PacketFragmentHandler (核心层)                       │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ // 历史数据同步服务监听通知流                               │
│ Stream<HistoryMeasurement> _listenHistoryData() {          │
│   return _protocolHandler                                  │
│     .listenToDevice(deviceId)                              │
│     .where((response) =>                                   │
│       response.type == AlloopCommand.historyMeasurementsSync│
│     )                                                      │
│     .asyncMap((response) async {                           │
│       // 1. 提取分包信息                                   │
│       final packCount = response.content[0];               │
│       final frameTotal = response.content[1];              │
│       final frameSeq = response.content[2];                │
│       final data = response.content.sublist(3);            │
│                                                            │
│       // 2. 处理分包                                       │
│       final completeData = _fragmentHandler.processFragment│
│         packCount: packCount,                              │
│         frameTotal: frameTotal,                            │
│         frameSeq: frameSeq,                                │
│         data: data,                                        │
│       );                                                   │
│                                                            │
│       // 3. 如果所有分片都接收完成，解析数据                 │
│       if (completeData != null) {                          │
│         return _parseHistoryMeasurement(completeData);     │
│       }                                                    │
│                                                            │
│       return null;  // 分片未完成，继续等待                 │
│     })                                                     │
│     .where((data) => data != null);                        │
│ }                                                          │
│                                                            │
│ // PacketFragmentHandler.processFragment()                 │
│ List<int>? processFragment({                               │
│   required int packCount,                                  │
│   required int frameTotal,                                 │
│   required int frameSeq,                                   │
│   required List<int> data,                                 │
│ }) {                                                       │
│   // 获取或创建缓冲区                                       │
│   final buffer = _buffers.putIfAbsent(                     │
│     packCount,                                             │
│     () => _PacketBuffer(frameTotal),                       │
│   );                                                       │
│                                                            │
│   // 添加分片                                              │
│   buffer.addFrame(frameSeq, data);                         │
│                                                            │
│   // 检查是否完成                                          │
│   if (buffer.isComplete) {                                 │
│     _buffers.remove(packCount);                            │
│     return buffer.getData();  // 返回完整数据               │
│   }                                                        │
│                                                            │
│   return null;  // 未完成                                  │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓ 完整的历史数据
┌────────────────────────────────────────────────────────────┐
│ 步骤5: HistoryDataSyncService (核心层)                      │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ // 解析历史测量数据                                         │
│ HistoryMeasurement _parseHistoryMeasurement(               │
│   List<int> data,                                          │
│ ) {                                                        │
│   // 根据协议定义解析字节                                   │
│   final timestamp = _parseUint32(data, 0);                 │
│   final heartRate = data[4];                               │
│   final spo2 = data[5];                                    │
│   final temperature = _parseFloat(data, 6);                │
│   // ... 更多字段                                          │
│                                                            │
│   return HistoryMeasurement(                               │
│     timestamp: DateTime.fromMillisecondsSinceEpoch(        │
│       timestamp * 1000,                                    │
│     ),                                                     │
│     heartRate: heartRate,                                  │
│     spo2: spo2,                                            │
│     temperature: temperature,                              │
│     // ...                                                 │
│   );                                                       │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
    ↓ 解析后的对象
┌────────────────────────────────────────────────────────────┐
│ 步骤6: AlloopDevice (外部API层)                             │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ // syncHistory() 方法返回结果                               │
│ return measurements;                                       │
└────────────────────────────────────────────────────────────┘
    ↓
┌────────────────────────────────────────────────────────────┐
│ 步骤7: 业务层 (User App)                                    │
│ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│ final measurements = await device.syncHistory(...);        │
│ // 使用数据                                                │
│ for (final m in measurements) {                            │
│   print('时间: ${m.timestamp}');                            │
│   print('心率: ${m.heartRate} bpm');                        │
│   print('血氧: ${m.spo2}%');                                │
│ }                                                          │
└────────────────────────────────────────────────────────────┘
```

#### 2.5.4 时序图

```
用户      AlloopDevice    HistorySyncService   ProtocolHandler   FragmentHandler   Adapter      设备
 │             │                  │                   │                │             │          │
 │─syncHistory→│                  │                   │                │             │          │
 │             │                  │                   │                │             │          │
 │             │─syncHistoryMeasurements             │                │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │─sendCommand(0x40)→│                │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │─writeCharacteristic          │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │                │             │─发送0x40→│
 │             │                  │                   │                │             │          │
 │             │                  │                   │←waitForResponse│             │          │
 │             │                  │                   │    (0xC0)      │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │                │             │←收到0xC0─│
 │             │                  │                   │                │             │   响应   │
 │             │                  │                   │                │             │          │
 │             │                  │                   │←onValueReceived│             │          │
 │             │                  │                   │   [bytes]      │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │─decode packet─→│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │←response(total=100)          │          │
 │             │                  │                   │                │             │          │
 │             │                  │←response(total=100)               │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │─listenHistoryData→│                │             │          │
 │             │                  │   (等待分包)       │                │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │                │             │←分包1───│
 │             │                  │                   │←onValueReceived│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │─processFragment│             │          │
 │             │                  │                   │   (pack=0,     │             │          │
 │             │                  │                   │    total=3,    │             │          │
 │             │                  │                   │    seq=0)      │             │          │
 │             │                  │                   │                │─缓存分片0──→│          │
 │             │                  │                   │←null(未完成)───│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │                │             │←分包2───│
 │             │                  │                   │←onValueReceived│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │─processFragment│             │          │
 │             │                  │                   │   (seq=1)      │             │          │
 │             │                  │                   │                │─缓存分片1──→│          │
 │             │                  │                   │←null(未完成)───│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │                │             │←分包3───│
 │             │                  │                   │←onValueReceived│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │                   │─processFragment│             │          │
 │             │                  │                   │   (seq=2)      │             │          │
 │             │                  │                   │                │─缓存分片2──→│          │
 │             │                  │                   │                │─重组完成───→│          │
 │             │                  │                   │←completeData───│             │          │
 │             │                  │                   │                │             │          │
 │             │                  │←parsedData─────────│                │             │          │
 │             │                  │  (HistoryMeasurement)              │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │  onProgress(1, 100)                │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │  ... 继续接收剩余数据 ...           │             │          │
 │             │                  │                   │                │             │          │
 │             │                  │  onProgress(100, 100)              │             │          │
 │             │                  │                   │                │             │          │
 │             │←measurements[100]│                   │                │             │          │
 │             │                  │                   │                │             │          │
 │←result──────│                  │                   │                │             │          │
 │             │                  │                   │                │             │          │
```

#### 2.5.5 关键要点

1. **异步非阻塞**：发送指令后通过 Future 等待响应，不阻塞其他操作

2. **分包处理**：
   - 通过 `PacketFragmentHandler` 自动重组分片数据
   - 支持多设备并发分包处理
   - 自动处理丢包和超时

3. **流式处理**：
   - 使用 Stream 处理设备通知
   - 支持实时进度回调
   - 可以随时取消监听

4. **错误处理**：
   - BCC 校验失败自动丢弃
   - 超时自动重试
   - 异常向上传递并转换

5. **双向通信**：
   - 下行：Write Characteristic（发送指令）
   - 上行：Notify Characteristic（接收数据）
   - 两个通道互不干扰

---

## 3. 核心模块

### 3.1 蓝牙状态管理器 (BleStateManager)

#### 职责
- 监听蓝牙适配器状态
- 检查蓝牙可用性
- 管理权限请求

#### 接口定义
```dart
abstract class BleStateManager {
  /// 适配器状态流
  Stream<BleAdapterState> get stateStream;

  /// 当前状态
  BleAdapterState get currentState;

  /// 检查蓝牙是否可用
  Future<bool> get isBluetoothAvailable;

  /// 请求蓝牙权限
  Future<bool> requestPermissions();

  /// 初始化
  Future<void> initialize();

  /// 释放资源
  Future<void> dispose();
}

enum BleAdapterState {
  unknown,      // 未知
  unavailable,  // 不可用
  unauthorized, // 未授权
  turningOn,    // 开启中
  on,           // 已开启
  turningOff,   // 关闭中
  off,          // 已关闭
}
```

### 3.2 设备扫描管理器 (BleDeviceScanner)

#### 职责
- 扫描蓝牙设备
- 过滤设备（UUID、RSSI）
- 设备去重
- 管理扫描状态

#### 核心功能
```dart
abstract class BleDeviceScanner {
  /// 扫描到的设备流（累积列表）
  Stream<List<BleDevice>> get scannedDevicesStream;

  /// 新发现的设备流（实时）
  Stream<BleDevice> get deviceDiscoveredStream;

  /// 是否正在扫描
  bool get isScanning;

  /// 开始扫描
  Future<void> startScan([BleScanConfig? config]);

  /// 停止扫描
  Future<void> stopScan();

  /// 清除已扫描设备列表
  void clearScannedDevices();

  /// 释放资源
  Future<void> dispose();
}

class BleScanConfig {
  final List<String> serviceUuids;  // 服务 UUID 过滤
  final Duration timeout;            // 超时时间
  final bool allowDuplicates;        // 是否允许重复
  final int? rssiThreshold;          // RSSI 阈值
}
```

#### 关键特性
- 自动去重（基于设备 ID）
- RSSI 信号强度过滤
- 超时自动停止
- 使用 StreamController 管理状态（不使用第三方状态管理库）

### 3.3 设备管理器 (BleDeviceManager)

#### 职责
- 设备实例管理
- 设备连接与断开
- 连接状态管理
- 自动重连机制
- 多设备并发连接支持

#### 核心功能
```dart
/// 设备管理器
///
/// 管理所有设备实例，提供设备级别的操作
/// 支持多设备并发连接（最多 7 个设备）
abstract class BleDeviceManager {
  /// 获取设备实例
  ///
  /// [deviceId] 设备 ID
  ///
  /// 如果设备不存在则创建新实例
  /// 这是核心方法，支持 device.method() 调用方式
  AlloopDevice getDevice(String deviceId);

  /// 所有设备的连接状态流
  Stream<Map<String, BleConnectionState>> get connectionStatesStream;

  /// 获取指定设备的连接状态流
  Stream<BleConnectionState> getDeviceConnectionStateStream(String deviceId);

  /// 已连接设备列表流
  Stream<List<AlloopDevice>> get connectedDevicesStream;

  /// 已连接设备列表
  List<AlloopDevice> get connectedDevices;

  /// 连接设备
  ///
  /// [deviceId] 设备 ID
  /// [config] 连接配置
  ///
  /// 内部会调用：getDevice(deviceId).connect(config)
  Future<void> connectDevice(String deviceId, {BleConnectionConfig? config});

  /// 断开设备连接
  ///
  /// [deviceId] 设备 ID
  ///
  /// 内部会调用：getDevice(deviceId).disconnect()
  Future<void> disconnectDevice(String deviceId);

  /// 检查设备是否已连接
  ///
  /// [deviceId] 设备 ID
  bool isDeviceConnected(String deviceId);

  /// 断开所有设备
  Future<void> disconnectAll();

  /// 移除设备实例（释放资源）
  ///
  /// [deviceId] 设备 ID
  ///
  /// 会先断开连接，然后移除设备实例
  Future<void> removeDevice(String deviceId);

  /// 释放资源
  Future<void> dispose();
}

class BleConnectionConfig {
  final Duration timeout;           // 连接超时
  final bool autoReconnect;         // 是否自动重连
  final int maxRetryCount;          // 最大重连次数
  final Duration retryInterval;     // 重连间隔
  final int mtuSize;                // MTU 大小

  const BleConnectionConfig({
    this.timeout = const Duration(seconds: 15),
    this.autoReconnect = true,
    this.maxRetryCount = 3,
    this.retryInterval = const Duration(seconds: 5),
    this.mtuSize = 512,
  });
}

enum BleConnectionState {
  disconnected,  // 已断开
  connecting,    // 连接中
  connected,     // 已连接
  disconnecting, // 断开连接中
  failed,        // 连接失败
}
```

#### 设计理念

**设备实例管理**：

`BleDeviceManager` 维护一个设备实例池，通过 `getDevice(deviceId)` 方法提供设备实例：

```dart
class BleDeviceManagerImpl implements BleDeviceManager {
  // 设备实例池
  final Map<String, AlloopDevice> _devices = {};

  @override
  AlloopDevice getDevice(String deviceId) {
    // 如果设备已存在，直接返回
    if (_devices.containsKey(deviceId)) {
      return _devices[deviceId]!;
    }

    // 创建新的设备实例
    final device = AlloopDeviceImpl(
      id: deviceId,
      connectionManager: this,
      protocolHandler: _protocolHandler,
      authManager: _authManager,
      // ... 其他依赖
    );

    _devices[deviceId] = device;
    return device;
  }

  @override
  Future<void> connectDevice(String deviceId, {BleConnectionConfig? config}) {
    // 委托给设备实例
    return getDevice(deviceId).connect(config);
  }

  @override
  Future<void> disconnectDevice(String deviceId) {
    // 委托给设备实例
    return getDevice(deviceId).disconnect();
  }

  // ... 其他方法
}
```

**两种调用方式的实现**：

```dart
// 方式1: 通过设备实例调用（推荐）
final device = deviceManager.getDevice(deviceId);
await device.connect();
await device.authorize(macAddress);
final measurements = await device.syncHistory(HistoryType.measurements);

// 方式2: 通过管理器便捷方法调用
await deviceManager.connectDevice(deviceId);
await deviceManager.authorizeDevice(deviceId, macAddress);
final measurements = await deviceManager.syncHistoryData(deviceId, HistoryType.measurements);

// 两种方式本质相同，便捷方法内部调用设备实例方法
```

#### 关键特性
- **设备实例池管理**：自动创建和缓存设备实例
- **连接超时机制**：可配置连接超时时间
- **自动重连**：可配置重试次数和重连间隔
- **连接池管理**：支持最多 7 个并发连接（BLE 标准限制）
- **MTU 自动协商**：连接成功后自动协商 MTU
- **意外断连检测**：监听连接状态，处理意外断开
- **资源管理**：自动清理断开的设备资源

### 3.4 授权管理器 (AlloopAuthManager)

#### 职责
- 设备授权流程控制
- 密钥交互（KS密钥、HashedId3计算）
- SM3哈希算法实现
- 授权状态管理
- 设备信息同步（授权成功后）

#### 核心功能
```dart
/// Alloop 授权管理器
///
/// 根据协议 5.7 蓝牙交互流程和 7.1 授权指令
/// 设备连接后必须先完成授权才能进行后续操作
abstract class AlloopAuthManager {
  /// 执行完整的授权流程
  ///
  /// [deviceId] 设备ID
  /// [macAddress] 设备MAC地址(用于计算公钥)
  ///
  /// 返回授权成功后的设备状态信息
  ///
  /// 授权流程：
  /// 1. Step0: APP请求随机密钥KS
  /// 2. HR生成随机密钥KS后发送给APP
  /// 3. APP根据HR的公钥和KS做HASH运算，得到HashedId3
  /// 4. Step1: APP发送HashedId3给HR
  /// 5. HR验证HashedId3是否正确，正确返回授权成功及设备状态
  Future<AuthResponse> authorize(
    String deviceId,
    String macAddress,
  );

  /// 获取授权状态
  Future<bool> isAuthorized(String deviceId);

  /// 清除授权状态（断开连接时调用）
  void clearAuthState(String deviceId);
}

/// 授权响应
///
/// 包含授权结果和设备完整状态信息
class AuthResponse {
  final bool success;              // 授权是否成功
  final int batteryLevel;          // 电量等级: 0~100%
  final DeviceState deviceState;   // 设备状态
  final int steps;                 // 当前累计步数
  final double tempA;              // 温度A (℃)
  final double tempB;              // 温度B (℃)
  final double tempC;              // 温度C (℃)
  final double tempD;              // 温度D (℃)
  final bool isEcoMode;            // 是否节能模式
  final bool isOsaMeasuring;       // 是否OSA测量中
  final int volt;                  // 电池电压(mV)
  final bool hasDebugInfo;         // 是否包含debug信息
  final int ringSize;              // 指环尺寸: 6-14
  final int gender;                // 用户性别: 1=男,2=女,3=其他
  final int age;                   // 年龄
  final int weight;                // 体重(kg)
  final int height;                // 身高(cm)
  final HistoryDataFlags historyDataFlags; // 历史数据标志位
  final int mtu;                   // 指环端的MTU
  final int curUTC;                // 当前UTC时间戳
}
```

#### 关键特性
- **两步授权流程**：严格按照协议5.7交互流程执行
- **SM3哈希算法**：使用国密SM3算法计算HashedId3
- **公钥计算**：MAC地址最后3字节异或（0xee ^ 0x15 ^ 0x00）
- **一次性信息同步**：授权成功后同步获取完整设备状态，减少后续指令交互
- **授权状态缓存**：缓存已授权设备，避免重复授权

#### 使用说明
根据协议5.7蓝牙交互流程：
```
扫描设备 → 连接设备 → 授权设备 → 数据交互
```

**授权是必须步骤**，未授权的设备无法进行后续的数据读取、参数设置等操作。

---

### 3.5 Alloop 协议处理器 (AlloopProtocolHandler)

#### 职责
- Alloop 数据包编解码
- 命令发送与响应接收
- 协议状态管理
- 通知数据处理

#### 核心功能
```dart
abstract class AlloopProtocolHandler {
  /// 发送命令并等待响应
  Future<AlloopResponse> sendCommand(
    String deviceId,
    AlloopPacket packet, {
    Duration timeout = const Duration(seconds: 5),
  });

  /// 发送命令（不等待响应）
  Future<void> sendCommandWithoutResponse(
    String deviceId,
    AlloopPacket packet,
  );

  /// 监听设备通知数据
  Stream<AlloopResponse> listenToDevice(String deviceId);

  /// 启用通知
  Future<void> enableNotifications(String deviceId);

  /// 禁用通知
  Future<void> disableNotifications(String deviceId);
}
```

#### Alloop 协议规范
详见 [4. Alloop 协议实现](#4-alloop-协议实现)

---

### 3.6 分包数据处理器 (PacketFragmentHandler)

#### 职责
- PPG、ACC、陀螺仪等实时数据的分包接收
- 分片数据缓存和重组
- 数据完整性验证
- 丢包检测和处理

#### 核心功能
```dart
/// 分包数据处理器
///
/// 用于处理 PPG、ACC、Gyro、四元数等实时数据的分包传输
/// 根据协议 7.12-7.15 节
abstract class PacketFragmentHandler {
  /// 处理分包数据
  ///
  /// [packCount] 数据包计数(持续递增)
  /// [frameTotal] 每个数据包的总帧数
  /// [frameSeq] 当前帧的序号
  /// [data] 帧数据
  ///
  /// 返回完整数据(所有分片接收完成),否则返回 null
  List<int>? processFragment({
    required int packCount,
    required int frameTotal,
    required int frameSeq,
    required List<int> data,
  });

  /// 清除过期缓冲区
  ///
  /// [timeout] 超时时间，超过此时间未完成的分包将被清除
  void clearOldBuffers(Duration timeout);

  /// 获取丢失的帧序号列表
  ///
  /// [packCount] 数据包计数
  /// 返回丢失的帧序号列表，用于请求重传
  List<int> getMissingFrames(int packCount);

  /// 重置处理器状态
  void reset();
}
```

#### 数据分包格式

根据协议 7.12-7.15 节，实时数据采用分包传输机制：

```
┌─────────────┬──────────────┬──────────────┬──────────┐
│ Pack Count  │ Frame Total  │  Frame Seq   │   Data   │
│   (1 byte)  │   (1 byte)   │   (1 byte)   │  (N bytes)│
└─────────────┴──────────────┴──────────────┴──────────┘
```

- **Pack Count**：数据包计数，持续递增（0-255循环）
- **Frame Total**：当前数据包的总帧数
- **Frame Seq**：当前帧的序号（0 ~ FrameTotal-1）
- **Data**：帧数据内容

#### 关键特性
- **自动重组**：自动将分片数据按序号重组为完整数据
- **缓冲管理**：为每个PackCount维护独立的缓冲区
- **超时清理**：自动清除长时间未完成的分包数据，防止内存泄漏
- **丢包检测**：检测并报告丢失的帧，支持重传机制
- **线程安全**：支持多设备并发分包处理

#### 使用场景
- **实时PPG数据**（0x12）：心率、血氧传感器原始数据
- **实时ACC数据**（0x13）：三轴加速度传感器数据
- **实时陀螺仪数据**（0x14）：三轴陀螺仪数据
- **实时四元数数据**（0x18）：姿态四元数数据
- **历史数据同步**：大批量历史记录传输

#### 示例
```dart
final fragmentHandler = PacketFragmentHandlerImpl();

// 接收到分片数据
void onFragmentReceived(List<int> rawData) {
  final packCount = rawData[0];
  final frameTotal = rawData[1];
  final frameSeq = rawData[2];
  final data = rawData.sublist(3);

  // 处理分片
  final completeData = fragmentHandler.processFragment(
    packCount: packCount,
    frameTotal: frameTotal,
    frameSeq: frameSeq,
    data: data,
  );

  if (completeData != null) {
    // 所有分片接收完成，处理完整数据
    handleCompleteData(completeData);
  }
}

// 定期清理过期缓冲区
Timer.periodic(Duration(seconds: 30), (_) {
  fragmentHandler.clearOldBuffers(Duration(minutes: 5));
});
```

---

### 3.7 OTA 升级管理器 (OtaManager)

#### 职责
- OTA 升级流程控制
- 固件文件传输
- 升级进度跟踪
- 错误处理和重试

#### 核心功能
```dart
/// OTA 升级管理器
///
/// 根据协议第 8 章实现 OTA 升级流程
abstract class OtaManager {
  /// 执行 OTA 升级
  ///
  /// [deviceId] 当前设备 ID
  /// [gblFilePath] .gbl 固件文件路径
  /// [onProgress] 进度回调 (0.0-1.0)
  /// [onStateChange] 状态变化回调
  Future<void> performOta({
    required String deviceId,
    required String gblFilePath,
    void Function(double progress)? onProgress,
    void Function(OtaState state)? onStateChange,
  });

  /// 取消 OTA 升级
  Future<void> cancelOta();

  /// 获取 OTA 状态
  OtaState get currentState;
}

enum OtaState {
  idle,              // 空闲
  requesting,        // 发送 OTA 请求
  disconnecting,     // 等待设备断连
  scanning,          // 搜索 OTA 设备
  connecting,        // 连接 OTA 设备
  settingMtu,        // 设置 MTU
  starting,          // 开始升级
  transferring,      // 传输固件
  verifying,         // 验证固件
  completing,        // 完成升级
  success,           // 升级成功
  failed,            // 升级失败
  cancelled,         // 已取消
}
```

#### OTA 升级流程

根据协议第 8 章：

1. **发送 OTA 升级请求**：APP 通过 0x09 指令请求设备进入 OTA 模式
2. **设备重启**：设备断开连接，重启进入 OTA 模式，广播名变为 "xx_OTA"
3. **搜索 OTA 设备**：APP 搜索 OTA 设备（MAC 地址变为随机地址，但广播中包含原 MAC）
4. **连接 OTA 设备**：连接到 OTA 服务 (UUID: 1D14D6EE-FD63-4FA1-BFA4-8F47B42119F0)
5. **设置 MTU**：协商更大的 MTU (通常 512 字节)
6. **开始升级**：写入 0x00 到 OTA Control 通道
7. **传输固件**：分包写入 .gbl 文件到 OTA Data 通道
8. **完成升级**：写入 0x03 到 OTA Control 通道
9. **重启设备**：写入 0x04 到 OTA Control 通道或断开连接

#### 关键特性
- 自动 MAC 地址识别（从 OTA 广播中提取原 MAC）
- 分包传输优化（根据 MTU 自动分包）
- 断点续传支持
- 校验和验证
- 超时和重试机制

---

### 3.8 设备信息服务 (DeviceInfoService)

#### 职责
- 读取设备信息服务 (0x180A)
- 获取制造商、序列号、版本等信息
- 设备识别和验证

#### 核心功能
```dart
/// 设备信息服务
///
/// 根据协议 5.2 节 - Device Information Service
abstract class DeviceInfoService {
  /// 读取制造商名称
  Future<String> readManufacturerName(String deviceId);

  /// 读取序列号
  Future<String> readSerialNumber(String deviceId);

  /// 读取固件版本
  Future<String> readFirmwareVersion(String deviceId);

  /// 读取系统 ID (MAC 地址)
  Future<String> readSystemId(String deviceId);

  /// 读取硬件版本
  Future<String> readHardwareVersion(String deviceId);

  /// 读取所有设备信息
  Future<DeviceInfo> readAllInfo(String deviceId);
}

/// 设备信息
class DeviceInfo {
  final String manufacturerName;
  final String serialNumber;
  final String firmwareVersion;
  final String systemId;        // MAC 地址
  final String hardwareVersion;

  const DeviceInfo({
    required this.manufacturerName,
    required this.serialNumber,
    required this.firmwareVersion,
    required this.systemId,
    required this.hardwareVersion,
  });
}
```

---

### 3.9 历史数据同步服务 (HistoryDataSyncService)

#### 职责
- 历史测量数据同步
- 历史运动记录同步
- 历史活动信息同步
- 数据完整性验证

#### 核心功能
```dart
/// 历史数据同步服务
///
/// 根据协议 7.19-7.23 节
abstract class HistoryDataSyncService {
  /// 同步历史测量信息
  ///
  /// [deviceId] 设备 ID
  /// [onProgress] 进度回调 (已接收/总数)
  /// 返回历史测量数据列表
  Future<List<HistoryMeasurement>> syncHistoryMeasurements(
    String deviceId, {
    void Function(int received, int total)? onProgress,
  });

  /// 同步历史运动记录
  Future<List<HistorySportsRecord>> syncHistorySportsRecords(
    String deviceId, {
    void Function(int received, int total)? onProgress,
  });

  /// 同步历史活动信息
  Future<List<HistoryActivity>> syncHistoryActivities(
    String deviceId, {
    void Function(int received, int total)? onProgress,
  });

  /// 检查是否有历史数据
  Future<HistoryDataFlags> checkHistoryData(String deviceId);
}

/// 历史数据标志位
class HistoryDataFlags {
  final bool hasHistoryMeasurements;   // bit0: 历史心率血氧
  final bool hasHistoryActivities;     // bit1: 历史活动数据
  final bool hasHistorySportsRecords;  // bit2: 历史运动记录
  final bool hasTraceDebug;            // bit3: Trace Debug记录
  final bool hasOfflineOSA;            // bit4: 离线OSA记录
  final bool hasSportsFeatures;        // bit6: 运动特征记录

  const HistoryDataFlags({
    required this.hasHistoryMeasurements,
    required this.hasHistoryActivities,
    required this.hasHistorySportsRecords,
    required this.hasTraceDebug,
    required this.hasOfflineOSA,
    required this.hasSportsFeatures,
  });

  factory HistoryDataFlags.fromByte(int byte) {
    return HistoryDataFlags(
      hasHistoryMeasurements: (byte & 0x01) != 0,
      hasHistoryActivities: (byte & 0x02) != 0,
      hasHistorySportsRecords: (byte & 0x04) != 0,
      hasTraceDebug: (byte & 0x08) != 0,
      hasOfflineOSA: (byte & 0x10) != 0,
      hasSportsFeatures: (byte & 0x40) != 0,
    );
  }
}
```

---

## 4. Alloop 协议实现

### 4.1 协议概述

#### 服务 UUID
```dart
/// Alloop 蓝牙服务 UUID
///
/// 根据 Alloop 蓝牙协议规范第 5 章
class AlloopUuids {
  // ==================== Ring Service (主服务) ====================
  /// 主服务 UUID (Ring Service)
  /// 协议 5.3 节
  static const String ringService = '8327ad99-2d87-4a22-a8ce-6dd7971c0437';

  /// 写特征值 UUID（Write Characteristic - 发送命令 APP->HR）
  /// 属性: Write Without Response
  static const String writeCharacteristic = '8327ad98-2d87-4a22-a8ce-6dd7971c0437';

  /// 通知特征值 UUID（Notify Characteristic - 接收数据 HR->APP）
  /// 属性: Notify
  static const String notifyCharacteristic = '8327ad97-2d87-4a22-a8ce-6dd7971c0437';

  // 别名，向后兼容
  static const String primaryService = ringService;

  // ==================== Device Information Service ====================
  /// 设备信息服务 UUID
  /// 协议 5.2 节
  static const String deviceInfoService = '0000180A-0000-1000-8000-00805F9B34FB';

  /// 制造商名称特征值 UUID
  static const String manufacturerNameChar = '00002A29-0000-1000-8000-00805F9B34FB';

  /// 序列号特征值 UUID
  static const String serialNumberChar = '00002A25-0000-1000-8000-00805F9B34FB';

  /// 固件版本特征值 UUID
  static const String firmwareRevisionChar = '00002A26-0000-1000-8000-00805F9B34FB';

  /// 系统ID特征值 UUID (MAC地址)
  static const String systemIdChar = '00002A23-0000-1000-8000-00805F9B34FB';

  /// 硬件版本特征值 UUID
  static const String hardwareRevisionChar = '00002A27-0000-1000-8000-00805F9B34FB';

  // ==================== OTA Service ====================
  /// OTA升级服务 UUID
  /// 协议第 8 章
  static const String otaService = '1D14D6EE-FD63-4FA1-BFA4-8F47B42119F0';

  /// OTA控制特征值 UUID
  /// 属性: Write
  static const String otaControlChar = 'F7BF3564-FD63-4E53-88A4-5E37E0326063';

  /// OTA数据特征值 UUID
  /// 属性: Write, Write Without Response
  static const String otaDataChar = '984227F3-34FC-4045-A5D0-2C581F81A153';
}
```

### 4.2 数据包格式

根据 Alloop 蓝牙协议规范 5.8 指令交互说明：

**协议特点**：
- 去掉常见的 LEN 字段，降低功耗
- 通过每条命令的固定长度和 BCC 校验验证数据帧
- 异常直接过滤处理

```
┌──────┬────────┬──────┐
│ Type │Content │ BCC  │
│  1B  │   NB   │  1B  │
└──────┴────────┴──────┘
```

#### 字段说明
- **Type (1 字节)**：数据类型（命令码），具体定义见第 6 章应用指令集
- **Content (N 字节)**：数据内容，变长，具体定义见第 7 章应用指令定义
- **BCC (1 字节)**：异或校验，从 Type 到 Content 的所有字节异或

#### 重要说明
- **响应指令 ID = 请求指令 ID + 0x80**
  - 例如：授权指令 0x01 的响应为 0x81
- **标注 ★ 的指令必须等待应答包**，超时时间 5 秒
- **如果超时未收到应答**，指令需要重发
- **数据模式为大端模式**（高位在前）
- **方向说明**：上行为 HK 设备端上传数据给 APP 端，下行为 APP 端下发数据给 HK 设备端

#### BCC 校验计算
```dart
/// 计算 BCC 校验：异或校验
///
/// BCC (Block Check Character) = 所有字节异或
/// 从 Type 到 Content 的所有字节进行异或运算
int calculateBCC(List<int> bytes) {
  int bcc = 0;
  for (final byte in bytes) {
    bcc ^= byte;
  }
  return bcc & 0xFF;
}
```

#### 数据包类实现
```dart
/// Alloop 数据包
///
/// 根据协议 5.8 节数据包格式
class AlloopPacket {
  /// 数据类型(命令码) - 1字节
  final int type;

  /// 数据内容 - N字节(变长)
  final List<int> content;

  const AlloopPacket({
    required this.type,
    required this.content,
  });

  /// 编码为字节数组
  List<int> toBytes() {
    final bytes = <int>[type, ...content];
    final bcc = calculateBCC(bytes);
    return [...bytes, bcc];
  }

  /// 从字节数组解码
  static AlloopPacket? fromBytes(List<int> bytes) {
    if (bytes.length < 2) return null; // 至少 Type + BCC

    final dataBytes = bytes.sublist(0, bytes.length - 1);
    final receivedBCC = bytes.last;
    final calculatedBCC = calculateBCC(dataBytes);

    // BCC 校验失败
    if (receivedBCC != calculatedBCC) return null;

    return AlloopPacket(
      type: bytes[0],
      content: bytes.sublist(1, bytes.length - 1),
    );
  }

  /// 计算 BCC 校验
  static int calculateBCC(List<int> bytes) {
    int bcc = 0;
    for (final byte in bytes) {
      bcc ^= byte;
    }
    return bcc & 0xFF;
  }
}
```

#### MTU 限制与分包策略

**MTU (Maximum Transmission Unit)** 是 BLE 一次传输的最大数据量。

- **默认 MTU**：23 字节（实际可用 20 字节，因为有 3 字节协议头）
- **协商 MTU**：SDK 会在连接时尝试协商更大的 MTU（通常为 512 字节）
- **实际可用**：MTU - 3 字节（ATT 协议头）

**分包策略**：
1. **小数据包（< MTU - 6）**：直接发送，不分包
2. **大数据包（>= MTU - 6）**：需要分包发送

```dart
/// 数据分包发送
class PacketFragmenter {
  /// 将大数据包分片
  ///
  /// [data] 原始数据
  /// [mtu] 当前 MTU 大小
  /// [returns] 分片列表
  static List<AlloopPacket> fragment(List<int> data, int mtu) {
    // 计算单个分片的最大负载
    // MTU - ATT头(3) - 帧头(2) - 长度(2) - 命令(1) - 校验(1) = MTU - 9
    final maxPayloadPerFragment = mtu - 9;

    if (data.length <= maxPayloadPerFragment) {
      // 无需分包
      return [AlloopPacket(
        command: AlloopCommand.dataTransfer,
        payload: data,
      )];
    }

    // 需要分包
    final fragments = <AlloopPacket>[];
    var offset = 0;

    while (offset < data.length) {
      final remaining = data.length - offset;
      final chunkSize = remaining > maxPayloadPerFragment
          ? maxPayloadPerFragment
          : remaining;

      final chunk = data.sublist(offset, offset + chunkSize);
      fragments.add(AlloopPacket(
        command: AlloopCommand.dataTransfer,
        payload: chunk,
      ));

      offset += chunkSize;
    }

    return fragments;
  }

  /// 重组分片数据
  static List<int> reassemble(List<AlloopPacket> fragments) {
    final buffer = <int>[];
    for (final fragment in fragments) {
      buffer.addAll(fragment.payload);
    }
    return buffer;
  }
}
```

**使用示例**：
```dart
// 发送大数据
Future<void> sendLargeData(String deviceId, List<int> data) async {
  final mtu = await _adapter.requestMtu(deviceId, 512);
  final fragments = PacketFragmenter.fragment(data, mtu);

  for (final fragment in fragments) {
    await protocolHandler.sendCommandWithoutResponse(deviceId, fragment);
    // 添加小延迟，避免数据丢失
    await Future.delayed(Duration(milliseconds: 10));
  }
}
```

### 4.3 命令定义

根据 Alloop 蓝牙协议规范第 6 章应用指令集和第 7 章应用指令定义：

```dart
/// Alloop 协议命令定义
///
/// 根据协议第 6 章，完整包含所有指令
/// 标注 ★ 的指令需要等待应答，超时时间 5 秒
class AlloopCommand {
  // ==================== 6.1 数据请求指令 (下行) ====================

  /// ★ 授权指令 (Authorization)
  /// 下行: 0x01, 上行: 0x81
  /// APP与设备通过授权指令交互密钥和加密信息
  static const int authRequest = 0x01;
  static const int authResponse = 0x81;

  /// ★ 工作模式设置指令 (WorkModeSet)
  /// 下行: 0x02, 上行: 0x82
  static const int workModeSet = 0x02;
  static const int workModeSetResponse = 0x82;

  /// ★ 绑定请求指令 (BindRequest)
  /// 下行: 0x03, 上行: 0x83
  static const int bindRequest = 0x03;
  static const int bindResponse = 0x83;

  /// ★ 参数请求指令 (ParamRequest)
  /// 下行: 0x04, 上行: 0x84
  static const int paramRequest = 0x04;
  static const int paramResponse = 0x84;

  /// ★ 参数设置指令 (ParamSetting)
  /// 下行: 0x05, 上行: 0x85
  static const int paramSet = 0x05;
  static const int paramSetResponse = 0x85;

  /// ★ 启动测量指令 (StartMeasureRequest)
  /// 下行: 0x06, 上行: 0x86
  static const int startMeasure = 0x06;
  static const int startMeasureResponse = 0x86;

  /// ★ 设备状态请求指令 (DeviceStatusRequest)
  /// 下行: 0x07, 上行: 0x87
  static const int deviceStatusRequest = 0x07;
  static const int deviceStatusResponse = 0x87;

  /// ★ 系统控制指令 (SysControlRequest)
  /// 下行: 0x08, 上行: 0x88
  static const int sysControl = 0x08;
  static const int sysControlResponse = 0x88;

  /// ★ OTA升级请求指令 (OTAUpdateRequest)
  /// 下行: 0x09, 上行: 0x89
  static const int otaRequest = 0x09;
  static const int otaResponse = 0x89;

  /// ★ 离线OSA数据请求指令 (Deprecated)
  /// 下行: 0x0A, 上行: 0x8A
  static const int offlineOsaRequest = 0x0A;
  static const int offlineOsaResponse = 0x8A;

  // ==================== 6.2 应用同步指令 (上行) ====================

  /// 设备状态同步 (DeviceStatusSync)
  /// 上行: 0x10, 下行: 0x90
  static const int deviceStatusSync = 0x10;
  static const int deviceStatusSyncAck = 0x90;

  /// 事件状态同步 (EventStatusSync)
  /// 上行: 0x11, 下行: 0x91
  static const int eventStatusSync = 0x11;
  static const int eventStatusSyncAck = 0x91;

  /// 实时PPG数据同步 (RT_PPGDataSync)
  /// 上行: 0x12, 下行: 0x92
  static const int rtPpgDataSync = 0x12;
  static const int rtPpgDataSyncAck = 0x92;

  /// 实时加速度数据同步 (RT_ACCDataSync)
  /// 上行: 0x13, 下行: 0x93
  static const int rtAccDataSync = 0x13;
  static const int rtAccDataSyncAck = 0x93;

  /// 实时陀螺仪数据同步 (RT_GyroDataSync)
  /// 上行: 0x14, 下行: 0x94
  static const int rtGyroDataSync = 0x14;
  static const int rtGyroDataSyncAck = 0x94;

  /// 实时测量结果同步 (RT_MeasurementsSync)
  /// 上行: 0x15, 下行: 0x95
  static const int rtMeasurementsSync = 0x15;
  static const int rtMeasurementsSyncAck = 0x95;

  /// 算法验证心率测量同步 (VerifyHRSync)
  /// 上行: 0x16, 下行: 0x96
  static const int verifyHRSync = 0x16;
  static const int verifyHRSyncAck = 0x96;

  /// 算法验证血氧同步 (VerifySPO2Sync)
  /// 上行: 0x17, 下行: 0x97
  static const int verifySPO2Sync = 0x17;
  static const int verifySPO2SyncAck = 0x97;

  /// 实时四元数数据同步 (RT_QuaternionSync)
  /// 上行: 0x18, 下行: 0x98
  static const int rtQuaternionSync = 0x18;
  static const int rtQuaternionSyncAck = 0x98;

  /// 历史心率同步 (Deprecated)
  /// 上行: 0x18, 下行: 0x98
  static const int historyHRSync = 0x18;
  static const int historyHRSyncAck = 0x98;

  /// 历史血氧同步 (Deprecated)
  /// 上行: 0x19, 下行: 0x99
  static const int historySPO2Sync = 0x19;
  static const int historySPO2SyncAck = 0x99;

  /// 定时运动同步 (Deprecated)
  /// 上行: 0x1B, 下行: 0x9B
  static const int timingSportsSync = 0x1B;
  static const int timingSportsSyncAck = 0x9B;

  /// ★ 历史活动信息同步 (Deprecated)
  /// 上行: 0x1C, 下行: 0x9C
  static const int historyActivitySyncOld = 0x1C;
  static const int historyActivitySyncOldAck = 0x9C;

  /// 历史测量信息同步 (Deprecated)
  /// 上行: 0x1E, 下行: 0x9E
  static const int historyMeasurementsSyncOld = 0x1E;
  static const int historyMeasurementsSyncOldAck = 0x9E;

  /// ★ 历史测量信息同步 (HistoryMeasurementsSync)
  /// 上行: 0x40, 下行: 0xC0
  static const int historyMeasurementsSync = 0x40;
  static const int historyMeasurementsSyncAck = 0xC0;

  /// ★ 历史运动记录同步 (HistorySportsRecordSync)
  /// 上行: 0x41, 下行: 0xC1
  static const int historySportsRecordSync = 0x41;
  static const int historySportsRecordSyncAck = 0xC1;

  /// 实时运动记录同步 (RT_SportsRecordSync)
  /// 上行: 0x42, 下行: 0xC2
  static const int rtSportsRecordSync = 0x42;
  static const int rtSportsRecordSyncAck = 0xC2;

  /// ★ 历史活动信息同步 (HistoryActivitySync)
  /// 上行: 0x43, 下行: 0xC3
  static const int historyActivitySync = 0x43;
  static const int historyActivitySyncAck = 0xC3;

  /// ★ 历史活动信息同步V2 (Deprecated - 仅适用于只有两个温度传感器的型号)
  /// 上行: 0x44, 下行: 0xC4
  static const int historyActivitySyncV2Old = 0x44;
  static const int historyActivitySyncV2OldAck = 0xC4;

  /// 离线OSA测量数据同步指令 (Deprecated)
  /// 上行: 0x45, 下行: 0xC5
  static const int osaOfflineSyncOld = 0x45;
  static const int osaOfflineSyncOldAck = 0xC5;

  /// 在线OSA测量数据同步指令 (Deprecated)
  /// 上行: 0x46, 下行: 0xC6
  static const int osaOnlineSync = 0x46;
  static const int osaOnlineSyncAck = 0xC6;

  /// ★ 历史活动信息同步V2 (HistoryActivitySyncV2)
  /// 仅适用于只有两个温度传感器的型号
  /// 上行: 0x47, 下行: 0xC7
  static const int historyActivitySyncV2 = 0x47;
  static const int historyActivitySyncV2Ack = 0xC7;

  /// 离线OSA测量数据同步指令 (OSAoffLineSync)
  /// 上行: 0x48, 下行: 0xC8
  static const int osaOfflineSync = 0x48;
  static const int osaOfflineSyncAck = 0xC8;

  /// ★ 自动运动特征同步指令 (AutoSportsFeatureSync)
  /// 上行: 0x4A, 下行: 0xCA
  static const int autoSportsFeatureSync = 0x4A;
  static const int autoSportsFeatureSyncAck = 0xCA;

  // ==================== 6.3 工厂模式指令 ====================

  /// 退出工厂模式指令
  /// 下行: 0x20, 上行: 0xA0
  static const int exitFactoryMode = 0x20;
  static const int exitFactoryModeAck = 0xA0;

  /// 进入船运指令
  /// 下行: 0x21, 上行: 0xA1
  static const int enterShippingMode = 0x21;
  static const int enterShippingModeAck = 0xA1;

  /// PPG测试指令
  /// 下行: 0x22, 上行: 0xA2
  static const int ppgTest = 0x22;
  static const int ppgTestAck = 0xA2;

  /// 加速度测试指令
  /// 下行: 0x23, 上行: 0xA3
  static const int accTest = 0x23;
  static const int accTestAck = 0xA3;

  /// LED测试指令
  /// 下行: 0x24, 上行: 0xA4
  static const int ledTest = 0x24;
  static const int ledTestAck = 0xA4;

  /// 陀螺仪指令 (Deprecated)
  /// 下行: 0x25, 上行: 0xA5
  static const int gyroTest = 0x25;
  static const int gyroTestAck = 0xA5;

  /// 电量检测指令
  /// 下行: 0x26, 上行: 0xA6
  static const int batteryTest = 0x26;
  static const int batteryTestAck = 0xA6;

  /// 烧码指令
  /// 下行: 0x27, 上行: 0xA7
  static const int burnCode = 0x27;
  static const int burnCodeAck = 0xA7;

  /// 验码指令
  /// 下行: 0x28, 上行: 0xA8
  static const int verifyCode = 0x28;
  static const int verifyCodeAck = 0xA8;

  /// 温度测试指令
  /// 下行: 0x29, 上行: 0xA9
  static const int tempTest = 0x29;
  static const int tempTestAck = 0xA9;

  /// 蓝牙载波测试指令
  /// 下行: 0x2A, 上行: 0xAA
  static const int bleCarrierTest = 0x2A;
  static const int bleCarrierTestAck = 0xAA;

  /// 充放电测试指令
  /// 下行: 0x2B, 上行: 0xAB
  static const int chargeDischargeTest = 0x2B;
  static const int chargeDischargeTestAck = 0xAB;

  /// 陀螺仪测试指令
  /// 下行: 0x2C, 上行: 0xAC
  static const int gyroTestNew = 0x2C;
  static const int gyroTestNewAck = 0xAC;

  /// 四元数测试指令
  /// 下行: 0x2D, 上行: 0xCD
  static const int quaternionTest = 0x2D;
  static const int quaternionTestAck = 0xCD;

  // ==================== 6.4 专项测试指令 ====================

  /// 功耗测试请求指令
  /// 下行: 0x30, 上行: 0xB0
  static const int powerConsumptionTest = 0x30;
  static const int powerConsumptionTestAck = 0xB0;

  // ==================== 6.5 调试Debug指令 ====================

  /// Debug Trace同步
  /// 上行: 0x50, 下行: 0xD0
  static const int debugTraceSync = 0x50;
  static const int debugTraceSyncAck = 0xD0;

  /// DebugTrace请求 (Deprecated)
  /// 下行: 0x55, 上行: 0xD5
  static const int debugTraceRequest = 0x55;
  static const int debugTraceRequestAck = 0xD5;

  /// 设备状态设置指令 (工厂模式下)
  /// 下行: 0x56, 上行: 0xD6
  static const int deviceStateSet = 0x56;
  static const int deviceStateSetAck = 0xD6;

  // ==================== 工具方法 ====================

  /// 判断指令是否需要等待应答
  /// 协议中标注 ★ 的指令需要等待应答(5秒超时)
  static bool requiresResponse(int command) {
    const requireResponseCommands = {
      authRequest,
      workModeSet,
      bindRequest,
      paramRequest,
      paramSet,
      startMeasure,
      deviceStatusRequest,
      sysControl,
      otaRequest,
      offlineOsaRequest,
      historyActivitySyncOld,
      historyMeasurementsSync,
      historySportsRecordSync,
      historyActivitySync,
      historyActivitySyncV2Old,
      historyActivitySyncV2,
      autoSportsFeatureSync,
    };
    return requireResponseCommands.contains(command);
  }

  /// 获取响应指令ID
  /// 响应指令 ID = 请求指令 ID + 0x80
  static int getResponseCommand(int command) {
    return command | 0x80;
  }

  /// 判断是否为响应指令
  static bool isResponseCommand(int command) {
    return (command & 0x80) != 0;
  }

  /// 获取请求指令ID(从响应指令)
  static int getRequestCommand(int responseCommand) {
    return responseCommand & 0x7F;
  }
}
```

### 4.4 分包数据处理

PPG、ACC、陀螺仪等实时数据有分包机制，需要特殊处理：

```dart
/// 数据分包处理器
///
/// 用于处理 PPG、ACC、Gyro、四元数等实时数据的分包传输
/// 协议 7.12-7.15 节
class PacketFragmentHandler {
  final Map<int, _PacketBuffer> _buffers = {};

  /// 处理分包数据
  ///
  /// [packCount] 数据包计数(持续递增)
  /// [frameTotal] 每个数据包的总帧数
  /// [frameSeq] 当前帧的序号
  /// [data] 帧数据
  ///
  /// 返回完整数据(所有分片接收完成),否则返回 null
  List<int>? processFragment({
    required int packCount,
    required int frameTotal,
    required int frameSeq,
    required List<int> data,
  }) {
    final buffer = _buffers.putIfAbsent(
      packCount,
      () => _PacketBuffer(frameTotal),
    );

    buffer.addFrame(frameSeq, data);

    if (buffer.isComplete) {
      _buffers.remove(packCount);
      return buffer.getData();
    }

    return null;
  }

  /// 清除过期缓冲区
  void clearOldBuffers(Duration timeout) {
    final now = DateTime.now();
    _buffers.removeWhere((_, buffer) =>
      now.difference(buffer.lastUpdate) > timeout
    );
  }

  /// 获取丢失的帧序号列表
  List<int> getMissingFrames(int packCount) {
    final buffer = _buffers[packCount];
    if (buffer == null) return [];

    final missing = <int>[];
    for (int i = 0; i < buffer.frameTotal; i++) {
      if (!buffer.frames.containsKey(i)) {
        missing.add(i);
      }
    }
    return missing;
  }
}

class _PacketBuffer {
  final int frameTotal;
  final Map<int, List<int>> frames = {};
  DateTime lastUpdate = DateTime.now();

  _PacketBuffer(this.frameTotal);

  void addFrame(int seq, List<int> data) {
    frames[seq] = data;
    lastUpdate = DateTime.now();
  }

  bool get isComplete => frames.length == frameTotal;

  List<int> getData() {
    final result = <int>[];
    for (int i = 0; i < frameTotal; i++) {
      result.addAll(frames[i] ?? []);
    }
    return result;
  }
}
```

### 4.5 设备状态和错误码

#### 设备状态枚举

```dart
/// 设备状态
///
/// 根据协议 7.7、7.10 节
enum DeviceState {
  bind(0x00, '绑定状态'),
  idle(0x01, '空闲状态'),
  wearing(0x02, '佩戴状态'),
  measuring(0x03, '测量状态'),
  inbox(0x04, '在仓状态'),
  factory(0x05, '工厂状态'),
  sports(0x06, '运动模式'),
  sleep(0x07, '睡眠状态');

  final int code;
  final String description;
  const DeviceState(this.code, this.description);

  static DeviceState fromCode(int code) {
    return DeviceState.values.firstWhere(
      (s) => s.code == code,
      orElse: () => DeviceState.idle,
    );
  }
}
```

#### 错误码体系

```dart
/// Alloop 协议错误码
///
/// 根据协议 7.11 节 - 事件状态同步
enum AlloopErrorCode {
  noError(0x00, '无错误'),

  // ==================== 充电相关错误 ====================
  chargeTempHigh(0x01, '充电温度过高(>42℃),暂停充电'),
  chargeTempLow(0x02, '充电温度过低(<0℃),暂停充电'),
  chargeTempVeryLow(0x03, '充电温度很低(0-10℃),慢速充电'),
  chargeTempLittleLow(0x04, '充电温度较低(10-18℃),慢速充电'),
  chargeContactPoor(0x05, '充电接触不良,暂停充电'),
  chargeOverDischarge(0x06, '充电过放,涓流充电'),
  chargeTempProtection(0x07, '充电温度过低,保持保护'),

  // ==================== 硬件故障 ====================
  batteryFault(0x10, '电池故障'),
  busFault(0x11, '通讯总线故障'),
  accSensorFault(0x12, '加速度传感器故障'),
  ppgSensorFault(0x13, 'PPG传感器故障'),
  powerMgmtFault(0x14, '电源管理故障'),
  tempSensorFault(0x15, '温度传感器故障'),

  // ==================== OTA相关 ====================
  otaTimeout(0x20, 'OTA升级超时'),
  otaVerifyFailed(0x21, 'OTA升级校验失败'),
  otaWriteFailed(0x22, 'OTA升级写入失败');

  final int code;
  final String message;
  const AlloopErrorCode(this.code, this.message);

  static AlloopErrorCode fromCode(int code) {
    return AlloopErrorCode.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AlloopErrorCode.noError,
    );
  }

  /// 是否为硬件故障
  bool get isHardwareFault => code >= 0x10 && code <= 0x15;

  /// 是否可恢复的错误
  bool get isRecoverable => !isHardwareFault;
}
```

#### 设备事件码

```dart
/// 设备事件码
///
/// 根据协议 7.11 节 - 事件状态同步
enum DeviceEvent {
  noEvent(0x00, '无事件'),

  // ==================== 运动事件 ====================
  sedentaryReminder(0x01, '久坐提醒'),
  sedentaryRelease(0x02, '久坐解除'),

  // ==================== 电量通知事件 ====================
  chargeComplete(0x11, '充电完成'),
  batteryLow20(0x12, '电量不足(10%-20%)'),
  batteryLow10(0x13, '电量不足(5%-10%)'),
  batteryLow5(0x14, '电量不足(0%-5%)'),

  // ==================== OSA错误 ====================
  osaLowBattery(0x20, 'OSA低电量无法启动'),
  osaStorageFull(0x21, 'OSA存储已满无法启动');

  final int code;
  final String message;
  const DeviceEvent(this.code, this.message);

  static DeviceEvent fromCode(int code) {
    return DeviceEvent.values.firstWhere(
      (e) => e.code == code,
      orElse: () => DeviceEvent.noEvent,
    );
  }
}
```

### 4.6 授权流程

> 授权管理器的接口定义和使用方法请参考 [3.4 授权管理器](#34-授权管理器-alloopauthmanager)

根据 Alloop 蓝牙协议规范 7.1 节，授权过程需要两步交互：

#### 4.6.1 授权流程说明

```
┌─────────┐                              ┌─────────┐
│   APP   │                              │   HR    │
└────┬────┘                              └────┬────┘
     │                                        │
     │  Step0: 请求随机密钥 KS                │
     │  ───────────────────────────────────> │
     │  Packet: [0x01, 0x00]                 │
     │                                        │
     │  Response: KS值                        │
     │  <─────────────────────────────────── │
     │  Packet: [0x81, 0x00, KS]             │
     │                                        │
     │  Step1: 发送 HashedId3                 │
     │  ───────────────────────────────────> │
     │  Packet: [0x01, 0x01, H1, H2, H3]     │
     │                                        │
     │  Response: 授权结果 + 设备状态信息      │
     │  <─────────────────────────────────── │
     │  Packet: [0x81, 0x01, Status, ...]    │
     │                                        │
```

#### 4.6.2 公钥计算

**公钥 = MAC 地址最后 3 字节的异或和**

示例：
```
MAC 地址: 84:fd:27:ee:15:00
公钥 = 0xee ^ 0x15 ^ 0x00 = 0xFB
```

#### 4.6.3 HashedId3 计算

**HashedId3 = SM3(公钥 || KS) 的前 3 字节**

示例：
```
公钥 = 0xFB
KS = 0x12

SM3(0xFB || 0x12) = {
    319cb9b9 9bbd1939 b9dfd75e baad0760
    139e55b8 519f8d54 735e26b7 94fea011
}

HashedId3 = 0x319cb9 (前3字节)
```

**注意**：需要使用国密 SM3 哈希算法，可使用 `pointycastle` 或其他加密库。

#### 4.6.4 授权响应数据格式

Step1 响应包含完整的设备状态信息（参考协议 7.1 节）：

| 字节位置 | 字节数 | 字段 | 说明 |
|---------|--------|------|------|
| 0 | 1 | ID | 0x81 |
| 1 | 1 | Step | 0x01 (Step1) |
| 2 | 1 | Status | 0x00=成功，其他=失败 |
| 3 | 1 | BatteryLevel | 电量 0~100% |
| 4 | 1 | DeviceState | 设备状态 |
| 5 | 3 | Steps | 累计步数 |
| 8 | 2 | TempA | 温度A (0.1℃) |
| 10 | 2 | TempB | 温度B (0.1℃) |
| 12 | 2 | TempC | 温度C (0.1℃) |
| 14 | 2 | TempD | 温度D (0.1℃) |
| 16 | 1 | measureInterval | 0x01=ECO模式 |
| 17 | 1 | MonitorStatus | 0x01=OSA测量中 |
| 18 | 1 | MonitorPlanStatus | 监测计划状态 |
| 19 | 2 | Volt | 电池电压(mV) |
| 21 | 1 | debugInfo | 0x01=包含debug信息 |
| 22 | 3 | one_IdacCode | PPG idac_Code信息 |
| 25 | 1 | ringsize | 指环尺寸 6-14 |
| 26 | 1 | gender | 1=男, 2=女, 3=其他 |
| 27 | 1 | age | 年龄 |
| 28 | 1 | weight | 体重(kg) |
| 29 | 1 | height | 身高(cm) |
| 30 | 1 | historyData | 历史数据标志位 |
| 31 | 1 | MTU | 指环端MTU |
| 32 | 4 | curUTC | UTC时间戳 |

#### 4.6.5 重要说明

1. **授权是必须步骤**：设备连接后必须先完成授权才能进行后续操作
2. **一次性信息同步**：授权成功后一次性返回所有设备状态，减少后续指令交互
3. **超时处理**：授权指令需要等待应答，超时时间 5 秒
4. **错误处理**：授权失败需要断开连接，检查 MAC 地址和密钥计算是否正确
5. **安全性**：使用国密 SM3 算法确保授权安全性

### 4.7 响应类型

```dart
abstract class AlloopResponse {
  final int command;
  final List<int> rawData;
}

/// 设备信息响应
class DeviceInfoResponse extends AlloopResponse {
  final String deviceName;
  final String firmwareVersion;
  final String hardwareVersion;
}

/// 设备状态响应
class DeviceStatusResponse extends AlloopResponse {
  final bool isRunning;
  final int batteryLevel;
  final int temperature;
}

/// 参数响应
class ParameterResponse extends AlloopResponse {
  final int parameterId;
  final List<int> value;
}

/// 数据确认响应
class DataAckResponse extends AlloopResponse {
  final bool success;
  final int sequenceNumber;
}

/// 错误响应
class ErrorResponse extends AlloopResponse {
  final int errorCode;
  final String errorMessage;
}
```

---

## 5. API 设计

> **注意**：完整的 API 定义请参考 [2.4 SDK 外部 API 层详细设计](#24-sdk-外部-api-层详细设计)
>
> 本章节主要说明 API 设计的理念和一些实现细节。

### 5.1 API 设计理念

**设计目标**：简洁统一的API，通过合理的默认值让简单场景简单，通过配置选项让复杂场景可行

**核心类**：
- `AlloopBlue`：SDK 主入口（单例），详见 [2.4.2 AlloopBlue API](#242-alloopblue-api)
- `AlloopDevice`：设备实例，详见 [2.4.3 AlloopDevice API](#243-alloopdevice-api)
- `AlloopBlueConfig`：SDK 配置类
- `BleConnectionConfig`：连接配置类

**API 层次**：

```
AlloopBlue (SDK 主入口)
├── [基础方法] - 单步操作
│   ├── initialize()
│   ├── startScan() / stopScan()
│   ├── getDevice(deviceId)  ← 核心方法
│   ├── connectDevice()
│   ├── authorizeDevice()
│   └── ...更多单步方法
└── [组合方法] - 多步骤合并
    ├── connectAndAuthorizeDevice()
    ├── quickStartDevice()
    └── scanAndConnectFirst()

AlloopDevice (设备实例)
├── [基础方法] - 单步操作
│   ├── connect() / disconnect()
│   ├── authorize()
│   ├── syncHistory()
│   └── ...更多方法
└── [组合方法] - 快捷操作
    ├── connectAndAuthorize()
    └── quickStart()
```

**简单场景示例**：

```dart
// 1. 初始化 SDK（使用默认配置）
await AlloopBlue.instance.initialize();

// 2. 使用组合方法快速连接并授权第一个设备
final device = await AlloopBlue.instance.scanAndConnectFirst(
  macAddress,
  deviceFilter: (d) => d.name.startsWith('Alloop'),
);

// 3. 设备已连接并授权，可直接使用
final measurements = await device.syncHistory(HistoryType.measurements);
```

**复杂场景示例**：

```dart
// 1. 自定义配置
await AlloopBlue.instance.initialize(
  AlloopBlueConfig(
    logLevel: LogLevel.debug,
    autoReconnect: true,
    maxReconnectAttempts: 5,
  ),
);

// 2. 自定义扫描
await AlloopBlue.instance.startScan(
  BleScanConfig(
    serviceUuids: [AlloopUuids.ringService],
    timeout: Duration(seconds: 30),
    rssiThreshold: -70,
  ),
);

// 3. 监听发现的设备
AlloopBlue.instance.deviceDiscoveredStream.listen((device) {
  print('发现设备: ${device.name}, RSSI: ${device.rssi}');
});

// 4. 获取设备实例并分步操作
final device = AlloopBlue.instance.getDevice(deviceId);
await device.connect(BleConnectionConfig(
  timeout: Duration(seconds: 20),
  autoReconnect: true,
));
final authResponse = await device.authorize(macAddress);
print('授权成功，电量: ${authResponse.batteryLevel}%');
```

---

### 5.2 调用方式选择指南

SDK 提供了三种调用方式，适用于不同场景：

#### 方式1：设备实例 + 组合方法（推荐用于快速开发）

```dart
final device = AlloopBlue.instance.getDevice(deviceId);
final result = await device.quickStart(macAddress);
// 一步完成：连接 + 授权 + 获取状态
```

**优点**：
- 代码最简洁
- 适合快速原型开发
- 错误处理统一

**适用场景**：
- 快速原型和测试
- 简单应用
- 标准流程操作

#### 方式2：设备实例 + 单步方法（推荐用于生产环境）

```dart
final device = AlloopBlue.instance.getDevice(deviceId);
await device.connect();
await device.authorize(macAddress);
final status = await device.getDeviceStatus();
// 分步执行，可插入自定义逻辑
```

**优点**：
- 灵活性高
- 可在中间步骤插入自定义逻辑
- 精细的错误处理

**适用场景**：
- 生产环境
- 复杂业务逻辑
- 需要状态管理的场景

#### 方式3：SDK 便捷方法（适合简单调用）

```dart
await AlloopBlue.instance.connectAndAuthorizeDevice(deviceId, macAddress);
final measurements = await AlloopBlue.instance.syncHistoryData(deviceId, HistoryType.measurements);
```

**优点**：
- 无需管理设备实例
- 适合单次操作

**适用场景**：
- 简单的一次性操作
- 工具类场景

---

### 5.3 配置类设计

#### AlloopBlueConfig - SDK 配置

```dart
class AlloopBlueConfig {
  final LogLevel logLevel;                    // 日志级别
  final bool autoReconnect;                   // 是否自动重连
  final int maxReconnectAttempts;             // 最大重连次数
  final Duration reconnectInterval;           // 重连间隔
  final Duration connectionTimeout;           // 连接超时
  final Duration commandTimeout;              // 命令超时

  const AlloopBlueConfig({
    this.logLevel = LogLevel.info,
    this.autoReconnect = true,
    this.maxReconnectAttempts = 3,
    this.reconnectInterval = const Duration(seconds: 5),
    this.connectionTimeout = const Duration(seconds: 15),
    this.commandTimeout = const Duration(seconds: 5),
  });

  /// 生产环境预设配置
  factory AlloopBlueConfig.production() => const AlloopBlueConfig(
    logLevel: LogLevel.warning,
    autoReconnect: true,
  );

  /// 调试环境预设配置
  factory AlloopBlueConfig.debug() => const AlloopBlueConfig(
    logLevel: LogLevel.debug,
    autoReconnect: false,  // 调试时关闭自动重连
  );
}
```

#### BleConnectionConfig - 连接配置

```dart
class BleConnectionConfig {
  final Duration timeout;                     // 连接超时
  final bool autoReconnect;                   // 是否自动重连
  final int maxRetryCount;                    // 最大重试次数
  final Duration retryInterval;               // 重试间隔
  final int mtuSize;                          // MTU 大小

  const BleConnectionConfig({
    this.timeout = const Duration(seconds: 15),
    this.autoReconnect = true,
    this.maxRetryCount = 3,
    this.retryInterval = const Duration(seconds: 5),
    this.mtuSize = 512,
  });
}
```

#### BleScanConfig - 扫描配置

```dart
class BleScanConfig {
  final List<String> serviceUuids;            // 服务 UUID 过滤
  final Duration timeout;                     // 扫描超时
  final bool allowDuplicates;                 // 是否允许重复
  final int? rssiThreshold;                   // RSSI 阈值

  const BleScanConfig({
    this.serviceUuids = const [],
    this.timeout = const Duration(seconds: 10),
    this.allowDuplicates = false,
    this.rssiThreshold,
  });
}
```

---

### 5.4 异常体系

完整的异常体系定义请参考 [2.3.3 异常体系](#233-异常体系)

**核心异常类**：

```dart
// 基础异常
AlBleException                      // SDK 基础异常

// 权限相关
BlePermissionException              // 蓝牙权限异常
BleAdapterDisabledException         // 蓝牙未开启异常

// 连接相关
BleConnectionException              // 设备连接异常
BleCharacteristicNotFoundException  // 特征值未找到异常
BleTimeoutException                 // 超时异常
```

**异常处理示例**：

```dart
try {
  final device = await AlloopBlue.instance.scanAndConnectFirst(macAddress);
} on BlePermissionException catch (e) {
  // 权限不足
  print('缺少权限: ${e.missingPermissions}');
  // 引导用户到设置页面
} on BleAdapterDisabledException {
  // 蓝牙未开启
  print('请打开蓝牙');
} on BleConnectionException catch (e) {
  // 连接失败
  print('连接失败: ${e.message}');
} on BleTimeoutException catch (e) {
  // 操作超时
  print('操作超时: ${e.message}');
} on AlBleException catch (e) {
  // 其他 SDK 异常
  print('SDK 错误: ${e.message}');
}
```

---
## 6. 项目结构

### 6.1 目录组织原则

项目结构遵循**分层架构**和**职责分离**原则：

1. **api/** - SDK 外部 API 层
   - 对外暴露的简洁接口
   - `AlloopBlue` 主入口和 `AlloopDevice` 设备封装

2. **core/managers/** - 核心管理器（对应第3章核心模块）
   - 所有核心管理器统一放在此目录
   - 包括状态管理、扫描、连接、授权、协议处理、OTA、设备信息、历史数据等
   - 每个文件对应第3章的一个核心模块（标注了章节编号 3.1-3.9）

3. **core/protocol/** - 协议层工具
   - 数据包编解码、命令定义、响应类型
   - 分包处理器（3.6）- 协议相关的低级工具

4. **core/models/** - 数据模型
   - 请求/响应模型
   - 配置模型
   - 状态枚举

5. **core/constants/** - 常量定义
   - UUID、设备状态、工作模式、错误码等

6. **adapters/** - 适配器层
   - 隔离第三方库依赖
   - 便于切换底层蓝牙库

7. **utils/** - 工具类
   - 日志、校验、哈希算法等通用工具

### 6.2 核心模块映射

| 章节 | 核心模块 | 文件路径 |
|------|---------|---------|
| 3.1 | BleStateManager | core/managers/ble_state_manager.dart |
| 3.2 | BleDeviceScanner | core/managers/ble_device_scanner.dart |
| 3.3 | BleDeviceManager | core/managers/ble_device_manager.dart |
| 3.4 | AlloopAuthManager | core/managers/alloop_auth_manager.dart |
| 3.5 | AlloopProtocolHandler | core/managers/alloop_protocol_handler.dart |
| 3.6 | PacketFragmentHandler | core/protocol/packet_fragment_handler.dart |
| 3.7 | OtaManager | core/managers/ota_manager.dart |
| 3.8 | DeviceInfoService | core/managers/device_info_service.dart |
| 3.9 | HistoryDataSyncService | core/managers/history_data_sync_service.dart |

### 6.3 完整目录结构

```
alloop_blue/
├── lib/
│   ├── alloop_blue.dart                             # 主导出文件
│   └── src/
│       ├── api/                                # API 层
│       │   ├── alloop_blue.dart                     # SDK 主入口
│       │   └── alloop_device.dart              # Alloop 设备封装
│       ├── core/                               # 核心层
│       │   ├── managers/                       # 核心管理器
│       │   │   ├── ble_state_manager.dart      # 3.1 蓝牙状态管理器
│       │   │   ├── ble_device_scanner.dart     # 3.2 设备扫描管理器
│       │   │   ├── ble_device_manager.dart # 3.3 设备连接管理器
│       │   │   ├── alloop_auth_manager.dart    # 3.4 授权管理器
│       │   │   ├── alloop_protocol_handler.dart # 3.5 协议处理器
│       │   │   ├── ota_manager.dart            # 3.7 OTA 升级管理器
│       │   │   ├── device_info_service.dart    # 3.8 设备信息服务
│       │   │   └── history_data_sync_service.dart # 3.9 历史数据同步服务
│       │   ├── protocol/                       # 协议层
│       │   │   ├── alloop_packet.dart          # 数据包编解码
│       │   │   ├── alloop_command.dart         # 命令定义(50+指令)
│       │   │   ├── alloop_response.dart        # 响应类型
│       │   │   ├── packet_fragment_handler.dart # 3.6 分包数据处理器
│       │   │   └── bcc_checksum.dart           # BCC 校验实现
│       │   ├── models/                         # 核心数据模型
│       │   │   ├── ble_device.dart             # BLE 设备模型
│       │   │   ├── ble_scan_config.dart        # 扫描配置
│       │   │   ├── ble_connection_config.dart  # 连接配置
│       │   │   ├── ble_connection_state.dart   # 连接状态枚举
│       │   │   ├── ble_adapter_state.dart      # 蓝牙适配器状态枚举
│       │   │   ├── auth_response.dart          # 授权响应（含完整设备状态）
│       │   │   ├── device_info.dart            # 设备信息模型
│       │   │   ├── history_data_flags.dart     # 历史数据标志位
│       │   │   ├── measurement_record.dart     # 测量记录
│       │   │   ├── sport_record.dart           # 运动记录
│       │   │   ├── activity_record.dart        # 活动记录
│       │   │   └── ota_state.dart              # OTA 状态枚举
│       │   ├── constants/                      # 常量定义
│       │   │   ├── alloop_uuids.dart           # UUID 常量(3个服务)
│       │   │   ├── device_states.dart          # 设备状态枚举(8种)
│       │   │   ├── work_modes.dart             # 工作模式枚举
│       │   │   └── alloop_error_codes.dart     # 错误码枚举(20+)
│       │   └── interfaces/                     # 接口定义
│       │       ├── ble_adapter.dart            # BLE 适配器接口
│       │       └── protocol_handler_interface.dart
│       ├── adapters/                           # 适配器层
│       │   └── flutter_blue_plus_adapter.dart  # flutter_blue_plus 适配器
│       ├── config/                             # 配置
│       │   ├── ble_config.dart                 # BLE 配置类
│       │   ├── ble_config_builder.dart         # Builder 模式构建器
│       │   └── ble_log_level.dart              # 日志级别枚举
│       ├── exceptions/                         # 异常定义
│       │   ├── ble_exception.dart              # BLE 通用异常
│       │   ├── alloop_protocol_exception.dart  # Alloop 协议异常
│       │   └── ble_state_exception.dart        # 蓝牙状态异常
│       └── utils/                              # 工具类
│           ├── ble_logger.dart                 # 日志工具
│           ├── checksum.dart                   # 校验和工具
│           ├── sm3_hash.dart                   # SM3 哈希算法
│           └── uuid_utils.dart                 # UUID 工具
├── example/                                     # 示例应用
│   ├── lib/
│   │   ├── main.dart                           # 入口文件
│   │   ├── pages/
│   │   │   ├── home_page.dart                  # 主页
│   │   │   ├── scan_page.dart                  # 设备扫描
│   │   │   ├── device_page.dart                # 设备控制
│   │   │   ├── realtime_data_page.dart         # 实时数据监控
│   │   │   ├── history_sync_page.dart          # 历史数据同步
│   │   │   └── ota_page.dart                   # OTA 升级
│   │   └── widgets/                            # 通用组件
│   │       ├── device_list_tile.dart
│   │       └── data_chart.dart
│   └── pubspec.yaml
├── test/                                        # 测试
│   ├── unit/                                    # 单元测试
│   │   ├── api/                                # API 层测试
│   │   │   ├── alloop_blue_test.dart                # AlloopBlue 主入口测试
│   │   │   └── alloop_device_test.dart         # AlloopDevice 测试
│   │   ├── core/                               # 核心层测试
│   │   │   ├── managers/                       # 管理器测试
│   │   │   │   ├── ble_state_manager_test.dart         # 3.1 状态管理器测试
│   │   │   │   ├── ble_device_scanner_test.dart        # 3.2 扫描器测试
│   │   │   │   ├── ble_connection_manager_test.dart    # 3.3 连接管理器测试
│   │   │   │   ├── alloop_auth_manager_test.dart       # 3.4 授权管理器测试
│   │   │   │   ├── alloop_protocol_handler_test.dart   # 3.5 协议处理器测试
│   │   │   │   ├── ota_manager_test.dart               # 3.7 OTA管理器测试
│   │   │   │   ├── device_info_service_test.dart       # 3.8 设备信息服务测试
│   │   │   │   └── history_data_sync_service_test.dart # 3.9 历史数据同步测试
│   │   │   └── protocol/                       # 协议层测试
│   │   │       ├── alloop_packet_test.dart              # 数据包测试
│   │   │       ├── alloop_command_test.dart             # 命令定义测试
│   │   │       ├── packet_fragment_handler_test.dart    # 3.6 分包处理器测试
│   │   │       └── bcc_checksum_test.dart               # BCC校验测试
│   │   ├── adapters/                           # 适配器测试
│   │   │   └── flutter_blue_plus_adapter_test.dart
│   │   ├── config/                             # 配置测试
│   │   │   └── ble_config_builder_test.dart
│   │   └── utils/                              # 工具类测试
│   │       ├── checksum_test.dart
│   │       ├── sm3_hash_test.dart               # SM3哈希算法测试
│   │       └── uuid_utils_test.dart
│   ├── integration/                             # 集成测试
│   │   ├── device_connection_test.dart          # 设备连接测试
│   │   ├── device_authorization_test.dart       # 设备授权测试
│   │   ├── protocol_communication_test.dart     # 协议通信测试
│   │   ├── realtime_data_test.dart              # 实时数据测试
│   │   ├── history_sync_test.dart               # 历史数据同步测试
│   │   └── ota_upgrade_test.dart                # OTA 升级测试
│   └── mocks/                                   # Mock 对象
│       ├── mock_bluetooth_adapter.dart
│       ├── mock_ble_device.dart
│       ├── mock_auth_manager.dart               # Mock 授权管理器
│       └── mock_fragment_handler.dart           # Mock 分包处理器
│       └── mock_protocol_handler.dart
├── integration_test/                            # E2E 测试(需要真实设备)
│   ├── real_device_connection_test.dart
│   ├── real_device_measurement_test.dart
│   └── real_device_ota_test.dart
├── docs/                                        # 文档
│   ├── Alloop蓝牙协议01.md                    # 协议文档 - 基础协议规范、应用指令集和授权指令
│   ├── Alloop蓝牙协议02.md                    # 协议文档 - 设备状态、事件同步和数据同步指令
│   ├── Alloop蓝牙协议03.md                    # 协议文档 - 历史数据同步V2、工厂模式和OTA升级
│   ├── alloop_blue SDK架构设计方案.md               # 本文档
│   ├── API_REFERENCE.md                         # API 参考文档
│   └── images/                                  # 文档图片
│       ├── architecture_diagram.png
│       └── bluetooth_flow.png
├── pubspec.yaml                                 # 依赖配置
├── analysis_options.yaml                        # 代码分析配置
├── README.md                                    # 项目说明
├── CHANGELOG.md                                 # 变更日志
└── LICENSE                                      # 许可证
```

### 6.4 目录说明

#### 6.4.1 核心目录详解

**`lib/src/api/`** - API 层
- `alloop_blue.dart`: SDK 主入口，单例模式，提供初始化、扫描等核心 API
- `alloop_device.dart`: 设备操作封装，提供 Alloop 协议的类型安全 API

**`lib/src/core/managers/`** - 核心管理器（第3章核心模块）
- **所有核心管理器统一在此目录**，便于管理和查找
- 包含 9 个核心模块（3.1-3.9）：
  - 基础管理器：状态管理、扫描、连接
  - 授权与协议：授权管理、协议处理
  - 高级服务：OTA 升级、设备信息、历史数据同步
- 每个管理器职责单一，遵循 SRP 原则

**`lib/src/core/protocol/`** - 协议层工具
- Alloop 协议的底层实现（50+ 命令定义）
- 数据包编解码、分包处理、BCC 校验
- 这些是协议相关的低级工具，被管理器调用

**`lib/src/core/models/`** - 数据模型
- 请求/响应模型（AuthResponse、DeviceInfoResponse 等）
- 配置模型（BleScanConfig、BleConnectionConfig 等）
- 状态枚举（BleAdapterState、BleConnectionState 等）

**`lib/src/core/constants/`** - 常量定义
- UUID 常量（3个服务：Ring Service、Device Info、OTA）
- 设备状态枚举（8种状态）
- 工作模式、错误码等

**`lib/src/core/interfaces/`** - 接口定义
- 抽象接口，遵循 DIP（依赖倒置）原则
- `BleAdapter` 接口：隔离蓝牙库依赖
- 各管理器的抽象接口

**`lib/src/adapters/`** - 适配器层
- 隔离对 flutter_blue_plus 的依赖
- 实现 `BleAdapter` 接口
- 便于未来切换底层蓝牙库（如切换到 flutter_reactive_ble）

#### 6.4.2 为什么所有管理器都放在 managers/ 目录？

**原因 1：职责统一**
- 所有管理器都是业务逻辑的封装
- 它们协同工作完成蓝牙通信任务
- 统一管理便于理解整体架构

**原因 2：便于查找**
- 开发者可以快速定位到任何一个管理器
- 不需要在 managers/ 和 services/ 之间来回切换
- 目录结构扁平化，降低认知负担

**原因 3：避免混淆**
- 如果分散在不同目录，容易产生"这个应该放哪"的疑问
- 统一原则：所有管理器都在 managers/

**原因 4：与第3章对应**
- 第3章核心模块（3.1-3.9）与 managers/ 目录一一对应
- 文档与代码结构保持一致

#### 6.4.3 导出策略

**主导出 (`lib/alloop_blue.dart`)**:
```dart
// API 层
export 'src/api/alloop_blue.dart';
export 'src/api/alloop_device.dart';

// 配置
export 'src/config/ble_config.dart';
export 'src/config/ble_config_builder.dart';
export 'src/config/ble_log_level.dart';

// 数据模型
export 'src/core/models/ble_scan_config.dart';
export 'src/core/models/ble_connection_config.dart';
export 'src/core/models/ble_connection_state.dart';
export 'src/core/models/device_info_response.dart';
export 'src/core/models/auth_response.dart';

// 常量（用户需要的）
export 'src/core/constants/device_states.dart';
export 'src/core/constants/work_modes.dart';
export 'src/core/constants/alloop_uuids.dart';

// 异常
export 'src/exceptions/ble_exception.dart';
export 'src/exceptions/alloop_protocol_exception.dart';

// 协议层（高级用户需要）
export 'src/core/protocol/alloop_packet.dart';
export 'src/core/protocol/alloop_command.dart';
export 'src/core/protocol/alloop_response.dart';

// 说明：
// - 不导出内部实现类（managers、adapters等）
// - 高级用户通过 AlloopBlue.instance.xxx 访问底层管理器
// - 保持API表面积小，降低学习成本
```

#### 6.4.4 示例应用结构

示例应用展示从简单到复杂的使用方式：

1. **home_page.dart** - 首页，展示基本功能
2. **scan_page.dart** - 扫描和连接示例
3. **device_page.dart** - 设备控制（工作模式、同步时间等）
4. **realtime_data_page.dart** - 实时数据监听（PPG、心率等）
5. **history_sync_page.dart** - 历史数据同步
6. **ota_page.dart** - OTA 固件升级

#### 6.4.5 测试策略

**测试覆盖**:
- 单元测试覆盖率目标: **> 80%**
- 集成测试:核心功能流程
- E2E 测试:需要真实 Alloop 设备

**测试金字塔**:
```
       E2E Tests
      (少量,真实设备)
         /        /         / Integ      / Tests      /  (中等数量)    /--------------   /  Unit Tests     /   (大量,快速)     /------------------

```
#### 6.4.6 架构优势

1. **清晰的分层**
    - API 层简洁，只暴露必要接口
    - Core 层完整实现，内部复杂对外隐藏
    - Adapter 层隔离第三方依赖

2. **SOLID 原则**
    - 单一职责：每个管理器职责明确
    - 开闭原则：通过接口扩展
    - 依赖倒置：依赖抽象而非具体实现

3. **易于维护**
    - 模块化设计，职责清晰
    - 接口定义明确，便于测试
    - 代码组织规范，易于定位

4. **易于扩展**
    - 新增设备类型：实现 BleAdapter 接口
    - 新增协议命令：在 AlloopCommand 中添加
    - 新增服务：在 services/ 下实现

---

## 7. 使用示例

本章节展示从简单到复杂的使用方式，体现"简单的事情简单做，复杂的事情能做"的设计理念。

---

### 7.1 基础使用示例

#### 7.1.1 初始化 SDK

```dart
import 'package:alloop_blue/alloop_blue.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 使用默认配置初始化（最简单）
  await AlloopBlue.initialize();

  runApp(MyApp());
}
```

#### 7.1.2 扫描和连接设备

```dart
class DeviceScanPage extends StatefulWidget {
  @override
  State<DeviceScanPage> createState() => _DeviceScanPageState();
}

class _DeviceScanPageState extends State<DeviceScanPage> {
  List<AlloopDevice> _devices = [];
  bool _isScanning = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('扫描 Alloop 设备')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: _isScanning ? null : _startScan,
            child: Text(_isScanning ? '扫描中...' : '开始扫描'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (context, index) {
                final device = _devices[index];
                return ListTile(
                  title: Text(device.name.isEmpty ? '未知设备' : device.name),
                  subtitle: Text('${device.id} | RSSI: ${device.rssi}'),
                  onTap: () => _connectDevice(device),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 扫描设备（使用默认配置）
  Future<void> _startScan() async {
    setState(() => _isScanning = true);
    try {
      final devices = await AlloopBlue.instance.scan();
      setState(() {
        _devices = devices;
        _isScanning = false;
      });
    } on BleException catch (e) {
      setState(() => _isScanning = false);
      _showError('扫描失败: ${e.message}');
    }
  }

  // 连接设备（使用默认配置）
  Future<void> _connectDevice(AlloopDevice device) async {
    try {
      // Step 1: 连接设备
      await device.connect();

      // Step 2: 授权设备（必须步骤）
      final authResponse = await device.authorize();
      if (!authResponse.success) {
        throw BleException('授权失败');
      }

      // 授权成功，跳转到设备页面
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => DevicePage(
            device: device,
            authResponse: authResponse, // 传递授权信息
          ),
        ),
      );
    } on BleException catch (e) {
      _showError('连接失败: ${e.message}');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

#### 7.1.3 设备授权

**重要**：设备连接成功后，必须先完成授权才能进行后续操作。

```dart
/// 完整的连接和授权流程
Future<void> connectAndAuthorize(AlloopDevice device) async {
  try {
    // Step 1: 连接设备
    print('正在连接设备...');
    await device.connect();
    print('设备已连接');

    // Step 2: 执行授权（两步授权流程）
    print('正在授权...');
    final authResponse = await device.authorize();

    // Step 3: 检查授权结果
    if (!authResponse.success) {
      throw BleException('授权失败');
    }

    print('授权成功！');
    print('设备状态: ${authResponse.deviceState}');
    print('电池电量: ${authResponse.batteryLevel}%');
    print('设备MTU: ${authResponse.mtu}');

    // Step 4: 授权成功后，可以进行其他操作
    // 例如：设置工作模式、读取数据等
    await device.setWorkMode(WorkMode.idle);

  } on BleException catch (e) {
    print('连接或授权失败: ${e.message}');
    rethrow;
  }
}
```

**授权响应信息**：

授权成功后，`AuthResponse` 包含完整的设备状态信息，可以直接使用，无需再次查询：

```dart
void handleAuthResponse(AuthResponse response) {
  // 电池信息
  print('电量: ${response.batteryLevel}%');
  print('电压: ${response.volt}mV');

  // 设备状态
  print('状态: ${response.deviceState}');
  print('节能模式: ${response.isEcoMode}');
  print('OSA测量中: ${response.isOsaMeasuring}');

  // 温度信息
  print('温度A: ${response.tempA}°C');
  print('温度B: ${response.tempB}°C');
  print('温度C: ${response.tempC}°C');
  print('温度D: ${response.tempD}°C');

  // 用户信息
  print('指环尺寸: ${response.ringSize}');
  print('性别: ${response.gender}');
  print('年龄: ${response.age}');

  // 历史数据标志
  final flags = response.historyDataFlags;
  if (flags.hasHistoryMeasurements) {
    print('有历史测量数据待同步');
  }
  if (flags.hasHistorySportsRecords) {
    print('有历史运动记录待同步');
  }
}
```

---

#### 7.1.4 设备基础操作

```dart
class DevicePage extends StatefulWidget {
  final AlloopDevice device;
  final AuthResponse authResponse; // 授权信息

  const DevicePage({
    required this.device,
    required this.authResponse,
  });

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  late DeviceState _deviceState;
  late int _batteryLevel;

  @override
  void initState() {
    super.initState();
    // 使用授权时获取的信息
    _deviceState = widget.authResponse.deviceState;
    _batteryLevel = widget.authResponse.batteryLevel;
  }

  Future<void> _loadDeviceInfo() async {
    try {
      // 获取设备状态
      final state = await widget.device.getDeviceState();
      // 获取电量
      final battery = await widget.device.getBatteryLevel();
      
      setState(() {
        _deviceState = state;
        _batteryLevel = battery;
      });
    } on AlloopProtocolException catch (e) {
      _showError('获取设备信息失败: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name),
        actions: [
          if (_batteryLevel != null)
            Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16),
                child: Text('电量: $_batteryLevel%'),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 设备状态卡片
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('设备状态', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text(_deviceState?.description ?? '未知'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),

            // 操作按钮
            ElevatedButton(
              onPressed: _syncTime,
              child: Text('同步时间'),
            ),
            SizedBox(height: 8),
            ElevatedButton(
              onPressed: _startMeasuring,
              child: Text('启动测量模式'),
            ),
            SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => _navigateToRealtimeData(),
              child: Text('查看实时数据'),
            ),
          ],
        ),
      ),
    );
  }

  // 同步时间
  Future<void> _syncTime() async {
    try {
      await widget.device.syncTime();
      _showSuccess('时间同步成功');
    } on AlloopProtocolException catch (e) {
      _showError('时间同步失败: ${e.message}');
    }
  }

  // 启动测量模式
  Future<void> _startMeasuring() async {
    try {
      await widget.device.setWorkMode(WorkMode.measuring);
      _showSuccess('已启动测量模式');
      setState(() => _deviceState = DeviceState.measuring);
    } on AlloopProtocolException catch (e) {
      _showError('操作失败: ${e.message}');
    }
  }

  // 导航到实时数据页面
  void _navigateToRealtimeData() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RealtimeDataPage(device: widget.device),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

#### 7.1.5 实时数据监听

```dart
class RealtimeDataPage extends StatefulWidget {
  final AlloopDevice device;

  const RealtimeDataPage({required this.device});

  @override
  State<RealtimeDataPage> createState() => _RealtimeDataPageState();
}

class _RealtimeDataPageState extends State<RealtimeDataPage> {
  StreamSubscription? _dataSubscription;
  int? _latestHeartRate;
  int? _latestSpO2;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    // 监听设备数据流
    _dataSubscription = widget.device.dataStream.listen((response) {
      // 根据响应类型处理数据
      if (response is HeartRateResponse) {
        setState(() => _latestHeartRate = response.heartRate);
      } else if (response is SpO2Response) {
        setState(() => _latestSpO2 = response.spO2);
      }
    });

    // 请求实时PPG数据
    widget.device.requestRealtimePpg(true);
  }

  @override
  void dispose() {
    // 停止实时数据
    widget.device.requestRealtimePpg(false);
    _dataSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('实时数据')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildDataCard('心率', _latestHeartRate, 'bpm', Icons.favorite),
            SizedBox(height: 20),
            _buildDataCard('血氧', _latestSpO2, '%', Icons.air),
          ],
        ),
      ),
    );
  }

  Widget _buildDataCard(String title, int? value, String unit, IconData icon) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 48),
            SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 18)),
            SizedBox(height: 8),
            Text(
              value != null ? '$value $unit' : '--',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

### 7.2 高级使用示例

#### 7.2.1 自定义配置初始化

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 使用 Builder 模式自定义配置
  final config = AlloopBlueConfig.builder()
    .enableLogging()
    .logLevel(BleLogLevel.debug)
    .scanTimeout(seconds: 30)
    .connectionTimeout(seconds: 20)
    .reconnect(maxAttempts: 5, interval: Duration(seconds: 3))
    .build();

  // 或使用预设配置
  // final config = AlloopBlueConfig.debug();      // 调试模式
  // final config = AlloopBlueConfig.production(); // 生产模式
  // final config = AlloopBlueConfig.testing();    // 测试模式

  await AlloopBlue.initialize(config: config);

  runApp(MyApp());
}
```

#### 7.2.2 高级扫描配置

```dart
class AdvancedScanPage extends StatefulWidget {
  @override
  State<AdvancedScanPage> createState() => _AdvancedScanPageState();
}

class _AdvancedScanPageState extends State<AdvancedScanPage> {
  List<AlloopDevice> _devices = [];

  Future<void> _advancedScan() async {
    try {
      // 自定义扫描配置
      final devices = await AlloopBlue.instance.scan(
        config: BleScanConfig(
          // 指定服务 UUID
          serviceUuids: [AlloopUuids.ringService],
          // RSSI 过滤（信号强度 > -70）
          rssiThreshold: -70,
          // 允许重复设备
          allowDuplicates: false,
          // 仅扫描可连接设备
          requireConnectable: true,
        ),
        timeout: Duration(seconds: 20),
      );

      setState(() => _devices = devices);
    } on BleException catch (e) {
      print('扫描失败: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('高级扫描')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: _advancedScan,
            child: Text('开始高级扫描'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (context, index) {
                final device = _devices[index];
                return ListTile(
                  title: Text(device.name),
                  subtitle: Text('RSSI: ${device.rssi}'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
```

#### 7.2.3 实时扫描流

```dart
class RealtimeScanPage extends StatefulWidget {
  @override
  State<RealtimeScanPage> createState() => _RealtimeScanPageState();
}

class _RealtimeScanPageState extends State<RealtimeScanPage> {
  StreamSubscription<AlloopDevice>? _scanSubscription;
  final List<AlloopDevice> _devices = [];

  @override
  void initState() {
    super.initState();
    _startRealtimeScan();
  }

  void _startRealtimeScan() {
    // 使用扫描流，实时接收发现的设备
    _scanSubscription = AlloopBlue.instance.scanStream().listen((device) {
      setState(() {
        // 去重
        if (!_devices.any((d) => d.id == device.id)) {
          _devices.add(device);
        }
      });
    });
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    AlloopBlue.instance.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('实时扫描')),
      body: ListView.builder(
        itemCount: _devices.length,
        itemBuilder: (context, index) {
          return ListTile(
            title: Text(_devices[index].name),
          );
        },
      ),
    );
  }
}
```

#### 7.2.4 自定义连接配置

```dart
Future<void> connectWithAdvancedConfig(AlloopDevice device) async {
  try {
    await device.connect(
      config: BleConnectionConfig(
        // 自动重连
        autoReconnect: true,
        // 最大重试次数
        maxRetries: 5,
        // 重试间隔
        retryInterval: Duration(seconds: 3),
        // 连接超时
        timeout: Duration(seconds: 20),
      ),
    );

    // 监听连接状态变化
    device.connectionState.listen((state) {
      print('连接状态: $state');
      if (state == BleConnectionState.disconnected) {
        print('设备已断开，SDK将自动重连...');
      }
    });
  } on BleException catch (e) {
    print('连接失败: ${e.message}');
  }
}
```

#### 7.2.5 历史数据同步

```dart
class HistorySyncPage extends StatefulWidget {
  final AlloopDevice device;

  const HistorySyncPage({required this.device});

  @override
  State<HistorySyncPage> createState() => _HistorySyncPageState();
}

class _HistorySyncPageState extends State<HistorySyncPage> {
  bool _isSyncing = false;
  double _progress = 0.0;
  List<MeasurementRecord>? _records;

  Future<void> _syncHistory() async {
    setState(() {
      _isSyncing = true;
      _progress = 0.0;
    });

    try {
      // 同步最近7天的测量数据
      final records = await widget.device.syncHistoryMeasurements(
        startTime: DateTime.now().subtract(Duration(days: 7)),
        endTime: DateTime.now(),
        onProgress: (current, total) {
          setState(() {
            _progress = current / total;
          });
        },
      );

      setState(() {
        _records = records;
        _isSyncing = false;
      });
    } on AlloopProtocolException catch (e) {
      setState(() => _isSyncing = false);
      _showError('同步失败: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('历史数据同步')),
      body: Column(
        children: [
          if (_isSyncing)
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  LinearProgressIndicator(value: _progress),
                  SizedBox(height: 8),
                  Text('同步进度: ${(_progress * 100).toInt()}%'),
                ],
              ),
            )
          else
            ElevatedButton(
              onPressed: _syncHistory,
              child: Text('开始同步'),
            ),

          if (_records != null)
            Expanded(
              child: ListView.builder(
                itemCount: _records!.length,
                itemBuilder: (context, index) {
                  final record = _records![index];
                  return ListTile(
                    title: Text('${record.type}'),
                    subtitle: Text(record.timestamp.toString()),
                    trailing: Text('${record.value}'),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

#### 7.2.6 OTA 固件升级

```dart
class OtaPage extends StatefulWidget {
  final AlloopDevice device;

  const OtaPage({required this.device});

  @override
  State<OtaPage> createState() => _OtaPageState();
}

class _OtaPageState extends State<OtaPage> {
  bool _isUpdating = false;
  double _progress = 0.0;
  String _statusText = '准备就绪';

  Future<void> _startOta() async {
    // 选择固件文件（这里简化处理）
    final firmwareFile = '/path/to/firmware.bin';

    setState(() {
      _isUpdating = true;
      _statusText = '正在升级...';
    });

    try {
      await widget.device.performOta(
        firmwareFile,
        onProgress: (progress) {
          setState(() {
            _progress = progress;
            _statusText = '正在升级... ${(progress * 100).toInt()}%';
          });
        },
      );

      setState(() {
        _isUpdating = false;
        _statusText = '升级成功';
      });

      _showSuccess('固件升级成功，设备将重启');
    } on AlloopProtocolException catch (e) {
      setState(() {
        _isUpdating = false;
        _statusText = '升级失败';
      });
      _showError('升级失败: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('固件升级')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isUpdating ? Icons.cloud_download : Icons.system_update,
              size: 100,
              color: _isUpdating ? Colors.blue : Colors.grey,
            ),
            SizedBox(height: 40),
            Text(_statusText, style: TextStyle(fontSize: 18)),
            SizedBox(height: 20),
            if (_isUpdating) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: LinearProgressIndicator(value: _progress),
              ),
              SizedBox(height: 10),
              Text('${(_progress * 100).toInt()}%'),
            ],
            SizedBox(height: 40),
            if (!_isUpdating)
              ElevatedButton(
                onPressed: _startOta,
                child: Text('开始升级'),
              ),
          ],
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

#### 7.2.7 访问底层管理器（高级用户）

```dart
// 直接访问底层管理器进行高级操作
class AdvancedOperations {
  final AlloopBlue _sdk = AlloopBlue.instance;

  // 发送原始协议命令
  Future<void> sendRawCommand(String deviceId) async {
    final packet = AlloopPacket(
      type: 0x01,  // 命令类型
      content: [0x00, 0x01, 0x02],  // 命令内容
    );

    try {
      final response = await _sdk.protocolHandler.sendPacket(deviceId, packet);
      print('收到响应: ${response.toBytes()}');
    } on AlloopProtocolException catch (e) {
      print('命令失败: ${e.message}');
    }
  }

  // 监听协议层的原始数据包
  void listenRawPackets(String deviceId) {
    _sdk.protocolHandler.getPacketStream(deviceId).listen((packet) {
      print('收到数据包: Type=${packet.type}, Data=${packet.content}');
    });
  }

  // 访问扫描器进行细粒度控制
  Future<void> customScan() async {
    // 清除之前的扫描结果
    _sdk.scanner.clearScannedDevices();

    // 自定义扫描配置
    await _sdk.scanner.startScan(
      BleScanConfig(
        serviceUuids: [AlloopUuids.ringService],
        rssiThreshold: -80,
      ),
    );

    // 实时监听扫描状态
    _sdk.scanner.scannedDevicesStream.listen((devices) {
      print('已发现 ${devices.length} 个设备');
    });
  }

  // 批量操作多个设备
  Future<void> connectMultipleDevices(List<String> deviceIds) async {
    for (final id in deviceIds) {
      try {
        await _sdk.connectionManager.connectDevice(
          id,
          config: BleConnectionConfig(
            autoReconnect: true,
            maxRetries: 3,
          ),
        );
        print('设备 $id 连接成功');
      } catch (e) {
        print('设备 $id 连接失败: $e');
      }
    }

    // 查看所有已连接设备
    final connected = _sdk.getConnectedDevices();
    print('当前已连接 ${connected.length} 个设备');
  }
}
```

---

### 7.3 使用总结

#### 简单场景 vs 复杂场景

| 场景 | 代码示例 | 说明 |
|------|---------|------|
| **简单：默认初始化** | `await AlloopBlue.initialize();` | 使用生产环境默认配置 |
| **复杂：自定义配置** | `AlloopBlue.initialize(config: AlloopBlueConfig.builder()...build())` | Builder模式自定义 |
| **简单：基础扫描** | `await AlloopBlue.instance.scan()` | 使用默认配置扫描 |
| **复杂：高级扫描** | `scan(config: BleScanConfig(...), timeout: ...)` | 自定义过滤和超时 |
| **简单：连接设备** | `await device.connect()` | 使用默认连接配置 |
| **复杂：自定义连接** | `device.connect(config: BleConnectionConfig(...))` | 自定义重连策略 |

#### API 使用方式

SDK 提供两种使用方式，满足不同场景需求：

**1. 标准使用**（适用于大多数场景）
- 使用 `AlloopBlue` 和 `AlloopDevice` 提供的高层API
- 通过 Builder 模式自定义配置（可选）
- 示例：
  ```dart
  // 默认配置
  await AlloopBlue.initialize();
  final devices = await AlloopBlue.instance.scan();

  // 或使用自定义配置
  await AlloopBlue.initialize(
    config: AlloopBlueConfig.builder().scanTimeout(seconds: 30).build()
  );
  ```

**2. 高级使用**（需要更多控制时）
- 通过 `AlloopBlue.instance.xxx` 访问底层管理器
- 直接操作协议层、发送原始命令等
- 示例：
  ```dart
  // 访问底层管理器
  final handler = AlloopBlue.instance.protocolHandler;
  await handler.sendPacket(deviceId, packet);
  ```

#### 设计优势

1. **简洁易用**
   - 默认配置开箱即用
   - 常见场景代码简洁明了

2. **灵活可控**
   - 提供配置选项满足自定义需求
   - 暴露底层接口支持高级场景

3. **类型安全**
   - 所有API都是类型安全的
   - IDE自动补全和类型检查

---

## 8. 技术约束

### 8.1 强制约束

1. **禁止使用第三方状态管理库**
   - ❌ Provider, Riverpod, GetX, Bloc, Redux 等
   - ✅ 只使用 Flutter 原生的 Stream、StreamController、ValueNotifier

2. **依赖限制**
   - 核心依赖只有 flutter_blue_plus
   - 开发依赖可以使用 mockito、test 等测试库

3. **版本要求**
   - Flutter SDK: >= 3.19.0
   - Dart SDK: >= 3.3.0
   - flutter_blue_plus: ^2.0.2

### 8.2 编码规范

1. **Dart 风格指南**
   - 遵循 [Effective Dart](https://dart.dev/guides/language/effective-dart)
   - 使用 `flutter analyze` 检查代码

2. **文档要求**
   - 所有公共 API 必须有 dartdoc 注释
   - 复杂逻辑要有注释说明

3. **测试要求**
   - 单元测试覆盖率 > 80%
   - 核心功能必须有集成测试

### 8.3 性能要求

- 连接建立时间 < 3 秒
- 命令响应时间 < 500 毫秒
- 内存占用 < 50 MB
- 无内存泄漏

---

## 9. 实施计划

### 9.1 开发阶段（4 周）

#### 第 1 周：基础架构
- [ ] 项目初始化和依赖配置
- [ ] 核心接口定义
- [ ] flutter_blue_plus 适配器实现
- [ ] 日志工具和异常体系
- [ ] 单元测试框架搭建

#### 第 2 周：设备管理
- [ ] BluetoothStateManager 实现
- [ ] DeviceScanner 实现
- [ ] DeviceConnectionManager 实现
- [ ] 单元测试
- [ ] 集成测试

#### 第 3 周：协议处理
- [ ] AlloopPacket 编解码实现（根据协议5.8节）
- [ ] AlloopCommand 完整定义（50+命令）
- [ ] AlloopResponse 响应类型实现
- [ ] PacketFragmentHandler 分包处理器
- [ ] AlloopProtocolHandler 实现
- [ ] AlloopAuthManager 授权管理器（SM3哈希）
- [ ] DeviceState 和 ErrorCode 枚举定义
- [ ] 协议单元测试
- [ ] 协议集成测试

#### 第 4 周：高层服务和 API
- [ ] AlloopBlue 主入口实现
- [ ] AlloopDeviceService 实现
- [ ] AlloopDevice 封装实现
- [ ] OtaManager OTA升级管理器
- [ ] DeviceInfoService 设备信息服务
- [ ] HistoryDataSyncService 历史数据同步
- [ ] 示例应用开发
  - [ ] 设备扫描和连接示例
  - [ ] 授权流程示例
  - [ ] 实时数据监听示例
  - [ ] OTA升级示例
  - [ ] 历史数据同步示例
- [ ] E2E 测试（如有真实设备）
- [ ] 文档完善

### 9.2 测试阶段（1 周）

- [ ] 完整功能测试
- [ ] 性能测试
- [ ] 稳定性测试（长时间运行）
- [ ] 兼容性测试（Android/iOS）
- [ ] Bug 修复

### 9.3 发布阶段（1 周）

- [ ] API 文档生成
- [ ] 使用指南编写
- [ ] CHANGELOG 整理
- [ ] 版本打包
- [ ] 内部发布

### 9.4 里程碑

| 里程碑 | 时间 | 交付物 |
|--------|------|--------|
| M1: 基础架构完成 | 第 1 周末 | 核心接口 + 适配器 + 测试框架 |
| M2: 设备管理完成 | 第 2 周末 | 扫描 + 连接功能 + 单元测试 |
| M3: 协议处理完成 | 第 3 周末 | 协议编解码 + 命令发送 + 测试 |
| M4: SDK 功能完成 | 第 4 周末 | 完整 SDK + 示例应用 |
| M5: 测试完成 | 第 5 周末 | 测试报告 + Bug 修复 |
| M6: 正式发布 | 第 6 周末 | v1.0.0 发布 |

---

## 10. 更新日志

### v1.0.1 - 2025-11-20

#### 新增功能

**组合便捷方法**：新增多个常用操作序列的组合方法，简化 SDK 调用

在 `AlloopBlue` 中新增：
- `connectAndAuthorizeDevice()` - 连接并授权设备
- `quickStartDevice()` - 快速启动设备（连接+授权+获取状态）
- `scanAndConnectFirst()` - 扫描并自动连接第一个设备

在 `AlloopDevice` 中新增：
- `connectAndAuthorize()` - 连接并授权
- `quickStart()` - 快速启动（连接+授权+获取状态）

**数据模型**：
- 新增 `QuickStartResult` 类，包含授权响应和设备状态

**文档更新**：
- 新增示例6：组合方法使用示例
- 添加了组合方法的优势说明
- 提供了何时使用组合方法 vs 单步方法的指导

---

### v1.0.0 - 2025-11-20

#### 重要更新

1. **库命名调整**
   - 项目名称从 `alloop_blue` 更改为 `alloop_blue`
   - 更简洁直观，符合 Flutter 包命名规范
   - 主要类名从 `AlloopBlue` 更改为 `AlloopBlue`

2. **SDK 外部 API 层完善**（新增 2.4 节）
   - 详细定义了 `AlloopBlue` 主入口的完整 API
   - 详细定义了 `AlloopDevice` 设备实例的完整 API
   - 新增 `AlloopBlueConfig` 配置类
   - 提供了丰富的使用示例

3. **双重调用方式支持**
   - 支持通过设备实例调用：`device.method()`
   - 支持通过 SDK 便捷方法调用：`AlloopBlue.instance.method(deviceId)`
   - 两种方式内部实现相同，给开发者最大灵活性
   - 完善了实现示例代码

4. **设备管理器优化**（3.3 节）
   - `BleConnectionManager` 重命名为 `BleDeviceManager`
   - 新增 `getDevice(deviceId)` 核心方法
   - 新增设备实例池管理机制
   - 完善了设备管理器的设计理念和实现示例

5. **完整的数据收发流程**（新增 2.5 节）
   - 详细的发送数据流程（下行：APP → 设备）
   - 详细的接收数据流程（上行：设备 → APP）
   - 完整的时序图
   - 清晰的架构层次与数据流向
   - 关键要点总结

#### 架构优化

- 核心层架构图更新，反映 `BleDeviceManager` 的角色
- API 层设计更加清晰，职责更加明确
- 提供了多个完整的使用示例，涵盖常见场景

#### 文档改进

- 新增章节"2.4 SDK 外部 API 层详细设计"
- 新增章节"2.5 数据发送与接收完整流程"
- 完善了所有 API 的文档注释
- 提供了5个完整的使用示例
- 添加了详细的时序图和流程说明

---

## 11. 总结

### 11.1 设计优势

1. **清晰的分层架构**
   业务层、API 层、核心层、适配器层、依赖层职责明确，易于维护

2. **完全解耦**
   通过接口隔离，SDK 与 flutter_blue_plus 完全解耦，易于替换底层库

3. **协议深度集成**
   针对 Alloop 协议优化，提供协议级别的封装，简化业务开发

4. **易于使用**
   高层 API 简洁直观，示例完善，降低集成成本

5. **质量保证**
   完善的测试策略，高覆盖率，确保稳定可靠

6. **可扩展性**
   模块化设计，易于添加新功能

### 11.2 技术亮点

- **适配器模式**：完全解耦底层蓝牙库，易于替换
- **Stream 状态管理**：无第三方依赖，纯 Flutter 原生方案
- **完整协议实现**：
  - 完整的50+命令定义（根据协议第6章）
  - 数据包编解码和BCC校验
  - 分包数据重组（PPG、ACC等实时数据）
  - 两步授权流程（SM3哈希算法）
- **高级功能**：
  - OTA升级管理器（根据协议第8章）
  - 设备信息服务（Device Information Service）
  - 历史数据同步（测量、运动、活动）
- **完善的错误处理**：
  - 详细的错误码体系（充电、硬件、OTA等）
  - 设备事件监听（久坐提醒、电量通知等）
- **稳定性保障**：
  - 自动重连机制
  - MTU自动协商
  - 超时和重试机制
- **开发友好**：
  - 完善的日志系统
  - 清晰的 API 设计
  - 丰富的代码注释

### 11.3 后续优化方向

1. **功能增强**
   - 设备缓存和持久化
   - 蓝牙 5.0 特性支持（如扩展广播）
   - 更智能的重连策略

2. **性能优化**
   - 数据传输优化（分包、压缩）
   - 内存占用优化
   - 电量消耗优化

3. **平台扩展**
   - Web 平台支持
   - Windows/Linux 平台支持


