# Alloop Blue SDK

基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK，专门针对 Alloop 蓝牙协议优化。

## 版本

v1.0.0 - 阶段1（完成核心功能）

## 功能特性

### 阶段1 已完成功能 ✅

- ✅ 蓝牙适配器状态管理
- ✅ 设备扫描与过滤
- ✅ 设备连接与断开
- ✅ 设备授权（两步授权流程）
- ✅ 设备信息读取（制造商、序列号、固件版本、硬件版本、MAC地址）
- ✅ 设备状态管理（查询与实时监听）
- ✅ 测量控制（心率、血氧、运动模式、OSAS 监测）
- ✅ 设备参数配置（测量间隔、用户信息、OSA监测、运动监测、硬件校准）
- ✅ 系统控制（重启设备、恢复出厂、进入飞行模式）
- ✅ 工厂测试 - 电量测试（查询、ADC 校准、充电电流设置）
- ✅ Alloop 协议编解码
- ✅ 命令发送与响应处理
- ✅ 智能优先级命令队列（多级优先级、中断机制、自动重试、超时处理）
- ✅ 完善的异常处理体系
- ✅ 实时数据监听（PPG、ACC、Gyro、SFLP）
- ✅ 丢帧检测与重传机制
- ✅ 简化ACK应答格式

### 阶段2 计划功能 ⏳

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

### 6. 连接设备

SDK 在连接设备时会**自动完成授权**，无需手动调用授权方法。

**方式1：基础连接（自动授权）**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 连接设备（自动授权）
final authResponse = await device.connect();
print('设备已连接并授权完成');
print('电量: ${authResponse.batteryLevel}%');
print('步数: ${authResponse.steps}');
```

**方式2：连接并初始化（推荐）**

```dart
// 连接并完成设备初始化设置（自动授权 + 时间同步等）
final device = AlloopBlue.instance.getDevice(deviceId);
final authResponse = await device.connectAndSetup();
print('设备已完全初始化，电量: ${authResponse.batteryLevel}%');
```

**方式3：SDK 全局便捷方法**

```dart
// 基础连接（自动授权）
final authResponse = await AlloopBlue.instance.connectDevice(deviceId);

// 或连接并初始化（推荐）
final authResponse = await AlloopBlue.instance.connectAndSetup(deviceId);
```

**说明：**
- `connect()` - 建立连接并自动完成授权
- `connectAndSetup()` - 建立连接、自动授权、并完成设备初始化设置（如时间同步）
- 授权过程对调用者透明，无需手动处理

### 7. 监听连接状态

```dart
device.connectionStateStream.listen((state) {
  print('连接状态: $state');
  if (state == BleConnectionState.connected) {
    print('设备已连接');
  }
});
```

### 8. 查询和监听设备状态

**方式1：主动查询设备状态**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 查询设备状态
final status = await device.queryDeviceStatus();
print('电量: ${status.batteryLevel}%');
print('步数: ${status.steps}');
print('温度A: ${status.tempA}°C');
print('温度B: ${status.tempB}°C');
print('设备状态: ${status.deviceState}'); // Idle, Wearing, Measuring 等
```

**方式2：监听设备主动上报的状态**

```dart
// 监听设备状态同步（设备会定期主动上报）
device.deviceStatusStream.listen((status) {
  print('设备状态更新:');
  print('  电量: ${status.batteryLevel}%');
  print('  步数: ${status.steps}');
  print('  温度: ${status.tempA}°C');
  print('  是否有历史数据: ${status.hasHistoryMeasurements}');
});

// 监听事件同步（充电、久坐提醒、硬件故障等）
device.eventStatusStream.listen((event) {
  if (event.errorCode != 0) {
    print('错误事件: ${event.errorCode}');
  }
  if (event.events != 0) {
    print('设备事件: ${event.events}');
    print('当前电量: ${event.powerLevel}%');
  }
});
```

**方式3：使用全局便捷方法（适合临时查询、多设备管理）**

