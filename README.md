# Alloop Blue SDK

基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK，专门针对 Alloop 蓝牙协议优化。

## 版本

v1.0.0 - 阶段1（基础框架 + 最小可验证流程）

## 功能特性

### 阶段1 已完成功能

- ✅ 蓝牙适配器状态管理
- ✅ 设备扫描与过滤
- ✅ 设备连接与断开
- ✅ 设备授权（两步授权流程）
- ✅ Alloop 协议编解码
- ✅ 命令发送与响应处理
- ✅ 完善的异常处理体系

### 阶段2 计划功能

- ⏳ 设备信息读取
- ⏳ 工作模式与参数配置
- ⏳ 测量控制
- ⏳ 实时数据监听（PPG、ACC、测量结果）
- ⏳ 历史数据同步
- ⏳ OTA 固件升级

## 快速开始

### 1. 初始化 SDK

```dart
import 'package:alloop_blue/alloop_blue.dart';

// 初始化 SDK
await AlloopBlue.instance.initialize(AlloopBlueConfig.debug());
```

### 2. 扫描设备

```dart
// 开始扫描
await AlloopBlue.instance.startScan();

// 监听发现的设备
AlloopBlue.instance.deviceDiscoveredStream.listen((device) {
  print('发现设备: ${device.name}');
});
```

### 3. 连接并授权设备

```dart
// 方式1：分步操作
final device = AlloopBlue.instance.getDevice(deviceId);
await device.connect();
final authResponse = await device.authorize(macAddress);

// 方式2：组合方法（推荐）
final authResponse = await device.connectAndAuthorize(macAddress);
print('电量: ${authResponse.batteryLevel}%');
```

## 开发计划

- [x] 阶段1：基础框架 + 最小可验证流程（已完成）
- [ ] 阶段2：核心服务完善（8-10 工作日）
- [ ] 阶段3：完善与测试（4-5 工作日）

详细文档请参考 `docs/` 目录。

## 许可证

MIT License
