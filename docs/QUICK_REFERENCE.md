# Alloop Blue SDK 快速参考

> 为 AI 助手和开发者提供的快速查询手册，避免每次都读取大文档

## 📋 目录

- [协议指令速查表](#协议指令速查表)
- [核心类索引](#核心类索引)
- [数据模型索引](#数据模型索引)
- [常见问题索引](#常见问题索引)
- [文档导航](#文档导航)

---

## 🔍 协议指令速查表

### 核心指令（必需）

| 指令类型   | 请求ID   | 响应ID   | 代码常量                          | 文档位置       | 说明             |
|--------|--------|--------|-------------------------------|------------|----------------|
| **授权** | `0x01` | `0x81` | `AlloopCommand.authorization` | 协议01 § 7.1 | 两步授权流程，连接后必须执行 |
| 工作模式设置 | `0x02` | `0x82` | `AlloopCommand.workModeSet`   | 协议01 § 7.2 | 设置正常/绑定/工厂模式   |
| 绑定请求   | `0x03` | `0x83` | `AlloopCommand.binding`       | 协议01 § 7.3 | 绑定用户信息         |

### 配置指令

| 指令类型 | 请求ID   | 响应ID   | 代码常量                             | 文档位置       | 说明           |
|------|--------|--------|----------------------------------|------------|--------------|
| 参数请求 | `0x04` | `0x84` | `AlloopCommand.parameterRequest` | 协议01 § 7.4 | 查询设备参数       |
| 参数设置 | `0x05` | `0x85` | `AlloopCommand.parameterSet`     | 协议01 § 7.5 | 设置IDAC/测量间隔等 |

### 测量控制指令

| 指令类型        | 请求ID              | 响应ID   | 代码常量                             | 文档位置       | 说明               |
|-------------|-------------------|--------|----------------------------------|------------|------------------|
| 停止测量        | `0x06` (Cmd=0x00) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | 停止当前测量           |
| 启动实时心率测量    | `0x06` (Cmd=0x01) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | 启动心率点测           |
| 启动实时血氧测量    | `0x06` (Cmd=0x02) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | 启动血氧点测           |
| 启动运动模式测量    | `0x06` (Cmd=0x03) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | 启动运动模式（户外跑步/步行等） |
| 启动OSAS监测模式  | `0x06` (Cmd=0x04) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | 启动睡眠呼吸暂停监测       |
| 启动血氧算法验证    | `0x06` (Cmd=0x11) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | **工厂模式**下验证血氧算法  |
| 启动心率算法验证    | `0x06` (Cmd=0x12) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | **工厂模式**下验证心率算法  |
| 启动工厂血氧免心率验证 | `0x06` (Cmd=0x13) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | **工厂模式**下血氧免心率验证 |
| 启动OSA验证测量   | `0x06` (Cmd=0x14) | `0x86` | `AlloopCommand.startMeasurement` | 协议01 § 7.6 | **工厂模式**下OSA验证   |

### 状态与控制

| 指令类型   | 请求ID   | 响应ID   | 代码常量                                | 文档位置        | 说明           |
|--------|--------|--------|-------------------------------------|-------------|--------------|
| 设备状态请求 | `0x07` | `0x87` | `AlloopCommand.deviceStatusRequest` | 协议02 § 7.7  | 查询电量/温度/步数等  |
| 设备状态同步 | `0x10` | `0x90` | `AlloopCommand.deviceStatusSync`    | 协议02 § 7.10 | 设备主动上报状态     |
| 事件状态同步 | `0x11` | `0x91` | `AlloopCommand.eventStatusSync`     | 协议02 § 7.11 | 设备主动上报事件     |
| 系统控制   | `0x08` | `0x88` | `AlloopCommand.systemControl`       | 协议02 § 7.8  | 重启/恢复出厂/飞行模式 |
| OTA升级  | `0x09` | `0x89` | `AlloopCommand.otaUpgradeRequest`   | 协议02 § 7.9  | 进入OTA升级模式    |

### 实时数据同步

| 指令类型    | 请求ID | 响应ID   | 代码常量                                    | 文档位置        | 说明              |
|---------|------|--------|-----------------------------------------|-------------|-----------------|
| 实时PPG数据 | -    | `0x12` | `AlloopCommand.realTimePpgDataSync`     | 协议02 § 7.12 | PPG原始数据（设备主动推送） |
| 实时ACC数据 | -    | `0x13` | `AlloopCommand.realTimeAccDataSync`     | 协议02 § 7.13 | 加速度数据（设备主动推送）   |
| 实时测量结果  | -    | `0x15` | `AlloopCommand.realTimeMeasurementSync` | 协议02 § 7.16 | 心率/血氧测量结果       |

### 历史数据同步

| 指令类型         | 请求ID | 响应ID   | 代码常量                              | 文档位置        | 说明                             |
|--------------|------|--------|-----------------------------------|-------------|--------------------------------|
| 历史测量信息       | -    | `0x40` | `AlloopCommand.historyMeasurementsSync` | 协议02 § 7.19 | 历史心率血氧数据（普通模式：逐条确认）            |
| 历史测量信息确认     | -    | `0xC0` | `AlloopCommand.historyMeasurementsConfirm` | 协议02 § 7.19 | 历史测量信息接收确认                     |
| 历史运动记录       | -    | `0x41` | `AlloopCommand.historySportsRecordsSync` | 协议02 § 7.20 | 历史运动模式记录（普通模式：逐条确认）            |
| 历史运动记录确认     | -    | `0xC1` | `AlloopCommand.historySportsRecordsConfirm` | 协议02 § 7.20 | 历史运动记录接收确认                     |
| 历史活动信息       | -    | `0x43` | `AlloopCommand.historyActivitiesSync` | 协议02 § 7.22 | 历史活动数据（普通模式：逐条确认）              |
| 历史活动信息V2     | -    | `0x47` | `AlloopCommand.historyActivitiesV2Sync` | 协议03 § 7.23 | 历史活动数据V2（仅BOR02，普通模式：逐条确认）     |
| 历史活动信息V2确认   | -    | `0xC7` | `AlloopCommand.historyActivitiesV2Confirm` | 协议03 § 7.23 | 历史活动信息V2接收确认                   |
| 离线OSA测量数据同步  | -    | `0x48` | `AlloopCommand.offlineOsaDataSync`     | 协议03 § 7.26 | 离线OSA原始数据（**无需应答**，通过启动OSAS监测触发） |
| 历史信息连续模式切换   | -    | `0x49` | `AlloopCommand.historyContinuousSync`    | 协议03 § 7.25 | 切换到连续模式（≥50条记录）                |
| 历史信息连续模式切换确认 | -    | `0xC9` | `AlloopCommand.historyContinuousSyncConfirm` | 协议03 § 7.25 | 连续模式切换确认                       |
| 历史信息连续同步完成   | -    | `0x4B` | `AlloopCommand.historyContinuousSyncComplete` | 协议03 § 7.24 | 连续模式同步完成（含丢包重传信息，APP→设备单向通知） |

### 工厂模式指令（⚠️ 无需BCC校验）

**重要**: 工厂模式测试指令都不需要BCC校验

| 指令类型      | 请求ID   | 响应ID   | 文档位置        | 说明                |
|-----------|--------|--------|-------------|-------------------|
| 退出工厂模式    | `0x20` | `0xA0` | 协议03 § 7.28 | 退出工厂测试            |
| 进入船运模式    | `0x21` | `0xA1` | 协议03 § 7.29 | 进入船运/休眠模式         |
| PPG测试     | `0x22` | `0xA2` | 协议03 § 7.30 | PPG传感器测试          |
| 加速度测试     | `0x23` | `0xA3` | 协议03 § 7.31 | 加速度传感器测试          |
| LED测试     | `0x24` | `0xA4` | 协议03 § 7.34 | LED灯测试            |
| 陀螺仪测试     | `0x25` | `0xA5` | 协议03 § 7.32 | 陀螺仪传感器测试          |
| 电量测试      | `0x26` | `0xA6` | 协议03 § 7.35 | 电量检测、ADC校准、充电电流设置 |
| 烧码指令      | `0x27` | `0xA7` | 协议03 § 7.36 | 烧录SN码、MAC码、尺寸码等   |
| 验证指令      | `0x28` | `0xA8` | 协议03 § 7.37 | 验证SN码、MAC码等       |
| 温度测试      | `0x29` | `0xA9` | 协议03 § 7.38 | 获取当前温度            |
| 蓝牙载波测试    | `0x2A` | `0xAA` | 协议03 § 7.39 | 蓝牙载波测试            |
| 充放电测试     | `0x2B` | `0xAB` | 协议03 § 7.40 | 充放电测试             |
| 四元数测试     | `0x2D` | `0xAD` | 协议03 § 7.33 | 四元数数据测试           |
| 设备状态设置    | `0x2E` | `0xAE` | 协议03 § 7.44 | 工厂模式下设置设备状态       |

---

## 📦 核心类索引

### API 层（外部接口）

| 类名               | 文件路径                             | 职责       | 关键方法                                                |
|------------------|----------------------------------|----------|-----------------------------------------------------|
| **AlloopBlue**   | `lib/src/api/alloop_blue.dart`   | SDK单例主入口 | `initialize()`, `startScan()`, `getDevice()`        |
| **AlloopDevice** | `lib/src/api/alloop_device.dart` | 设备实例封装   | `connect()`, `authorize()`, `connectAndAuthorize()` |

### 连接管理（Core Layer）

| 类名                   | 文件路径                                                    | 职责        | 关键方法                                                  |
|----------------------|---------------------------------------------------------|-----------|-------------------------------------------------------|
| **BleStateManager**  | `lib/src/core/managers/connect/ble_state_manager.dart`  | 蓝牙适配器状态管理 | `isBluetoothAvailable`, `bluetoothStateStream`        |
| **BleDeviceScanner** | `lib/src/core/managers/connect/ble_device_scanner.dart` | 设备扫描与过滤   | `startScan()`, `stopScan()`, `deviceDiscoveredStream` |
| **BleDeviceManager** | `lib/src/core/managers/connect/ble_device_manager.dart` | 设备连接与重连   | `connect()`, `disconnect()`, `connectionStateStream`  |

### 基础组件（Core Layer）

| 类名                      | 文件路径                                                             | 职责       | 关键方法                                                 |
|-------------------------|------------------------------------------------------------------|----------|------------------------------------------------------|
| **BaseBusinessManager** | `lib/src/core/managers/business/base/base_business_manager.dart` | 业务管理器基类  | `sendCommand()`, `sendCommandNoResponse()`, `log()`  |
| **StreamManager\<T\>**  | `lib/src/core/managers/business/base/stream_manager.dart`        | 泛型流管理辅助类 | `getStream()`, `add()`, `clearDevice()`, `dispose()` |

### 业务管理（Core Layer）

| 类名                       | 文件路径                                                         | 职责        | 协议支持                            | 重构状态      |
|--------------------------|--------------------------------------------------------------|-----------|---------------------------------|-----------|
| **SessionManager**       | `lib/src/core/managers/business/session_manager.dart`        | 设备授权管理    | 0x01/0x81                       | ✅ 已重构     |
| **DeviceStatusManager**  | `lib/src/core/managers/business/device_status_manager.dart`  | 设备状态查询与监听 | 0x07/0x87, 0x10/0x90, 0x11/0x91 | ✅ 已重构     |
| **DeviceConfigManager**  | `lib/src/core/managers/business/device_config_manager.dart`  | 设备参数配置    | 0x04/0x84, 0x05/0x85            | ⏳ 待重构     |
| **MeasurementManager**   | `lib/src/core/managers/business/measurement_manager.dart`    | 测量控制      | 0x06/0x86                       | ⏳ 待重构     |
| **RealtimeDataManager**  | `lib/src/core/managers/business/realtime_data_manager.dart`  | 实时数据监听    | 0x12, 0x13, 0x15                | ⏳ 待重构     |
| **HistoryDataManager**   | `lib/src/core/managers/business/history_data_manager.dart`   | 历史数据管理    | 0x40/0xC0, 0x41/0xC1, 0x47/0xC7, 0x49/0xC9, 0x4B | ✅ 已完成     |
| **SystemControlManager** | `lib/src/core/managers/business/system_control_manager.dart` | 系统控制      | 0x08/0x88                       | ⏳ 待重构     |
| **OtaManager**           | `lib/src/core/managers/business/ota_manager.dart`            | OTA固件升级   | 0x09/0x89                       | ⏳ 待重构     |
| **FactoryTestManager**   | `lib/src/core/managers/business/factory_test_manager.dart`   | 工厂模式指令（无 BCC） | 0x20-0x30, 0x50, 0x55           | ✅ 完整覆盖 |

### 协议与队列（Core Layer）

| 类名                        | 文件路径                                                 | 职责     | 关键方法                                |
|---------------------------|------------------------------------------------------|--------|-------------------------------------|
| **AlloopProtocolHandler** | `lib/src/core/protocol/alloop_protocol_handler.dart` | 协议编解码  | `encodeFrame()`, `decodeFrame()`    |
| **BleCommandQueue**       | `lib/src/core/queue/ble_command_queue.dart`          | 智能优先级队列管理 | `enqueue()`, `dequeue()`, `clear()`, `setPriority()` |
| **BleCommand**            | `lib/src/core/queue/ble_command.dart`                | 命令模型   | 命令数据封装（含优先级）                              |
| **CommandPriority**       | `lib/src/core/queue/command_priority.dart`          | 命令优先级枚举 | `critical`, `high`, `normal`, `low`, `background` |
| **PriorityQueueConfig**   | `lib/src/config/priority_queue_config.dart`         | 优先级队列配置 | `defaultConfig()`, `minimal()`, `enableInterrupt` |

### 适配器层

| 类名                         | 文件路径                                             | 职责                    | 说明           |
|----------------------------|--------------------------------------------------|-----------------------|--------------|
| **BleAdapter**             | `lib/src/core/interfaces/ble_adapter.dart`       | 蓝牙适配器接口               | 抽象接口         |
| **FlutterBluePlusAdapter** | `lib/src/adapter/flutter_blue_plus_adapter.dart` | flutter_blue_plus适配实现 | 实现BleAdapter |

---

## 📊 数据模型索引

| 模型类                     | 文件路径                                        | 说明       | 对应协议                                                          |
|-------------------------|---------------------------------------------|----------|---------------------------------------------------------------|
| **DeviceState**         | `lib/src/models/device_state.dart`              | 设备状态枚举     | Bind, Idle, Wearing, Measuring, Inbox, Factory, Sports, Sleep |
| **DeviceStatus**        | `lib/src/models/device_status.dart`             | 设备状态数据     | 电量、温度、步数、电压等 (0x87, 0x10)                                     |
| **EventStatus**         | `lib/src/models/event_status.dart`              | 事件状态数据     | 充电事件、硬件故障、运动事件等 (0x11)                                        |
| **AuthResponse**        | `lib/src/models/auth_response.dart`             | 授权响应数据     | 授权成功返回的完整设备信息 (0x81)                                          |
| **BatteryTestResponse** | `lib/src/models/battery_test_response.dart`     | 电量测试响应数据   | status, adData, voltage, batteryLevel (0xA6)                  |
| **HistoryMeasurement**  | `lib/src/models/history/history_measurement.dart` | 历史测量信息模型   | 心率、血氧、呼吸率、活动当量等 (0x40)                                        |
| **HistorySport**  | `lib/src/models/history/history_sport.dart` | 历史运动记录模型   | 运动模式心率、步数、活动当量 (0x41)                                         |
| **HistoryActivity**     | `lib/src/models/history/history_activity.dart`   | 历史活动信息模型V2 | 电量、步数、温度（15组×2）等 (0x47，仅BOR02)                               |

---

## ❓ 常见问题索引

### Q1: 如何连接并授权设备？

**快速答案:**
```dart
final device = AlloopBlue.instance.getDevice(deviceId);
final authResponse = await device.connectAndAuthorize();
```

**详细文档:**
- API使用: `README.md` § 6
- 授权流程: `docs/蓝牙连接设备授权流程参考.md`
- 协议规范: `docs/Alloop蓝牙协议01.md` § 7.1

---

### Q2: 如何查询设备状态（电量、温度）？

**快速答案:**
```dart
// 方式1: 主动查询
final status = await device.queryDeviceStatus();
print('电量: ${status.batteryLevel}%');

// 方式2: 监听设备主动上报
device.deviceStatusStream.listen((status) {
  print('温度: ${status.tempA}°C');
});
```

**详细文档:**
- 协议规范: `docs/Alloop蓝牙协议02.md` § 7.7, 7.10
- 实现代码: `lib/src/core/managers/business/device_status_manager.dart`

---

### Q3: 如何启动心率/血氧测量？

**快速答案:**
```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 启动心率测量
await device.startHeartRateMeasurement();

// 启动血氧测量
await device.startBloodOxygenMeasurement();

// 启动运动模式
await device.startSportMode(SportType.outdoorRunning);

// 停止测量
await device.stopMeasurement();
```

**详细文档:**
- 协议规范: `docs/Alloop蓝牙协议01.md` § 7.6
- API 使用: `README.md` § 9 测量控制

---

### Q4: 如何监听实时PPG/ACC数据？

**快速答案:**
```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 监听实时PPG数据（设备主动推送）
device.getPpgDataStream().listen((ppgData) {
  print('绿光: ${ppgData.ledG}');
  print('红光: ${ppgData.ledRed}');
});

// 监听实时加速度数据（设备主动推送）
device.getAccDataStream().listen((accData) {
  print('X轴: ${accData.accelX}');
  print('Y轴: ${accData.accelY}');
});

// 监听实时测量结果（心率/血氧）
device.getMeasurementResultStream().listen((result) {
  print('心率: ${result.hr}, 血氧: ${result.spo2}');
});
```

**详细文档:**
- 协议规范: `docs/Alloop蓝牙协议02.md` § 7.12, 7.13, 7.16
- API 使用: `README.md` § 9 测量控制

---

### Q5: 如何同步历史数据？

**快速答案:**
```dart
// 获取设备实例
final device = AlloopBlue.instance.getDevice(deviceId);

// 同步历史测量数据（心率/血氧）- Stream API
device.syncHistoryMeasurements(deviceId).listen(
  (measurement) {
    // 逐条接收数据（普通模式逐条回调，连续模式完成后批量回调）
    print('心率: ${measurement.hr}, 血氧: ${measurement.spo2}');
  },
  onDone: () => print('同步完成'),
  onError: (e) => print('同步失败: $e'),
);

// 同步历史活动数据（仅 BOR02 支持）
device.syncHistoryActivities(deviceId).listen(
  (activity) {
    print('步数: ${activity.activeInfo.steps}, 电量: ${activity.activeInfo.powerLevel}%');
  },
  onDone: () => print('同步完成'),
  onError: (e) => print('同步失败: $e'),
);

// 同步历史运动记录
device.syncHistorySportsRecords(deviceId).listen(
  (record) {
    print('心率: ${record.hr}, 步数: ${record.steps}');
  },
  onDone: () => print('同步完成'),
  onError: (e) => print('同步失败: $e'),
);
```

**核心特性:**
- 🎯 **Stream API**: 统一的流式接口，符合 Dart 惯用法
- 🤖 **自动模式选择**: SDK 根据记录数量自动选择最优同步模式
- 📦 **普通模式** (< 50条): 逐条确认，可靠性高，适合少量数据
- 🚀 **连续模式** (≥ 50条): 批量传输，速度快，支持丢包检测和重传

**详细文档:**
- 协议规范: `docs/Alloop蓝牙协议02.md` § 7.19, 7.20, 7.22, 协议03 § 7.23-7.25
- API 使用: `README.md` § 10 历史数据同步

---

### Q6: 协议数据帧格式是什么？

**快速答案:**
```
┌──────────┬──────────────┬──────────┐
│ Type     │   Content    │   BCC    │
│ (1字节)  │  (N字节)     │  (1字节) │
└──────────┴──────────────┴──────────┘
```

**重要规则:**
- **无帧头**: 直接 Type + Content + BCC（没有 0xAA 0x55）
- **BCC校验**: 所有字节异或运算 `Type ^ Content[0] ^ Content[1] ^ ... ^ Content[N-1]`
- **大端字节序**: 高位在前，如温度值 300 (0x012C) 存储为 `[0x01, 0x2C]`
- **响应匹配**: 响应码 = 请求码 | 0x80，如 0x01 → 0x81, 0x40 → 0xC0

**详细文档:**
- 协议规范: `docs/Alloop蓝牙协议01.md` § 5.8
- 实现代码: `lib/src/core/protocol/alloop_protocol_handler.dart`

---

### Q7: iOS 为什么无法在扫描时获取 MAC 地址？

**快速答案:**
iOS 系统隐私保护，必须连接后通过 BLE 特征读取。

**解决方案:**
1. 连接设备后，SDK 自动读取 Device Information Service (UUID: `180a`)
2. 从 System ID 特征 (UUID: `2a23`) 读取 6 字节 MAC 地址
3. 授权时使用该 MAC 计算公钥

**详细文档:**
- 平台约束: `README.md` § 注意事项 → MAC 地址获取
- 架构说明: `openspec/project.md` § 平台差异

---

### Q8: 设备断开后重连需要重新授权吗？

**快速答案:**
是的，设备断开连接后授权状态失效，重新连接必须再次执行授权流程。

**详细文档:**
- 协议流程: `docs/Alloop蓝牙协议01.md` § 5.7
- 使用说明: `README.md` § 注意事项 → 断线重连

---

### Q9: 如何处理蓝牙相关异常？

**快速答案:**
```dart
try {
  await device.connectAndAuthorize();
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

**异常类型:**
- `BlePermissionException` - 权限异常
- `BleAdapterDisabledException` - 蓝牙未开启
- `BleConnectionException` - 连接异常
- `AlloopAuthException` - 授权异常
- `AlloopProtocolException` - 协议异常

**详细文档:**
- 异常定义: `lib/src/core/exceptions/alloop_blue_exception.dart`
- 使用示例: `README.md` § 注意事项 → 异常处理

---

### Q10: 历史数据同步常见问题

**Q10.1: 连续模式下丢包如何处理？**

SDK 自动检测丢包并重传：
- 检测机制：序列号（seq）连续性检查
- 重传策略：最多重传 3 次
- 状态码：0x00 成功，0x01 重传，0xFF 放弃

**Q10.2: 如何判断使用了哪种模式？**

```dart
await device.syncHistoryMeasurements(
  onData: (m) {
    // 调用此回调 → 使用普通模式（< 50条）
  },
  onBatchComplete: (list) {
    // 调用此回调 → 使用连续模式（≥ 50条）
  },
);
```

**Q10.3: HistoryActivity 仅适用于 BOR02？**

是的，HistoryActivity V2 (0x47) 仅适用于只有 2 个温度传感器的型号（如 BOR02）。
- BOR02: 使用 `syncHistoryActivities()`
- 其他型号: 使用历史活动信息 (0x43)

**Q10.4: 同步过程中断开连接怎么办？**

SDK 自动抛出异常，需要重新连接后再次同步：
```dart
try {
  await device.syncHistoryMeasurements(...);
} on BleConnectionException {
  print('连接断开，请重新连接');
  await device.connect();
  // 重试同步
}
```

**Q10.5: 如何提高同步速度？**

连续模式下的优化建议：
- ✅ 提高 MTU 大小（推荐 185+）
- ✅ 减少重试次数（在可接受的丢包率下）
- ✅ 批量处理数据（在 `onBatchComplete` 中处理）

**详细文档:**
- 实现代码: `lib/src/core/managers/business/history_data_manager.dart`
- API 使用: `README.md` § 10 历史数据同步

---

## 📚 文档导航

### 核心文档

| 文档         | 路径                        | 内容概要             |
|------------|---------------------------|------------------|
| **README** | `README.md`               | SDK概述、快速开始、API使用 |
| **代码导航**   | `docs/CODE_MAP.md`        | 项目结构、代码定位指南      |
| **快速参考**   | `docs/QUICK_REFERENCE.md` | 本文档              |

### 协议文档

| 文档       | 路径                     | 内容概要                        |
|----------|------------------------|-----------------------------|
| **协议01** | `docs/Alloop蓝牙协议01.md` | 基础规范、服务定义、核心指令（授权、绑定、参数、测量） |
| **协议02** | `docs/Alloop蓝牙协议02.md` | 设备状态、事件同步、实时数据、历史数据         |
| **协议03** | `docs/Alloop蓝牙协议03.md` | 工厂模式、调试指令、OTA升级             |

### 架构文档

| 文档          | 路径                               | 内容概要                  |
|-------------|----------------------------------|-----------------------|
| **授权流程**    | `docs/蓝牙连接设备授权流程参考.md`           | 授权流程详解、公钥计算、SM3哈希     |
| **开发指南**    | `docs/蓝牙通信开发入门指南.md`             | BLE开发入门、平台配置          |
| **业务管理器开发** | `docs/alloop_blue SDK管理器开发指引.md` | 业务管理器完整开发流程、最佳实践、注意事项 |

### OpenSpec 文档

| 文档          | 路径                    | 内容概要               |
|-------------|-----------------------|--------------------|
| **项目上下文**   | `openspec/project.md` | 项目目标、技术栈、架构模式、约束   |
| **Agent指南** | `openspec/AGENTS.md`  | OpenSpec 工作流程、提案模板 |

---

## 🎯 AI 助手使用建议

### 📖 读取策略

1. **优先查询本文档**: 避免读取大文档，先在此快速查找
2. **按需读取协议**: 根据任务需要，只读取相关章节
   - 授权相关 → 协议01 § 7.1
   - 状态查询 → 协议02 § 7.7, 7.10
   - 实时数据 → 协议02 § 7.12-7.18
   - 历史数据 → 协议02 § 7.19-7.22, 协议03 § 7.23-7.25
3. **使用偏移读取**: 对于大文件，使用 `offset` 和 `limit` 参数

### 🔧 工具使用

- **文件搜索**: 优先使用 `Glob` 而非 `Bash find`
- **内容搜索**: 优先使用 `Grep` 而非 `Bash grep`
- **并行调用**: 当操作独立时，并行调用多个工具
- **复杂搜索**: 需要多轮搜索时，使用 `Task` agent

### 📊 上下文管理

- 避免一次性读取所有协议文档（总计约 1600 行）
- 引用代码时使用具体行号（如 `alloop_device.dart:45`）
- 优先使用 `@file` 语法提示相关文件

---

**Q10.6: OSA离线数据同步有什么特殊性？**

OSA离线数据同步（0x48）虽然是历史数据同步的一种，但工作方式特殊：

```dart
// 触发方式：需要先启动OSAS监测模式
await device.startOsasMonitoring();  // 协议7.6, Cmd=0x04

// 监听离线OSA数据（无需应答）
device.getOfflineOsaDataStream().listen((osaData) {
  print('血氧: ${osaData.spo2}%');
  print('PPG数据: ${osaData.ledG}');
  // 注意：监听到0x48时不需要发送0xC8应答
});
```

**关键特性:**
- 🎯 **触发方式**: 通过启动OSAS监测模式（协议7.6，Cmd=0x04）触发
- ⚡ **无需应答**: 监听到0x48时不需要发送0xC8，避免影响同步效率
- 📊 **数据内容**: 包含血氧值和PPG原始数据（3路信号）
- 🔄 **类似实时**: 虽然属于历史数据，但工作方式类似实时数据推送

**历史数据标志位:**
- `HistoryData` 字段的 `bit4` 表示是否有离线OSA记录
- 设备状态请求（0x07）响应中会包含此标志位
- 有OSA记录时，启动OSAS监测模式会触发离线数据同步

## 🔄 更新日志

- **2025-12-05**: 更新历史数据同步功能（新增 5 个协议命令、3 个数据模型、Q10 常见问题）
- **2025-11-27**: 创建快速参考文档，包含协议速查表、类索引、常见问题