```dart
// 直接从 AlloopBlue 单例调用，无需保存设备实例

// 查询设备状态
final status = await AlloopBlue.instance.queryDeviceStatus(deviceId);
print('电量: ${status.batteryLevel}%');

// 监听设备状态
AlloopBlue.instance.getDeviceStatusStream(deviceId).listen((status) {
  print('设备状态更新: ${status.batteryLevel}%');
});

// 监听设备事件
AlloopBlue.instance.getEventStatusStream(deviceId).listen((event) {
  if (event.errorCode != 0) {
    print('设备错误: ${event.errorCode}');
  }
});
```

**使用场景建议：**
- **方式1 & 2（推荐）**: 需要频繁操作同一设备时，保存设备实例更高效
- **方式3**: 临时查询、多设备轮询、不需要保存设备引用的场景

### 9. 设备信息读取

SDK 支持读取设备的完整硬件信息。

**核心特性**:
- ✅ **自动读取**: 连接时自动读取设备信息并缓存
- ✅ **完整信息**: 制造商、序列号、固件版本、硬件版本、MAC地址
- ✅ **智能缓存**: 避免重复读取，支持强制刷新
- ✅ **平台兼容**: 自动处理 iOS/Android 差异

**获取设备信息**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 读取设备信息（优先使用缓存）
final deviceInfo = await device.getDeviceInfo();
print('制造商: ${deviceInfo.manufacturerName}');
print('序列号: ${deviceInfo.serialNumber}');
print('固件版本: ${deviceInfo.firmwareVersion}');
print('硬件版本: ${deviceInfo.hardwareVersion}');
print('MAC地址: ${deviceInfo.macAddress}');
```

**设备信息模型**

```dart
class DeviceInfo {
  final String? manufacturerName;  // 制造商名称 (0x2A29)
  final String? serialNumber;      // 序列号 (0x2A25)
  final String? firmwareVersion;   // 固件版本 (0x2A26)
  final String? hardwareVersion;   // 硬件版本 (0x2A27)
  final String? macAddress;        // MAC地址 (0x2A23)
}
```

**技术说明**:
- 连接设备时会自动读取设备信息并缓存
- 首次读取后，后续调用返回缓存数据以提高性能
- iOS 设备通过 System ID 特征读取 MAC 地址
- Android 设备的 deviceId 就是 MAC 地址
- 设备信息包含制造商、序列号、固件版本、硬件版本等完整信息

### 11. 测量控制

SDK 提供完整的测量控制功能，支持心率、血氧、运动模式和 OSAS 监测。

**启动心率测量**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 启动实时心率测量
await device.startHeartRateMeasurement();
print('心率测量已启动');

// 注意：如果当前处于运动模式，则点测不生效
```

**启动血氧测量**

```dart
// 启动实时血氧测量
await device.startBloodOxygenMeasurement();
print('血氧测量已启动');
```

**启动运动模式**

```dart
// 启动户外跑步模式，超时 4 小时
await device.startSportMode(
  SportType.outdoorRunning,
  timeoutHours: 4.0,
);
print('运动模式已启动');

// 可用的运动类型：
// - SportType.outdoorRunning  // 户外跑步
// - SportType.outdoorWalking  // 户外步行
// - SportType.indoorRunning   // 室内跑步
// - SportType.outdoorCycling  // 户外骑行
// - SportType.indoorCycling   // 室内动感单车
```

**启动 OSAS 监测**

```dart
// 启动睡眠呼吸暂停综合症监测
await device.startOsasMonitoring();
print('OSAS 监测已启动');

// 注意：蓝牙断开后会自动停止 OSAS 监测
```

**停止测量**

```dart
// 停止当前的测量模式
await device.stopMeasurement();
print('测量已停止');

// 注意：如果当前处于运动模式，停止测量会退出运动模式
```

**异常处理**

```dart
try {
  await device.startSportMode(SportType.outdoorRunning);
} on MeasurementException catch (e) {
  if (e.statusCode == 0xFC) {
    print('启动失败：已经处于运动模式中');
  } else if (e.statusCode == 0xFD) {
    print('启动失败：历史数据未上传完成');
  } else if (e.statusCode == 0xFE) {
    print('启动失败：指环在仓');
  } else {
    print('测量失败: ${e.message}');
  }
}
```

