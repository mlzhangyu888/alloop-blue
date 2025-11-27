# Alloop Blue SDK

基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK，专门针对 Alloop 蓝牙协议优化。

## 版本

v1.0.0 - 阶段1（基础框架 + 最小可验证流程）

## 功能特性

### 阶段1 已完成功能 ✅

- ✅ 蓝牙适配器状态管理
- ✅ 设备扫描与过滤
- ✅ 设备连接与断开
- ✅ 设备授权（两步授权流程）
- ✅ Alloop 协议编解码
- ✅ 命令发送与响应处理
- ✅ 命令队列管理（自动重试、超时处理）
- ✅ 完善的异常处理体系

### 阶段2 计划功能 ⏳

- ⏳ 设备信息读取
- ⏳ 工作模式与参数配置
- ⏳ 测量控制
- ⏳ 实时数据监听（PPG、ACC、测量结果）
- ⏳ 历史数据同步
- ⏳ OTA 固件升级

## 快速开始

### 1. 添加依赖

在 `pubspec.yaml` 中添加：

```yaml
dependencies:
  alloop_blue:
    git:
      url: https://gitee.com/dev_mobile/alloopblue.git
      ref: main
```

### 2. 平台配置

#### Android 配置

在 `android/app/src/main/AndroidManifest.xml` 中添加权限：

```xml
<manifest>
    <!-- Android 12 及以上 (API 31+) -->
    <uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />

    <!-- Android 12 以下 -->
    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
</manifest>
```

#### iOS 配置

在 `ios/Runner/Info.plist` 中添加：

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>需要蓝牙权限以连接和控制 Alloop 设备</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>需要蓝牙权限以连接和控制 Alloop 设备</string>
```

### 3. 初始化 SDK

```dart
import 'package:alloop_blue/alloop_blue.dart';

// 初始化
await AlloopBlue.instance.initialize();

// 自定义配置
await AlloopBlue.instance.initialize(
  AlloopBlueConfig(
    logLevel: LogLevel.info,
    autoReconnect: true,
    maxReconnectAttempts: 3,
    connectionTimeout: Duration(seconds: 15),
    commandTimeout: Duration(seconds: 5),
  ),
);
```

### 4. 监听蓝牙状态

```dart
// 检查蓝牙是否可用
final isAvailable = await AlloopBlue.instance.isBluetoothAvailable;

// 监听蓝牙状态变化
AlloopBlue.instance.bluetoothStateStream.listen((state) {
  print('蓝牙状态: $state');
  if (state == BleAdapterState.on) {
    // 蓝牙已开启，可以开始扫描
  }
});
```

### 5. 扫描设备

```dart
// 开始扫描（使用默认配置）
await AlloopBlue.instance.startScan();

// 使用自定义配置扫描
await AlloopBlue.instance.startScan(
  BleScanConfig(
    serviceUuids: [AlloopUuids.ringService],
    timeout: Duration(seconds: 10),
    rssiThreshold: -80,
  ),
);

// 监听发现的设备
AlloopBlue.instance.deviceDiscoveredStream.listen((device) {
  print('发现设备: ${device.name} (${device.id})');
});

// 停止扫描
await AlloopBlue.instance.stopScan();
```

### 6. 连接并授权设备

**方式1：分步操作**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 连接设备
await device.connect();

// 授权设备
final authResponse = await device.authorize();
print('电量: ${authResponse.batteryLevel}%');
print('步数: ${authResponse.steps}');
```

**方式2：组合方法（推荐）**

```dart
final device = AlloopBlue.instance.getDevice(deviceId);
final authResponse = await device.connectAndAuthorize();
print('设备已连接并授权，电量: ${authResponse.batteryLevel}%');
```

**方式3：SDK 便捷方法**

```dart
final authResponse = await AlloopBlue.instance.connectAndAuthorizeDevice(deviceId);
```

### 7. 监听连接状态

```dart
device.connectionStateStream.listen((state) {
  print('连接状态: $state');
  if (state == BleConnectionState.connected) {
    print('设备已连接');
  }
});
```

### 8. 断开连接

```dart
await device.disconnect();
```

### 9. 释放 SDK 资源

```dart
// 应用退出时调用
await AlloopBlue.instance.dispose();
```

## 注意事项

### 1. 权限处理

**Android:**
- Android 12 (API 31) 及以上需要 `BLUETOOTH_SCAN` 和 `BLUETOOTH_CONNECT` 权限
- Android 12 以下需要 `ACCESS_FINE_LOCATION` 权限
- SDK 会自动请求权限，如果权限被拒绝会抛出 `BlePermissionException`

