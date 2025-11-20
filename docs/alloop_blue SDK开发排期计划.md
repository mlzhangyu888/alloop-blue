# alloop_blue SDK 开发排期计划

> 项目名称：alloop_blue (Alloop Bluetooth)
> 版本：v1.0.0
> 日期：2025-11-20
> 开发模式：三阶段迭代开发

## 目录
- [1. 排期概览](#1-排期概览)
- [2. 阶段1：基础框架 + 最小可验证流程](#2-阶段1基础框架--最小可验证流程)
- [3. 阶段2：核心服务完善](#3-阶段2核心服务完善)
- [4. 阶段3：完善与测试](#4-阶段3完善与测试)
- [5. 里程碑与交付物](#5-里程碑与交付物)
- [6. 风险评估与应对](#6-风险评估与应对)

---

## 1. 排期概览

### 1.1 总体时间规划

| 阶段 | 目标 | 预估工期 | 交付物 |
|------|------|----------|--------|
| 阶段1 | 基础框架搭建，实现扫描、连接、授权流程 | 5-7 工作日 | 可运行的最小SDK，能完成设备授权 |
| 阶段2 | 完善核心层服务，接通协议主要功能 | 8-10 工作日 | 功能完整的SDK，支持数据交互 |
| 阶段3 | SDK完善，开发 example 验证 | 4-5 工作日 | 生产就绪的SDK + example 验证代码 |
| **总计** | - | **17-22 工作日** | 完整的SDK + 文档 + example |

**说明**：
- **example**：位于 SDK 项目的 `example/` 目录，是开发 SDK 时的边测试边验证工具，功能简单实用
- **testApp**：独立的调试应用项目，需要定制化开发，开发周期约 1-1.5 个月，**不在本次 SDK 开发排期范围内**

### 1.2 阶段划分原则

**阶段1：最小可行产品（MVP）**
- 聚焦核心流程：扫描 -> 连接 -> 授权
- 搭建完整的架构框架
- 验证技术路线可行性

**阶段2：功能完善**
- 实现所有核心服务
- 接通主要协议指令
- 完成数据收发流程

**阶段3：质量保证**
- 完善错误处理
- 开发测试应用
- 优化性能和稳定性

---

## 2. 阶段1：基础框架 + 最小可验证流程

**目标**：搭建SDK基础框架，实现扫描、连接、授权的完整流程，验证架构设计可行性。

**预估工期**：5-7 工作日

### 2.1 任务清单

#### 2.1.1 项目初始化（0.5天）

- [ ] 创建 Flutter Package 项目结构
- [ ] 配置 pubspec.yaml，添加 flutter_blue_plus 依赖
- [ ] 设置项目目录结构（按架构设计方案）
- [ ] 初始化 Git 仓库，配置 .gitignore
- [ ] 创建 README.md 基础文档

**目录结构**：
```
lib/
├── src/
│   ├── adapter/              # 适配器层
│   │   ├── ble_adapter.dart
│   │   └── flutter_blue_plus_adapter.dart
│   ├── core/                 # 核心层
│   │   ├── state/
│   │   ├── scanner/
│   │   ├── device/
│   │   ├── protocol/
│   │   └── auth/
│   ├── api/                  # 外部API层
│   │   ├── alloop_blue.dart
│   │   └── alloop_device.dart
│   ├── models/               # 数据模型
│   └── exceptions/           # 异常定义
├── alloop_blue.dart          # 主入口文件
```

#### 2.1.2 数据模型与异常体系（1天）

**数据模型**：
- [ ] `BleDevice` - 蓝牙设备模型
- [ ] `BleService` - 蓝牙服务模型
- [ ] `BleCharacteristic` - 蓝牙特征值模型
- [ ] `BleAdapterState` - 蓝牙适配器状态枚举
- [ ] `BleConnectionState` - 连接状态枚举
- [ ] `AlloopPacket` - Alloop协议数据包
- [ ] `AlloopResponse` - Alloop响应数据
- [ ] `AuthResponse` - 授权响应数据

**异常体系**：
- [ ] `AlBleException` - 基础异常类
- [ ] `BlePermissionException` - 权限异常
- [ ] `BleAdapterDisabledException` - 蓝牙未开启异常
- [ ] `BleConnectionException` - 连接异常
- [ ] `BleCharacteristicNotFoundException` - 特征值未找到异常
- [ ] `BleTimeoutException` - 超时异常
- [ ] `AlloopProtocolException` - 协议异常
- [ ] `AlloopAuthException` - 授权异常

**常量定义**：
- [ ] `AlloopUuids` - Alloop蓝牙服务和特征值UUID
- [ ] `AlloopCommand` - Alloop协议指令ID枚举

#### 2.1.3 适配器层实现（1.5天）

- [ ] 定义 `BleAdapter` 抽象接口
  - [ ] 蓝牙状态管理接口
  - [ ] 设备扫描接口
  - [ ] 设备连接接口
  - [ ] 服务发现接口
  - [ ] 特征值读写接口
  - [ ] 通知订阅接口
  - [ ] MTU管理接口
  - [ ] RSSI读取接口

- [ ] 实现 `FlutterBluePlusAdapter`
  - [ ] 适配器状态流转换
  - [ ] 扫描功能实现
  - [ ] 连接管理实现
  - [ ] 服务发现实现
  - [ ] 特征值读写实现
  - [ ] 通知订阅实现
  - [ ] 异常捕获与转换（**重点**）
  - [ ] 资源释放管理

**验证点**：
- 能够扫描到蓝牙设备
- 能够连接和断开设备
- 能够读写特征值
- 异常能正确转换为SDK异常类型

#### 2.1.4 协议处理核心（1.5天）

- [ ] 实现 `AlloopProtocolHandler`
  - [ ] 协议数据包编码（`AlloopPacket.toBytes()`）
  - [ ] 协议数据包解码（`AlloopPacket.fromBytes()`）
  - [ ] BCC校验计算与验证
  - [ ] 发送指令方法（`sendCommand()`）
  - [ ] 等待响应机制（使用 Completer + 超时）
  - [ ] 通知数据流管理
  - [ ] 响应与通知分发

**协议实现要点**：
```dart
// 数据帧格式：Type(1byte) + Content + BCC(1byte)

// 编码示例
List<int> toBytes() {
  final bytes = <int>[];
  bytes.add(type);           // Type
  bytes.addAll(content);     // Content
  bytes.add(calculateBCC()); // BCC校验
  return bytes;
}

// 解码示例
static AlloopPacket? fromBytes(List<int> bytes) {
  if (bytes.length < 2) return null;

  final type = bytes[0];
  final bcc = bytes[last];
  final content = bytes.sublist(1, bytes.length - 1);

  // 校验BCC
  if (!verifyBCC(bytes)) return null;

  return AlloopPacket(type: type, content: content);
}
```

- [ ] 实现授权相关数据结构
  - [ ] HashedId3 计算（SM3哈希算法）
  - [ ] 公钥计算（MAC地址后3字节异或）
  - [ ] 授权请求数据包构建
  - [ ] 授权响应解析

**验证点**：
- BCC校验正确计算和验证
- 数据包能正确编解码
- 能够发送指令并接收响应

#### 2.1.5 授权管理器实现（1天）

- [ ] 实现 `AuthManager`
  - [ ] Step 0: 请求随机密钥 KS
  - [ ] Step 1: 发送 HashedId3 验证
  - [ ] 解析授权响应数据（包含设备完整状态）
  - [ ] 授权状态管理
  - [ ] 超时处理（5秒）
  - [ ] 错误处理

**授权流程实现**：
```dart
Future<AuthResponse> authorize(String deviceId, String macAddress) async {
  // Step 0: 请求随机密钥 KS
  final step0Packet = AlloopPacket(
    type: AlloopCommand.authorization,
    content: [0x00], // Step 0
  );

  final step0Response = await _protocolHandler.sendCommand(
    deviceId,
    step0Packet,
    timeout: Duration(seconds: 5),
  );

  final ks = step0Response.content[0];

  // Step 1: 计算并发送 HashedId3
  final publicKey = _calculatePublicKey(macAddress);
  final hashedId3 = _calculateHashedId3(publicKey, ks);

  final step1Packet = AlloopPacket(
    type: AlloopCommand.authorization,
    content: [0x01, ...hashedId3], // Step 1 + HashedId3(3 bytes)
  );

  final step1Response = await _protocolHandler.sendCommand(
    deviceId,
    step1Packet,
    timeout: Duration(seconds: 5),
  );

  // 解析授权响应（包含设备状态）
  return AuthResponse.fromBytes(step1Response.content);
}
```

**验证点**：
- 能够完成两步授权流程
- 能够正确计算公钥和 HashedId3
- 能够解析授权响应中的设备状态

#### 2.1.6 状态管理器（0.5天）

- [ ] 实现 `BleStateManager`
  - [ ] 监听蓝牙适配器状态
  - [ ] 状态流转换和广播
  - [ ] 蓝牙可用性检查

#### 2.1.7 扫描管理器（0.5天）

- [ ] 实现 `BleDeviceScanner`
  - [ ] 启动/停止扫描
  - [ ] 扫描结果过滤（按服务UUID、RSSI）
  - [ ] 设备去重
  - [ ] 扫描结果流管理
  - [ ] 扫描超时处理

**验证点**：
- 能够扫描到 Alloop 设备
- 能够按条件过滤设备

#### 2.1.8 连接管理器（0.5天）

- [ ] 实现 `BleDeviceManager`
  - [ ] 设备连接/断开
  - [ ] 连接状态流管理
  - [ ] 已连接设备列表维护
  - [ ] 连接超时处理（15秒）
  - [ ] 服务发现和缓存

**验证点**：
- 能够连接和断开设备
- 连接状态能正确更新

#### 2.1.9 外部API层（1天）

- [ ] 实现 `AlloopBlue` 单例
  - [ ] `initialize()` - SDK初始化
  - [ ] `dispose()` - 资源释放
  - [ ] `isBluetoothAvailable` - 蓝牙可用性
  - [ ] `bluetoothStateStream` - 蓝牙状态流
  - [ ] `startScan()` / `stopScan()` - 扫描控制
  - [ ] `deviceDiscoveredStream` - 设备发现流
  - [ ] `isScanning` - 扫描状态
  - [ ] `getDevice()` - 获取设备实例
  - [ ] `connectedDevices` - 已连接设备列表

- [ ] 实现 `AlloopDevice`
  - [ ] 设备属性（id, name, rssi）
  - [ ] 连接状态（connectionState, connectionStateStream）
  - [ ] `connect()` / `disconnect()` - 连接控制
  - [ ] `authorize()` - 设备授权
  - [ ] `isConnected` - 连接状态
  - [ ] `isAuthorized` - 授权状态

**验证点**：
- API调用简洁直观
- 能够通过API完成扫描、连接、授权流程

### 2.2 阶段1验收标准

**功能验收**：
- [ ] 能够初始化SDK
- [ ] 能够扫描到 Alloop 设备
- [ ] 能够连接到设备
- [ ] 能够完成授权流程（Step 0 + Step 1）
- [ ] 能够获取授权响应中的设备状态（电量、步数、温度等）
- [ ] 能够断开设备连接

**代码质量**：
- [ ] 代码符合Dart编码规范
- [ ] 关键方法有注释说明
- [ ] 异常处理完整

**验收示例代码**：
```dart
void main() async {
  // 1. 初始化SDK
  await AlloopBlue.instance.initialize();

  // 2. 监听蓝牙状态
  AlloopBlue.instance.bluetoothStateStream.listen((state) {
    print('蓝牙状态: $state');
  });

  // 3. 开始扫描
  await AlloopBlue.instance.startScan(
    BleScanConfig(
      serviceUuids: [AlloopUuids.ringService],
      timeout: Duration(seconds: 10),
    ),
  );

  // 4. 监听发现的设备
  AlloopBlue.instance.deviceDiscoveredStream.listen((device) async {
    print('发现设备: ${device.name} (${device.id})');

    // 5. 连接设备
    await device.connect();
    print('设备已连接');

    // 6. 授权设备
    final authResponse = await device.authorize('AA:BB:CC:DD:EE:FF');
    print('授权成功！');
    print('电量: ${authResponse.batteryLevel}%');
    print('步数: ${authResponse.steps}');
    print('温度A: ${authResponse.tempA}°C');

    // 7. 断开连接
    await device.disconnect();
    print('设备已断开');
  });
}
```

### 2.3 阶段1风险点

| 风险 | 影响 | 应对措施 |
|------|------|----------|
| flutter_blue_plus API变更 | 高 | 使用适配器模式隔离，提前验证API |
| SM3哈希算法实现复杂 | 中 | 查找现成的Dart库或参考实现 |
| 协议理解偏差 | 高 | 与硬件团队确认协议细节 |
| BCC校验错误 | 中 | 编写单元测试验证 |

---

## 3. 阶段2：核心服务完善

**目标**：实现所有核心层服务，接通Alloop协议的主要功能，完成数据收发流程。

**预估工期**：8-10 工作日

### 3.1 任务清单

#### 3.1.1 设备信息服务（0.5天）

- [ ] 实现 `DeviceInfoService`
  - [ ] 读取 Device Information Service (0x180A)
  - [ ] 解析制造商名称（0x2A29）
  - [ ] 解析序列号（0x2A25）
  - [ ] 解析固件版本（0x2A26）
  - [ ] 解析MAC地址（0x2A23）
  - [ ] 解析硬件版本（0x2A27）
  - [ ] 构建 `DeviceInfo` 数据模型

**验证点**：
- 能够读取设备信息
- 数据解析正确

#### 3.1.2 工作模式与参数服务（1.5天）

- [ ] 实现 `WorkModeService`
  - [ ] 工作模式设置指令（0x02）
  - [ ] UTC时间同步
  - [ ] 心跳间隔设置
  - [ ] 工作模式设置应答解析

- [ ] 实现 `ParameterService`
  - [ ] 参数请求指令（0x04）
    - [ ] 请求测量间隔参数
    - [ ] 请求用户信息参数
    - [ ] 请求监测计划状态
    - [ ] 请求运动监测计划状态
  - [ ] 参数设置指令（0x05）
    - [ ] 设置测量间隔
    - [ ] 设置用户信息（性别、年龄、身高、体重、戒指尺寸）
    - [ ] 设置监测计划状态
    - [ ] 设置运动监测计划状态
  - [ ] 参数响应解析

**数据模型**：
- [ ] `WorkMode` 枚举（睡眠、正常、运动、充电）
- [ ] `DeviceParameters` - 设备参数模型
- [ ] `UserInfo` - 用户信息模型

**验证点**：
- 能够设置工作模式和参数
- 能够读取设备参数

#### 3.1.3 测量控制服务（1天）

- [ ] 实现 `MeasurementService`
  - [ ] 启动测量请求指令（0x06）
    - [ ] 停止测量
    - [ ] 启动实时心率测量
    - [ ] 启动实时血氧测量
    - [ ] 启动运动模式测量
  - [ ] 测量响应解析
  - [ ] 测量状态管理

- [ ] 实现 `MeasureType` 枚举
  - [ ] 心率测量
  - [ ] 血氧测量
  - [ ] 体温测量
  - [ ] 睡眠监测

**验证点**：
- 能够启动和停止各类测量
- 测量状态正确更新

#### 3.1.4 设备状态服务（0.5天）

- [ ] 实现 `DeviceStatusService`
  - [ ] 设备状态请求指令（0x07）
  - [ ] 设备状态同步指令（0x10）监听
  - [ ] 事件状态同步指令（0x11）监听
  - [ ] 构建 `DeviceStatus` 数据模型
  - [ ] 构建 `DeviceEvent` 数据模型

**验证点**：
- 能够主动请求设备状态
- 能够接收设备主动上报的状态

#### 3.1.5 实时数据服务（1.5天）

- [ ] 实现 `RealTimeDataService`
  - [ ] 实时PPG数据同步（0x12）
  - [ ] 实时加速度数据同步（0x13）
  - [ ] 实时测量结果同步（0x15）
  - [ ] 构建实时数据流
  - [ ] 数据解析

**数据模型**：
- [ ] `RealTimeData` 基类
- [ ] `RealTimePpgData` - PPG数据
- [ ] `RealTimeAccData` - 加速度数据
- [ ] `RealTimeMeasurements` - 测量结果（心率、血氧、体温等）

**验证点**：
- 能够接收实时PPG数据
- 能够接收实时加速度数据
- 能够接收实时测量结果

#### 3.1.6 分包处理器（1天）

- [ ] 实现 `PacketFragmentHandler`
  - [ ] 分包数据接收
  - [ ] 数据重组逻辑
  - [ ] 分包顺序验证
  - [ ] 丢包检测与处理
  - [ ] 超时处理

**验证点**：
- 能够正确处理分包数据
- 能够检测丢包并处理

#### 3.1.7 历史数据同步服务（2天）

- [ ] 实现 `HistoryDataSyncService`
  - [ ] 历史测量信息同步（0x40）
    - [ ] 发送同步请求
    - [ ] 接收总数响应
    - [ ] 监听分包数据
    - [ ] 进度回调
    - [ ] 数据解析
  - [ ] 历史运动记录同步（0x41）
  - [ ] 历史活动信息同步（0x43）
  - [ ] 检查历史数据标志（从授权响应获取）

**数据模型**：
- [ ] `HistoryType` 枚举（测量、活动、运动记录）
- [ ] `HistoryMeasurement` - 历史测量记录
- [ ] `HistoryActivity` - 历史活动数据
- [ ] `HistorySportsRecord` - 历史运动记录
- [ ] `HistoryDataFlags` - 历史数据标志位

**验证点**：
- 能够同步历史测量数据
- 能够同步历史活动数据
- 进度回调正常工作
- 数据解析正确

#### 3.1.8 OTA升级管理器（1.5天）

- [ ] 实现 `OTAManager`
  - [ ] OTA升级请求指令（0x09）
  - [ ] 切换到OTA服务（0xD6EE）
  - [ ] GBL文件读取和解析
  - [ ] 分包发送逻辑
  - [ ] 进度计算和回调
  - [ ] 状态管理（准备、传输中、校验、成功、失败）
  - [ ] 超时处理
  - [ ] 取消升级

**数据模型**：
- [ ] `OtaState` 枚举（准备、传输中、校验、成功、失败）

**验证点**：
- 能够读取GBL文件
- 能够分包发送固件
- 进度回调正常
- OTA状态正确转换

#### 3.1.9 系统控制服务（0.5天）

- [ ] 实现 `SystemControlService`
  - [ ] 系统控制指令（0x08）
    - [ ] 重启设备
    - [ ] 恢复出厂设置
    - [ ] 查找设备（振动/LED）
  - [ ] 构建 `SystemCommand` 枚举

**验证点**：
- 能够发送系统控制指令
- 设备响应正确

#### 3.1.10 外部API完善（1天）

- [ ] 完善 `AlloopDevice` API
  - [ ] `getDeviceInfo()` - 获取设备信息
  - [ ] `setWorkMode()` - 设置工作模式
  - [ ] `setParameters()` / `getParameters()` - 参数设置/获取
  - [ ] `startMeasure()` / `stopMeasure()` - 测量控制
  - [ ] `getDeviceStatus()` - 获取设备状态
  - [ ] `listenRealTimeData()` - 监听实时数据
  - [ ] `syncHistory()` - 同步历史数据
  - [ ] `startOta()` / `cancelOta()` - OTA升级
  - [ ] `systemControl()` - 系统控制

- [ ] 完善 `AlloopBlue` 便捷方法
  - [ ] 对应上述所有方法的便捷调用版本
  - [ ] 组合方法实现
    - [ ] `connectAndAuthorizeDevice()`
    - [ ] `quickStartDevice()`
    - [ ] `scanAndConnectFirst()`

**验证点**：
- API调用简洁
- 两种调用方式都能正常工作

### 3.2 阶段2验收标准

**功能验收**：
- [ ] 能够获取设备信息
- [ ] 能够设置设备参数
- [ ] 能够启动和停止测量
- [ ] 能够接收实时数据（PPG、ACC、测量结果）
- [ ] 能够同步历史数据（测量、活动、运动记录）
- [ ] 能够执行OTA升级
- [ ] 能够执行系统控制

**代码质量**：
- [ ] 所有核心服务模块化良好
- [ ] 错误处理完善
- [ ] 关键流程有日志输出

**验收示例代码**：
```dart
void main() async {
  // 初始化并连接
  await AlloopBlue.instance.initialize();
  final device = await AlloopBlue.instance.scanAndConnectFirst(
    'AA:BB:CC:DD:EE:FF',
    deviceFilter: (device) => device.name.startsWith('Alloop'),
  );

  // 获取设备信息
  final deviceInfo = await device.getDeviceInfo();
  print('设备信息: ${deviceInfo.manufacturer}, ${deviceInfo.firmwareVersion}');

  // 设置用户参数
  await device.setParameters(DeviceParameters(
    gender: Gender.male,
    age: 30,
    height: 175,
    weight: 70,
    ringSize: 10,
  ));

  // 启动心率测量
  await device.startMeasure(MeasureType.heartRate);

  // 监听实时数据
  device.listenRealTimeData().listen((data) {
    if (data is RealTimeMeasurements) {
      print('心率: ${data.heartRate} bpm');
    }
  });

  // 同步历史数据
  final measurements = await device.syncHistory(
    HistoryType.measurements,
    onProgress: (received, total) {
      print('同步进度: $received/$total');
    },
  );
  print('同步了 ${measurements.length} 条历史记录');

  // OTA升级
  await device.startOta(
    '/path/to/firmware.gbl',
    onProgress: (progress) {
      print('升级进度: ${(progress * 100).toStringAsFixed(1)}%');
    },
  );
}
```

### 3.3 阶段2风险点

| 风险 | 影响 | 应对措施 |
|------|------|----------|
| 分包数据处理复杂 | 高 | 详细设计分包协议，编写单元测试 |
| OTA升级流程复杂 | 高 | 参考现有实现，分步骤验证 |
| 实时数据解析错误 | 中 | 与硬件团队确认数据格式 |
| 历史数据同步丢包 | 中 | 增加重传机制 |

---

## 4. 阶段3：完善与测试

**目标**：完善SDK，开发 example 验证代码，确保生产就绪。

**预估工期**：4-5 工作日

**说明**：此阶段开发的是 SDK 项目中的 `example/` 验证代码，不是独立的 testApp。testApp 作为独立项目，将在 SDK 稳定后单独开发（预计 1-1.5 个月）。

### 4.1 任务清单

#### 4.1.1 日志系统完善（1天）

- [ ] 实现统一的日志系统
  - [ ] 日志级别（debug, info, warning, error）
  - [ ] 日志格式化
  - [ ] 日志输出控制
  - [ ] 可选的日志回调（供上层收集）

- [ ] 在关键位置添加日志
  - [ ] 连接/断开事件
  - [ ] 指令发送/接收
  - [ ] 协议解析过程
  - [ ] 异常捕获

**验证点**：
- 日志输出清晰
- 能够根据日志排查问题

#### 4.1.2 错误处理优化（1天）

- [ ] 完善异常处理
  - [ ] 所有可能出错的地方都有异常处理
  - [ ] 异常信息清晰明确
  - [ ] 异常传递链路正确

- [ ] 增加错误恢复机制
  - [ ] 连接失败自动重试
  - [ ] 指令超时重发
  - [ ] 分包数据丢失重传

- [ ] 边界条件处理
  - [ ] 设备突然断开
  - [ ] 蓝牙突然关闭
  - [ ] 低电量保护
  - [ ] 数据异常处理

**验证点**：
- 异常能够正确抛出和捕获
- 错误恢复机制生效

#### 4.1.3 单元测试（1.5天）

- [ ] 适配器层测试
  - [ ] Mock flutter_blue_plus
  - [ ] 测试连接/断开
  - [ ] 测试读写特征值
  - [ ] 测试异常转换

- [ ] 协议处理测试
  - [ ] 测试数据包编解码
  - [ ] 测试BCC校验
  - [ ] 测试授权算法
  - [ ] 测试分包处理

- [ ] 核心服务测试
  - [ ] 测试各服务的数据解析
  - [ ] 测试状态管理
  - [ ] 测试异常处理

**目标覆盖率**：
- 核心逻辑覆盖率 > 70%
- 协议处理覆盖率 > 80%

#### 4.1.4 example 验证代码开发（1天）

- [ ] 创建 example 应用（简单验证工具）
  - [ ] main.dart - 主程序入口
  - [ ] 扫描与连接示例
  - [ ] 授权示例
  - [ ] 数据交互示例
  - [ ] 历史数据同步示例
  - [ ] OTA升级示例

- [ ] 功能验证脚本
  - [ ] 基础流程验证（扫描、连接、授权）
  - [ ] 实时数据验证（PPG、ACC、测量结果）
  - [ ] 历史数据同步验证
  - [ ] 参数设置验证
  - [ ] OTA升级验证
  - [ ] 错误处理验证

**实现方式**：
- 采用命令行交互或简单的UI列表
- 重点是功能验证，不追求UI美观
- 每个功能独立的验证入口

**验证点**：
- 所有主要功能都能验证
- 提供清晰的日志输出
- 方便开发调试

**注意**：此 example 与独立的 testApp 不同，testApp 需要完整的UI和用户体验，将在 SDK 稳定后单独开发。

#### 4.1.5 文档完善（0.5天）

- [ ] SDK使用文档
  - [ ] 快速开始指南
  - [ ] API参考文档
  - [ ] 常见问题FAQ
  - [ ] 错误码说明

- [ ] 代码注释
  - [ ] 公开API添加文档注释
  - [ ] 复杂逻辑添加说明注释

- [ ] 示例代码
  - [ ] 基础使用示例
  - [ ] 高级功能示例
  - [ ] 错误处理示例

**验证点**：
- 新用户能够根据文档快速上手
- API注释完整

#### 4.1.6 性能优化（1天）

- [ ] 内存优化
  - [ ] 检查内存泄漏
  - [ ] 优化大数据处理
  - [ ] Stream订阅管理

- [ ] 连接优化
  - [ ] 优化MTU协商时机
  - [ ] 减少不必要的指令交互
  - [ ] 优化重连机制

- [ ] 数据传输优化
  - [ ] 优化分包大小
  - [ ] 优化历史数据同步速度
  - [ ] 优化OTA传输速度

**验证点**：
- 无明显内存泄漏
- 数据传输速度符合预期

#### 4.1.7 代码审查与重构（0.5天）

- [ ] 代码审查
  - [ ] 检查代码规范
  - [ ] 检查命名一致性
  - [ ] 检查职责划分

- [ ] 代码重构
  - [ ] 消除重复代码
  - [ ] 优化代码结构
  - [ ] 提高代码可读性

### 4.2 阶段3验收标准

**功能验收**：
- [ ] 所有主要功能在 example 中验证通过
- [ ] 长时间连接稳定
- [ ] 数据传输准确无误
- [ ] OTA升级成功率高

**质量验收**：
- [ ] 单元测试覆盖率达标
- [ ] 无严重Bug
- [ ] 性能指标达标
- [ ] 文档完整

**交付物**：
- [ ] SDK完整代码
- [ ] example 验证代码
- [ ] 使用文档
- [ ] API参考文档
- [ ] 单元测试代码

### 4.3 阶段3风险点

| 风险 | 影响 | 应对措施 |
|------|------|----------|
| 测试设备不足 | 中 | 提前准备测试设备 |
| 真机测试问题多 | 高 | 预留充足的测试时间 |
| 性能问题难定位 | 中 | 使用性能分析工具 |
| 文档编写耗时 | 低 | 边开发边补充文档 |

**注意**：独立的 testApp 不在此阶段开发范围内，将在 SDK 稳定后单独规划开发（预计 1-1.5 个月）。

---

## 5. 里程碑与交付物

### 5.1 里程碑

| 里程碑 | 日期 | 标志性成果 |
|--------|------|-----------|
| M1: 基础框架完成 | Day 7 | 能够扫描、连接、授权设备 |
| M2: 核心功能完成 | Day 17 | 能够完整操作设备，数据收发正常 |
| M3: SDK发布就绪 | Day 22 | example 验证通过，文档完整，SDK可发布 |

### 5.2 各阶段交付物

**阶段1交付物**：
- SDK源代码（基础框架）
- 简单的验证脚本
- 基础README

**阶段2交付物**：
- SDK源代码（功能完整）
- 核心功能验证代码
- API设计文档

**阶段3交付物**：
- SDK完整源代码
- example 验证代码
- 完整使用文档
- API参考文档
- 单元测试代码
- 发布包（pub.dev格式）

**后续计划**（不在本次排期范围内）：
- **testApp**：独立的调试应用，预计开发周期 1-1.5 个月，分阶段实现

---

## 6. 风险评估与应对

### 6.1 技术风险

| 风险项 | 概率 | 影响 | 应对措施 | 责任人 |
|--------|------|------|----------|--------|
| flutter_blue_plus API不稳定 | 中 | 高 | 适配器模式隔离，固定版本 | 开发者 |
| 协议理解偏差 | 高 | 高 | 与硬件团队密切沟通，编写协议测试 | 开发者 |
| 分包处理bug | 中 | 高 | 详细设计，充分测试 | 开发者 |
| OTA升级失败率高 | 中 | 中 | 增加重试机制，充分测试 | 开发者 |
| 真机兼容性问题 | 高 | 中 | 多机型测试，预留buffer时间 | 开发者 |

### 6.2 进度风险

| 风险项 | 概率 | 影响 | 应对措施 |
|--------|------|------|----------|
| 任务评估偏差 | 中 | 中 | 每日站会同步进度，及时调整 |
| 测试设备不足 | 低 | 中 | 提前采购测试设备 |
| 协议变更 | 低 | 高 | 与硬件团队确认协议版本 |
| 人力不足 | 低 | 高 | 合理分配任务，必要时加班 |

### 6.3 质量风险

| 风险项 | 概率 | 影响 | 应对措施 |
|--------|------|------|----------|
| Bug数量多 | 中 | 高 | 编写单元测试，代码审查 |
| 性能问题 | 中 | 中 | 性能测试，及时优化 |
| 文档不完整 | 中 | 低 | 边开发边补充文档 |

---

## 7. 开发建议

### 7.1 开发顺序建议

1. **先易后难**：先实现简单的功能（如设备信息读取），再实现复杂功能（如OTA升级）
2. **先核心后边缘**：先实现核心流程（扫描、连接、授权），再实现辅助功能
3. **边开发边测试**：每完成一个模块就进行单元测试和集成测试
4. **持续集成**：确保每次提交都能编译通过

### 7.2 质量保证建议

1. **代码审查**：关键模块代码提交前进行审查
2. **单元测试**：核心逻辑必须有单元测试覆盖
3. **集成测试**：定期进行完整流程的集成测试
4. **真机测试**：每个阶段结束都要在真机上验证

### 7.3 协作建议

1. **与硬件团队沟通**：协议问题及时确认，不要猜测
2. **文档先行**：重要接口设计先写文档，团队评审后再编码
3. **问题追踪**：使用Issue跟踪Bug和任务
4. **版本管理**：合理使用Git分支管理开发流程

---

## 8. 总结

本开发排期计划将 alloop_blue SDK 的开发分为三个阶段：

1. **阶段1（5-7天）**：搭建基础框架，验证技术路线
2. **阶段2（8-10天）**：完善核心服务，实现完整功能
3. **阶段3（4-5天）**：测试验证，确保生产就绪

**总工期**：17-22 工作日（约3.5-4.5周）

**关键成功因素**：
- 与硬件团队紧密协作，确保协议理解正确
- 充分的单元测试和集成测试
- 及时发现和解决问题
- 合理的任务分解和进度管理

**期望产出**：
- 功能完整、稳定可靠的 alloop_blue SDK
- 可用于验证的 example 代码
- 完善的使用文档和API参考

**后续规划**：
- SDK 稳定后，将单独规划开发独立的 **testApp** 调试应用
- testApp 预计开发周期：1-1.5 个月，分阶段实现
- testApp 将包含完整的UI和用户体验，用于深度测试和调试

---

> 备注：
> 1. 本排期为预估时间，实际开发中可能根据情况调整
> 2. 建议每个阶段结束后进行评审，及时调整后续计划
> 3. example 与 testApp 定位不同：example 是简单的功能验证工具，testApp 是完整的调试应用