### 12. 历史数据同步

SDK 提供完整的历史数据同步功能，采用 **Stream API** 设计，自动处理普通模式和连续模式切换，确保数据传输的可靠性。

**核心特性**:
- ✅ **Stream API**: 统一的流式接口，符合 Dart 惯用法
- ✅ **双模式支持**: 自动适配普通模式（< 50 条）和连续模式（≥ 50 条）
- ✅ **丢包检测**: 连续模式下自动检测丢失的数据包
- ✅ **自动重传**: 最多重传 3 次，确保数据完整性
- ✅ **三种数据类型**: 测量信息、运动记录、活动信息

**同步历史测量信息（心率/血氧）**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 订阅历史测量数据流
device.syncHistoryMeasurements(deviceId).listen(
  (measurement) {
    // 逐条接收数据（普通模式逐条回调，连续模式完成后批量回调）
    print('时间: ${measurement.utc}');
    print('心率: ${measurement.hr} bpm, 置信度: ${measurement.conf}');
    print('血氧: ${measurement.spo2}%');
    print('HRV: ${measurement.hrv}');
    print('呼吸率: ${measurement.resprate}');
    print('活动当量: ${measurement.actiCount}');
  },
  onDone: () {
    // 同步完成
    print('历史数据同步完成');
  },
  onError: (error) {
    // 同步失败
    print('同步失败: $error');
  },
);
```

**同步历史运动记录**

```dart
device.syncHistorySportsRecords(deviceId).listen(
  (record) {
    print('运动记录: 心率=${record.hr}, 步数=${record.steps}, 活动当量=${record.actiCount}');
  },
  onDone: () => print('运动记录同步完成'),
  onError: (e) => print('同步失败: $e'),
);
```

**同步历史活动信息（仅 BOR02）**

```dart
// ⚠️ 注意：仅适用于只有两个温度传感器的型号（如 BOR02）
device.syncHistoryActivities(deviceId).listen(
  (activity) {
    print('活动记录:');
    print('  时间: ${activity.utc}');
    print('  设备状态: ${activity.deviceState}');
    print('  电量: ${activity.activeInfo.powerLevel}%');
    print('  步数: ${activity.activeInfo.steps}');
    print('  站立时长: ${activity.activeInfo.activeSeconds} 秒');
    print('  温度组数: ${activity.temperatureGroups.length}');

    for (var i = 0; i < activity.temperatureGroups.length; i++) {
      final temp = activity.temperatureGroups[i];
      print('  温度${i + 1}: A=${temp.tempA.toStringAsFixed(1)}°C, B=${temp.tempB.toStringAsFixed(1)}°C');
    }
  },
  onDone: () => print('活动信息同步完成'),
  onError: (e) => print('同步失败: $e'),
);
```

**工作原理**

SDK 会根据数据量自动选择最优模式，开发者无需关心内部切换细节：

| 模式 | 触发条件 | 工作方式 | 数据流行为 |
|------|---------|---------|---------|
| **普通模式** | 历史数据 < 50 条 | 逐条上传，SDK 自动发送 ACK 确认 | 每条数据立即通过 Stream 推送 |
| **连续模式** | 历史数据 ≥ 50 条 | 批量传输，SDK 检测丢包并重传 | 完成后按序逐条通过 Stream 推送 |

**注意事项**:
- ⚠️ 同步期间请保持蓝牙连接稳定
- ⚠️ 同步完成后设备会自动清除历史数据
- ⚠️ 建议在同步前提示用户保持设备靠近手机
- ✅ 连续模式下丢包重传最多 3 次，超过后放弃丢失的数据包
- ✅ Stream API 自动处理普通模式和连续模式的差异

**异常处理**

```dart
try {
  final subscription = device.syncHistoryMeasurements(deviceId).listen(
    (measurement) => print('接收: ${measurement.hr}'),
    onDone: () => print('同步完成'),
    onError: (e) => print('同步错误: $e'),
  );

  // 需要时可以取消订阅
  // await subscription.cancel();
} on BleConnectionException {
  print('设备未连接');
} on AlloopProtocolException catch (e) {
  print('同步失败: ${e.message}');
}
```

**迁移说明**

> 如果您正在使用旧的回调式 API（`syncHistoryMeasurementsCallback`、`syncHistorySportsRecordsCallback`、`syncHistoryActivitiesCallback`），请迁移到新的 Stream API。旧 API 已被标记为 `@Deprecated`，将在未来版本中移除。

### 13. 系统控制

SDK 提供系统级控制功能，允许远程控制设备的关键系统操作。

**⚠️ 重要提示**: 所有系统控制操作都会导致蓝牙连接断开，请谨慎使用。

**重启设备**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

try {
  // 远程重启设备
  await device.rebootDevice();
  print('设备重启指令已发送');
  // ⚠️ 连接会立即断开，需要重新扫描和连接
} on BleConnectionException {
  print('设备未连接，无法重启');
} on AlloopProtocolException catch (e) {
  print('重启指令失败: ${e.message}');
}
```