**iOS:**
- 需要在 Info.plist 中声明蓝牙使用说明
- iOS 系统会自动弹出权限请求对话框
- iOS 无法在扫描时获取设备 MAC 地址，需要连接后通过 BLE 特征读取

### 2. MAC 地址获取

SDK 统一采用**连接后读取 BLE 特征**的方式获取 MAC 地址，以兼容 iOS 和 Android：

- 连接设备后，SDK 会自动读取 Device Information Service (UUID: `180a`)
- 从 System ID 特征 (UUID: `2a23`) 读取 6 字节的 MAC 地址
- 授权时使用该 MAC 地址计算公钥

### 3. 授权流程

设备连接成功后**必须先完成授权**才能进行后续操作：

1. **Step 0**: APP 请求随机密钥 KS
2. **Step 1**: APP 发送 HashedId3 验证身份
3. 授权成功后，设备返回完整的设备状态信息（电量、步数、温度等）

### 4. 异常处理

SDK 提供完善的异常体系，建议使用 try-catch 处理：

```dart
try {
  final device = await AlloopBlue.instance.scanAndConnectFirst(macAddress);
} on BlePermissionException catch (e) {
  print('缺少权限: ${e.missingPermissions}');
} on BleAdapterDisabledException {
  print('请打开蓝牙');
} on BleConnectionException catch (e) {
  print('连接失败: ${e.message}');
} on AlloopAuthException catch (e) {
  print('授权失败: ${e.message}');
}
```

### 5. 断线重连

设备断开连接后，授权状态会失效，重新连接时需要再次执行授权流程。

## SDK 实现原理

### 架构设计

SDK 采用分层架构设计，从上到下分为：

```
┌───────────────────────────────────────────────────────────┐
│                    业务层 (User App)                       │
│              由 SDK 使用方实现                              │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│                  SDK 外部 API 层                           │
│  AlloopBlue (主入口) + AlloopDevice (设备实例)             │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│                 核心层 (Core Layer)                        │
│  BleStateManager, BleDeviceScanner, BleDeviceManager,     │
│  AlloopProtocolHandler, AuthManager, BleCommandQueue      │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│              适配器层 (Adapter Layer)                      │
│          FlutterBluePlusAdapter (实现 BleAdapter 接口)     │
└───────────────────────────────────────────────────────────┘
                            ↕
┌───────────────────────────────────────────────────────────┐
│              依赖层 (flutter_blue_plus)                    │
└───────────────────────────────────────────────────────────┘
```

#### 设计原则

1. **单一职责原则**: 每个模块只负责一个功能领域
2. **依赖倒置原则**: 核心层依赖抽象接口，不依赖具体实现
3. **适配器模式**: 通过适配器层隔离第三方蓝牙库，便于切换
4. **观察者模式**: 使用 Stream 进行状态和数据通知

### 通信流程

#### 1. 设备连接流程

```
扫描设备 → 建立BLE连接 → 发现服务 → 读取特征(MAC地址) → 订阅通知
```

#### 2. 授权流程

```
Step 0: 请求KS密钥
  APP发送: [0x01, 0x00]
  设备响应: [0x81, 0x00, randomKey]

Step 1: 验证密钥
  计算公钥: publicKey = MAC[5] ^ MAC[4] ^ MAC[3]
  计算Hash: hash = SM3([publicKey, randomKey])
  APP发送: [0x01, 0x01, hash[29], hash[30], hash[31]]
  设备响应: [0x81, 0x01, 0x00, 设备状态...]
```

#### 3. 数据交互流程

```
用户调用 API
    ↓
AlloopDevice (外部API层)
    ↓
HistoryDataSyncService (核心层)
    ↓
AlloopProtocolHandler (协议编解码)
    ↓
BleCommandQueue (命令队列)
    ↓
FlutterBluePlusAdapter (适配器层)
    ↓
flutter_blue_plus (依赖层)
    ↓
设备
```

### 协议解析

SDK 使用 Alloop 蓝牙协议进行通信：

#### 数据帧格式

```
┌──────────┬──────────────┬──────────┐
│ Type     │   Content    │   BCC    │
│ (1字节)  │  (N字节)     │  (1字节) │
└──────────┴──────────────┴──────────┘
```

- **Type**: 帧类型（如 0x01 授权请求，0x81 授权响应）
- **Content**: 指令内容，长度可变
- **BCC**: 块校验字符（Block Check Character），对所有数据字节进行异或运算

#### 核心服务与特征

**Ring 主服务** (UUID: `8327ad99-2d87-4a22-a8ce-6dd7971c0437`)
- **写特征** (UUID: `8327ad98-...`): APP 向设备发送数据
- **通知特征** (UUID: `8327ad97-...`): 设备向 APP 推送数据