**恢复出厂设置**

```dart
try {
  // ⚠️ 警告：此操作会清除所有用户数据（不可逆）
  // 建议先同步历史数据到云端
  await device.factoryReset();
  print('设备已恢复出厂设置');
} on BleConnectionException {
  print('设备未连接');
} on AlloopProtocolException catch (e) {
  print('恢复出厂失败: ${e.message}');
}
```

**进入飞行模式**

```dart
try {
  // 进入飞行模式
  await device.enterFlightMode();
  print('设备已进入飞行模式');
} on BleConnectionException {
  print('设备未连接');
}
```

**使用场景说明**:
- **重启设备**: 设备卡死或状态异常时恢复设备状态
- **恢复出厂**: 切换用户、设备转让或清除测试数据
- **飞行模式**: 长途运输或长期存储设备（最小化功耗）

### 14. 设备参数配置

SDK 提供设备参数配置功能，支持测量间隔、用户信息、监测计划等日常配置，以及硬件校准参数（工程师级）。

**设置测量间隔**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 切换到节能模式（延长续航）
await device.setMeasurementInterval(
  MeasurementInterval.eco,  // 15min心率 + 30min血氧，续航 7-10 天
);

// 切换到正常模式（更高数据密度）
await device.setMeasurementInterval(
  MeasurementInterval.normal,  // 2.5min心率 + 5min血氧，续航 3-5 天
);
```

**设置用户信息**

```dart
// 设置用户信息（影响算法精度）
await device.setUserInfo(
  UserInfoRequest(
    gender: Gender.male,
    age: 30,
    weight: 70.5,  // kg
    height: 175,   // cm
  ),
);
```

**OSA 监测计划**

```dart
// 启动 OSA（睡眠呼吸暂停）监测
await device.setOsaMonitoring(enable: true);

// 关闭 OSA 监测（睡眠保护 - 等待用户醒来后自动关闭）
await device.setOsaMonitoring(enable: false);

// 强制立即关闭 OSA 监测
await device.setOsaMonitoring(enable: false, forceClose: true);
```

**自适应运动监测**

```dart
// 启用自适应运动监测（自动识别健走、跑步、骑行等）
await device.setSportsMonitoring(true);

// 关闭自适应运动监测
await device.setSportsMonitoring(false);
```

**⚠️ 硬件校准参数（工程师级）**

```dart
// ⚠️ 警告：仅供生产线/工程师使用，不正确的配置可能导致传感器异常

// 查询 IDAC 配置
final idacConfig = await device.getIdacConfig();

// 查询 LED 电流
final ledCurrent = await device.getLedCurrent();
print('LED1 电流: ${ledCurrent.getLed1CurrentInMa()} mA');

// 查询 TIA 配置
final tiaConfig = await device.getTiaConfig();
```

**注意事项**:
- ✅ 用户信息影响算法精度，建议准确填写
- ✅ OSA 监测支持睡眠保护机制，避免打断用户睡眠
- ✅ 自适应运动监测与手动运动模式不冲突，可同时使用
- ⚠️ 硬件校准参数仅供工程师使用，普通用户不应修改

### 15. 工厂测试

SDK 提供工厂模式测试功能，用于生产线质量保证和硬件校准。

**安全查询电量信息（推荐）**

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 查询电池电量信息（默认安全查询）
final batteryTest = await device.factoryTestManager.testBattery(device.id);

if (batteryTest.isSuccess) {
  print('电池电压: ${batteryTest.voltage} mV (${batteryTest.voltageInVolts.toStringAsFixed(2)} V)');
  print('电量等级: ${batteryTest.batteryLevel}%');
  print('AD 数据: ${batteryTest.adData}');
} else {
  print('测试失败: status=0x${batteryTest.status.toRadixString(16)}');
}
```

**⚠️ 危险操作：ADC 校准**

```dart
// ⚠️ 警告：此操作可能损坏设备，仅在生产线或实验室环境中使用
final calibration = await device.factoryTestManager.testBattery(
  device.id,
  testCommand: 0x01,  // ADC 电压校准
);
print('ADC 校准结果: ${calibration.isSuccess}');
```

**⚠️ 危险操作：设置充电电流**

```dart
// ⚠️ 警告：此操作可能损坏设备，仅在生产线或实验室环境中使用
final currentSet = await device.factoryTestManager.testBattery(
  device.id,
  testCommand: 0x02,  // 设置充电电流
);
print('充电电流设置结果: ${currentSet.isSuccess}');
```

**注意事项**

- ✅ 默认查询（testCommand=0x00）是安全的，不会损坏设备
- ⚠️ ADC 校准（0x01）和充电电流设置（0x02）是危险指令，请谨慎使用
- 🏭 工厂测试功能需要设备处于工厂模式才能执行
- 📋 详细协议请参考 `docs/Alloop蓝牙协议03.md` § 7.35

### 16. 断开连接

```dart
await device.disconnect();
```

### 17. 释放 SDK 资源

```dart
// 应用退出时调用
await AlloopBlue.instance.dispose();
```

### 11. 实时数据监听

SDK 提供完整的实时数据监听功能，支持 PPG、ACC、Gyro 和 SFLP 四种数据类型：

```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 监听实时 PPG 数据（心率血氧原始信号）
device.getPpgDataStream().listen((ppgData) {
  print('PPG采样点数: ${ppgData.samples.length}');
  print('绿光信号: ${ppgData.samples.first.ledG}');
  print('时间戳: ${ppgData.captureTime}');
});

// 监听实时 ACC 数据（加速度计）
device.getAccDataStream().listen((accData) {
  print('ACC采样点数: ${accData.samples.length}');
  final sample = accData.samples.first;
  print('加速度: X=${sample.accelX}, Y=${sample.accelY}, Z=${sample.accelZ}');
});

// 监听实时 Gyro 数据（陀螺仪）
device.getGyroDataStream().listen((gyroData) {
  print('Gyro采样点数: ${gyroData.samples.length}');
  final sample = gyroData.samples.first;
  print('角速度: X=${sample.gyroX}, Y=${sample.gyroY}, Z=${sample.gyroZ}');
});

// 监听实时 SFLP 数据（四元数姿态）
device.getSflpDataStream().listen((sflpData) {
  print('SFLP采样点数: ${sflpData.samples.length}');
  final sample = sflpData.samples.first;
  print('四元数: X=${sample.sflpX}, Y=${sample.sflpY}, Z=${sample.sflpZ}, W=${sample.sflpW}');
});

// 监听实时测量结果（心率血氧计算结果）
device.getMeasurementResultStream().listen((result) {
  if (result.hr != null) {
    print('心率: ${result.hr} bpm (置信度: ${result.conf})');
  }
  if (result.spo2 != null) {
    print('血氧: ${result.spo2}%');
  }
});
```

### 12. 丢帧检测与监控