**设备信息服务** (UUID: `180a`)
- **MAC地址特征** (UUID: `2a23`): 读取设备 MAC 地址（6字节）
- **固件版本** (UUID: `2a26`): 读取固件版本
- **序列号** (UUID: `2a25`): 读取设备序列号

### 命令队列机制

SDK 采用命令队列机制确保通信的可靠性和有序性：

#### 核心特性

1. **FIFO 队列**: 指令按先进先出顺序发送
2. **自动重试**: 失败的指令会自动重试（默认最多 3 次）
3. **超时处理**: 每个指令有超时时间（默认 5 秒）
4. **响应匹配**: 自动匹配请求与响应帧类型
5. **快速指令**: 确认类指令无需延时，加快数据同步速度

#### 命令处理流程

```
发送命令
    ↓
加入队列
    ↓
检查是否正在运行
    ↓
编码数据帧 [Type, Content, BCC]
    ↓
写入蓝牙特征
    ↓
等待响应（或超时）
    ↓
匹配响应帧类型
    ↓
解析响应数据
    ↓
回调通知 / 触发下一个命令
```

#### 错误处理

- **连接断开**: 清空队列，停止发送
- **超时**: 自动重试或回调错误
- **重试上限**: 超过最大重试次数后移除命令并回调错误

### 状态管理

SDK 维护以下状态：

- **蓝牙适配器状态**: 开启、关闭、未授权等
- **设备连接状态**: 已断开、连接中、已连接、断开中
- **设备授权状态**: 是否已完成授权
- **命令队列状态**: 是否正在发送、当前命令、重试次数

## 完整示例

```dart
import 'package:alloop_blue/alloop_blue.dart';

void main() async {
  // 1. 初始化 SDK
  await AlloopBlue.instance.initialize(AlloopBlueConfig.debug());

  // 2. 检查蓝牙状态
  final isAvailable = await AlloopBlue.instance.isBluetoothAvailable;
  if (!isAvailable) {
    print('蓝牙不可用');
    return;
  }

  // 3. 开始扫描
  await AlloopBlue.instance.startScan(
    BleScanConfig(
      serviceUuids: [AlloopUuids.ringService],
      timeout: Duration(seconds: 10),
    ),
  );

  // 4. 监听发现的设备
  final subscription = AlloopBlue.instance.deviceDiscoveredStream.listen((device) async {
    print('发现设备: ${device.name}');

    // 5. 连接并授权第一个发现的设备
    try {
      final authResponse = await device.connectAndAuthorize();

      print('授权成功！');
      print('电量: ${authResponse.batteryLevel}%');
      print('步数: ${authResponse.steps}');
      print('温度: ${authResponse.tempA}°C');

      // 6. 执行其他操作...

      // 7. 断开连接
      await device.disconnect();

    } on BlePermissionException catch (e) {
      print('缺少权限: ${e.missingPermissions}');
    } on BleConnectionException catch (e) {
      print('连接失败: ${e.message}');
    } on AlloopAuthException catch (e) {
      print('授权失败: ${e.message}');
    }
  });

  // 等待扫描完成
  await Future.delayed(Duration(seconds: 10));

  // 8. 停止扫描
  await AlloopBlue.instance.stopScan();

  // 9. 取消订阅
  await subscription.cancel();

  // 10. 释放资源
  await AlloopBlue.instance.dispose();
}
```

## 开发计划

- [x] **阶段1**: 基础框架 + 最小可验证流程（已完成）
  - 蓝牙状态管理、设备扫描、连接、授权
  - 协议编解码、命令队列、异常处理

- [ ] **阶段2**: 核心服务完善（8-10 工作日）
  - 设备信息、参数配置、测量控制
  - 实时数据、历史数据同步、OTA 升级

- [ ] **阶段3**: 完善与测试（4-5 工作日）
  - 单元测试、性能优化、文档完善

## 文档

详细文档请参考 `docs/` 目录：

### 快速导航（推荐优先阅读）
- [📖 快速参考手册](docs/QUICK_REFERENCE.md) - 协议指令速查、核心类索引、常见问题
- [🗺️ 代码导航地图](docs/CODE_MAP.md) - 项目结构、代码定位、修改场景指南

### 架构与协议
- [SDK 架构设计方案](docs/alloop_blue%20SDK架构设计方案.md)
- [Alloop 蓝牙协议01 - 基础协议规范、应用指令集和授权指令](docs/Alloop蓝牙协议01.md)
- [Alloop 蓝牙协议02 - 设备状态、事件同步和数据同步指令](docs/Alloop蓝牙协议02.md)
- [Alloop 蓝牙协议03 - 历史数据同步V2、工厂模式和OTA升级](docs/Alloop蓝牙协议03.md)

## 许可证

MIT License