SDK 提供智能的丢帧检测功能，基于 PackCount 连续性监控数据传输质量：

```dart
// 监听丢帧事件
device.getFrameLossStream().listen((lossEvent) {
  print('检测到丢帧: ${lossEvent.lostFrames}');
  print('数据类型: ${lossEvent.dataTypeName}');
  print('丢帧率: ${(lossEvent.lossRate * 100).toStringAsFixed(1)}%');

  // 根据丢帧率采取相应措施
  if (lossEvent.lossRate > 0.1) {
    print('警告：丢帧率过高，建议检查设备连接或信号强度');
  }
});

// 获取丢帧统计信息
final stats = device.getFrameLossStatistics();
if (stats != null) {
  print('丢帧统计:');
  print('  总包数: ${stats.totalPackets}');
  print('  丢包数: ${stats.lostPackets}');
  print('  丢包率: ${(stats.lossRate * 100).toStringAsFixed(2)}%');
}

// 打印完整的丢帧统计报告
device.printFrameLossStatistics();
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

### 2. 设备信息与 MAC 地址获取

SDK 统一采用**连接后读取 BLE 特征**的方式获取设备信息，以兼容 iOS 和 Android：

- 连接设备后，SDK 会自动读取 Device Information Service (UUID: `180a`)
- 读取完整的设备信息：制造商(0x2A29)、序列号(0x2A25)、固件版本(0x2A26)、硬件版本(0x2A27)
- 从 System ID 特征 (UUID: `2a23`) 读取 MAC 地址并更新内部设备信息
- 授权时使用该 MAC 地址计算公钥
- 所有设备信息会被缓存，避免重复读取

### 3. 授权流程

SDK 在连接设备时会**自动完成授权**，开发者无需手动处理授权流程：

1. **Step 0**: SDK 自动请求随机密钥 KS
2. **Step 1**: SDK 自动发送 HashedId3 验证身份
3. 授权成功后，`connect()` 或 `connectAndSetup()` 方法返回完整的设备状态信息（电量、步数、温度等）

**注意**: 授权过程对调用者透明，只需调用 `connect()` 或 `connectAndSetup()` 即可完成连接和授权。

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

设备断开连接后，授权状态会失效。重新连接时，SDK 会自动重新执行授权流程，开发者只需调用 `connect()` 或 `connectAndSetup()` 即可。

### 6. 蓝牙配对 vs 用户绑定

SDK 中涉及两个容易混淆的概念，请务必区分：

#### 蓝牙配对 (Bluetooth Bonding/Pairing)

- **层级**: 系统级，由 Android/iOS 操作系统管理
- **目的**: 建立加密的蓝牙连接，保护数据传输安全
- **持久性**: 永久保存在系统中，卸载 APP 不会清除
- **触发时机**: 订阅需要加密的 BLE 特征时自动触发，或手动调用 `createBond()`
- **对应 API**:
  - `BleDeviceManager.createBond()` - 创建蓝牙配对
  - `BleDeviceManager.getBondState()` - 查询配对状态
- **使用场景**: SDK 内部自动处理，一般无需开发者关心

#### 用户绑定 (User Binding)

- **层级**: 应用级，由 APP 和设备固件管理
- **目的**: 将用户信息（性别、年龄、体重、身高等）写入设备固件
- **持久性**: 存储在设备固件中，切换用户或恢复出厂后清除
- **触发时机**: 设备首次使用或切换用户时，APP 主动调用
- **对应 API**:
  - `AlloopDevice.bindUser()` - 绑定用户信息（协议 0x03）
  - `SessionManager.bindUser()` - 底层协议方法
- **使用场景**: 用户首次使用设备，或切换设备使用者时

#### 使用示例

```dart
// ✅ 正确：连接设备（SDK 自动处理蓝牙配对）
final authResponse = await device.connect();

// ✅ 正确：首次使用时绑定用户信息
if (authResponse.needBind) {
  final request = BindingRequest(
    userId: 12345,
    gender: Gender.male,
    age: 30,
    weight: 70.5,
    height: 175,
  );
  await device.bindUser(request: request);
}
```

**关键区别**:
- **蓝牙配对**是前提条件，确保通信安全，SDK 自动处理
- **用户绑定**是业务逻辑，将用户资料写入设备，需 APP 主动调用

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
│  连接管理: BleStateManager, BleDeviceScanner,             │
│           BleDeviceManager                                │
│  业务管理: BaseBusinessManager (基类) + 8个业务管理器      │
│  基础组件: StreamManager<T> (流管理辅助类)                │
│  协议处理: AlloopProtocolHandler, BleCommandQueue        │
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
5. **模板方法模式**: BaseBusinessManager 提供统一的命令发送模板，子类专注业务逻辑
6. **组合优于继承**: StreamManager\<T\> 作为辅助类，通过组合方式复用流管理逻辑

### 通信流程

#### 1. 设备连接流程

```
扫描设备 → 建立BLE连接 → 发现服务 → 读取特征(MAC地址) → 订阅通知 → 自动授权
```

**说明**: 调用 `connect()` 或 `connectAndSetup()` 时，SDK 会自动完成上述所有步骤，包括授权。

#### 2. 授权流程（SDK 自动执行）

```
Step 0: 请求KS密钥
  SDK发送: [0x01, 0x00]
  设备响应: [0x81, 0x00, randomKey]

Step 1: 验证密钥
  计算公钥: publicKey = MAC[5] ^ MAC[4] ^ MAC[3]
  计算Hash: hash = SM3([publicKey, randomKey])
  SDK发送: [0x01, 0x01, hash[29], hash[30], hash[31]]
  设备响应: [0x81, 0x01, 0x00, 设备状态...]
```

**说明**: 此流程由 SDK 在 `connect()` 或 `connectAndSetup()` 内部自动执行，开发者无需手动处理。

#### 3. 数据交互流程

```
用户调用 API
    ↓
AlloopDevice (外部API层)
    ↓
HistoryDataManager (核心层)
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

### 智能优先级命令队列机制

SDK 采用**智能优先级队列**机制确保通信的可靠性和响应性：

#### 核心特性

1. **5级优先级队列**: Critical、High、Normal、Low、Background
2. **智能中断机制**: Critical/High 优先级命令可中断低优先级命令
3. **自动重试**: 失败的指令会自动重试（默认最多 3 次）
4. **差异化超时**: 不同优先级使用不同超时时间（1-10秒）
5. **响应匹配**: 自动匹配请求与响应帧类型
6. **队列统计**: 可选的性能统计和监控功能

#### 优先级定义

| 优先级 | 说明 | 示例命令 | 超时时间 | 可中断 |
|--------|------|----------|----------|--------|
| **Critical** | 最高优先级，可中断任何命令 | 设备重启、紧急停止测量 | 5秒 | ❌ |
| **High** | 高优先级，可中断Normal/Low/Background | 授权流程、系统控制、状态查询 | 10秒 | ❌ |
| **Normal** | 普通优先级，默认业务命令 | 参数设置、历史数据同步 | 5秒 | ✅ |
| **Low** | 低优先级，后台任务 | ACK确认包、快速响应 | 3秒 | ✅ |
| **Background** | 最低优先级，非紧急任务 | 工厂测试、统计上报 | 1秒 | ✅ |

#### 智能中断流程

```
Critical/High 命令到达
    ↓
检查当前执行命令优先级
    ↓
如果优先级较低 → 等待完成或强制中断（最大500ms）
    ↓
立即执行高优先级命令
    ↓
完成后继续执行被中断的命令
```

#### 命令处理流程

```
发送命令
    ↓
确定优先级
    ↓
加入对应优先级队列
    ↓
检查是否需要中断当前命令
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

### 基础组件

为提高代码复用性和可维护性，SDK 引入了两个核心基础组件：

#### BaseBusinessManager（业务管理器基类）

**职责**: 为所有业务管理器提供统一的基础能力

**核心功能**:
- 统一命令发送：自动处理协议编码、响应验证、异常处理
- 响应类型验证：自动验证响应命令码（如 0x01 → 0x81）
- 统一日志格式：所有子类的日志自动添加管理器前缀
- Fire-and-forget 发送：支持无需响应的 ACK 确认包

**优势**: 减少 30-40% 的重复代码，提高代码一致性和可维护性

#### StreamManager\<T\>（泛型流管理辅助类）

**职责**: 管理设备数据流的生命周期

**核心功能**:
- 懒加载流创建：首次订阅时才创建流，节省资源
- 订阅追踪：自动管理订阅生命周期，防止泄漏
- 多设备支持：为每个设备维护独立的流和订阅
- 统一清理：设备断开时自动清理所有相关资源

**优势**: 通过组合方式复用流管理逻辑，避免在每个管理器中重复实现

详细使用示例请参考 [代码导航地图](docs/CODE_MAP.md) 中的"基础组件架构"章节。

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

    // 5. 连接设备（自动授权）
    try {
      final authResponse = await device.connectAndSetup();

      print('设备连接并初始化成功！');
      print('电量: ${authResponse.batteryLevel}%');
      print('步数: ${authResponse.steps}');
      print('温度: ${authResponse.tempA}°C');

      // 6. 监听设备状态和事件
      // 监听设备状态同步
      device.deviceStatusStream.listen((status) {
        print('设备状态更新: 电量=${status.batteryLevel}%, 步数=${status.steps}');
      });

      // 监听设备事件
      device.eventStatusStream.listen((event) {
        if (event.errorCode != 0) {
          print('设备错误: ${event.errorCode}');
        }
      });

      // 7. 主动查询设备状态
      final status = await device.queryDeviceStatus();
      print('当前设备状态: ${status.deviceState}');

      // 8. 执行其他操作...
      await Future.delayed(Duration(seconds: 5));

      // 9. 断开连接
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

  // 10. 停止扫描
  await AlloopBlue.instance.stopScan();

  // 11. 取消订阅
  await subscription.cancel();

  // 12. 释放资源
  await AlloopBlue.instance.dispose();
}
```

## 开发计划

- [x] **阶段1**: 基础框架 + 最小可验证流程（已完成）
  - 蓝牙状态管理、设备扫描、连接、授权
  - 设备状态查询与监听（主动查询 + 设备主动上报）
  - 协议编解码、命令队列、异常处理

- [x] **阶段2**: 核心服务完善（已完成）
  - ✅ 工作模式与参数配置
  - ✅ 测量控制（心率、血氧、运动模式）
  - ✅ 实时数据监听（PPG、ACC、Gyro、SFLP）
  - ✅ 丢帧检测与重传机制
  - ✅ 简化ACK应答格式
  - ✅ 历史数据同步（普通模式 + 连续模式，支持丢包重传）
  - ✅ 系统控制（重启、恢复出厂、飞行模式）
  - ⏳ OTA 固件升级

- [ ] **阶段3**: 完善与测试（计划中）
  - 单元测试、性能优化、文档完善

## 文档

详细文档请参考 `docs/` 目录：

### 快速导航（推荐优先阅读）
- [📖 快速参考手册](docs/QUICK_REFERENCE.md) - 协议指令速查、核心类索引、常见问题
- [🗺️ 代码导航地图](docs/CODE_MAP.md) - 项目结构、代码定位、修改场景指南

### 架构与协议
- [SDK 架构设计方案](docs/alloop_blue%20SDK架构设计方案.md)
- [业务管理器开发指引](docs/alloop_blue%20SDK管理器开发指引.md) - 完整开发流程、最佳实践、注意事项
- [Alloop 蓝牙协议01 - 基础协议规范、应用指令集和授权指令](docs/Alloop蓝牙协议01.md)
- [Alloop 蓝牙协议02 - 设备状态、事件同步和数据同步指令](docs/Alloop蓝牙协议02.md)
- [Alloop 蓝牙协议03 - 历史数据同步V2、工厂模式和OTA升级](docs/Alloop蓝牙协议03.md)

## 许可证

MIT License
