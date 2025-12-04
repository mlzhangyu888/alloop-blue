# Tasks: Implement DeviceConfigManager

## Overview
实现 DeviceConfigManager 的所有功能，包括数据模型、API 方法、AlloopDevice 集成、测试和文档。

## Task Breakdown

### 阶段1: 基础模型和日常参数（预计2-3天）

#### Task 1.1: 创建参数类型枚举
**文件**: `lib/src/models/config/parameter_type.dart`

**实施步骤**:
1. 创建 `ParameterType` 枚举，包含所有10种参数类型
2. 添加 `value` 属性关联协议值：
   - 硬件参数: `idac(0x02), ledIdac(0x03), ledCurrent(0x04), tia(0x05), accelerometer(0x0A), algorithm(0x10)`
   - 日常参数: `measurementInterval(0x20), userInfo(0x21), osaMonitoring(0x22), sportsMonitoring(0x23)`
3. 实现 `isUserParameter` 和 `isHardwareParameter` 辅助方法
4. 添加文档注释说明每种类型的用途和使用场景

**验证标准**:
- ✅ 枚举包含所有10种协议定义的参数类型
- ✅ 辅助方法正确分类参数
- ✅ 文档注释完整，区分用户级和生产线级

**依赖**: 无

---

#### Task 1.2: 创建测量间隔枚举
**文件**: `lib/src/models/config/measurement_interval.dart`

**实施步骤**:
1. 创建 `MeasurementInterval` 枚举（normal=0x00, eco=0x01）
2. 添加 `value` 属性关联协议值
3. 实现 `fromValue()` 工厂方法解析协议数据
4. 添加文档注释说明续航和测量间隔：
   - normal: 2.5min心率 + 5min血氧，续航 3-5 天
   - eco: 15min心率 + 30min血氧，续航 7-10 天

**验证标准**:
- ✅ `fromValue()` 正确解析合法值
- ✅ `fromValue()` 对非法值抛出 `AlloopProtocolException`
- ✅ 单元测试覆盖所有枚举值

**依赖**: 无

---

#### Task 1.3: 实现测量间隔查询方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `getMeasurementInterval(String deviceId)` 方法
2. 使用 `sendCommand()` 发送参数请求（0x04, type=0x20）
3. 验证响应类型（0x84）
4. 解析响应数据（content[2]）
5. 使用 `MeasurementInterval.fromValue()` 转换
6. 添加文档注释和使用示例

**协议细节**:
```
请求: [0x04, 0x20, BCC]
响应: [0x84, 0x20, Interval, BCC]
```

**验证标准**:
- ✅ 正确发送协议请求
- ✅ 正确解析响应数据
- ✅ 错误处理完善（连接断开、协议错误）
- ✅ 单元测试覆盖正常和异常情况

**依赖**: Task 1.2

---

#### Task 1.4: 实现测量间隔设置方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `setMeasurementInterval(String deviceId, MeasurementInterval interval)` 方法
2. 使用 `sendCommand()` 发送参数设置（0x05, type=0x20, Interval）
3. 验证响应状态码（Status=0x00 表示成功）
4. 添加文档注释和使用示例

**协议细节**:
```
请求: [0x05, 0x20, Interval, BCC]
响应: [0x85, 0x20, Status, BCC]
```

**验证标准**:
- ✅ 正确发送协议请求
- ✅ 正确验证响应状态
- ✅ 状态码非 0x00 时抛出异常
- ✅ 单元测试覆盖成功和失败情况

**依赖**: Task 1.2

---

### 阶段2: 用户信息参数（预计2-3天）

#### Task 2.1: 创建性别枚举
**文件**: `lib/src/models/config/gender.dart`

**实施步骤**:
1. 创建 `Gender` 枚举（male=0x01, female=0x02, other=0x03）
2. 添加 `value` 属性
3. 实现 `fromValue()` 工厂方法
4. 添加文档注释说明 `other` 的特殊处理（固件默认为 male）

**验证标准**:
- ✅ `fromValue()` 对非法值默认返回 `Gender.male`（容错）
- ✅ 文档明确说明 `other` 的行为
- ✅ 单元测试覆盖所有枚举值和非法值

**依赖**: 无

---

#### Task 2.2: 创建用户信息数据模型
**文件**: `lib/src/models/config/user_info.dart`

**实施步骤**:
1. 创建 `UserInfo` 类（gender, age, weight, height）
2. 实现 `fromBytes()` 工厂方法解析协议数据（0x84, type=0x21）
3. 正确处理体重字节序和精度（大端 2 字节，kg*10）
4. 添加边界检查（数组长度 >= 7）
5. 添加文档注释

**协议细节**:
```
响应: [0x84, 0x21, Gender, Age, Weight_H, Weight_L, Height, BCC]
```

**验证标准**:
- ✅ 正确解析所有字段
- ✅ 体重精度正确（65.5kg 解析为 65.5，不是 655）
- ✅ 边界检查防止数组越界
- ✅ 单元测试覆盖多种体重值（整数、小数、边界值）

**依赖**: Task 2.1

---

#### Task 2.3: 创建用户信息请求模型
**文件**: `lib/src/models/config/user_info.dart`

**实施步骤**:
1. 创建 `UserInfoRequest` 类（gender, age, weight, height）
2. 实现 `toBytes()` 方法转换为协议格式
3. 正确处理体重字节序和精度（kg → kg*10, 大端）
4. 添加文档注释和使用示例

**协议细节**:
```
请求: [0x05, 0x21, Gender, Age, Weight_H, Weight_L, Height, BCC]
```

**验证标准**:
- ✅ 体重转换正确（70.5kg → [0x02, 0xC1]）
- ✅ 字节序正确（大端）
- ✅ 单元测试覆盖多种体重值（整数、小数、边界值）

**依赖**: Task 2.1

---

#### Task 2.4: 实现用户信息查询方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `getUserInfo(String deviceId)` 方法
2. 使用 `sendCommand()` 发送参数请求（0x04, type=0x21）
3. 验证响应类型（0x84）
4. 使用 `UserInfo.fromBytes()` 解析响应
5. 添加文档注释

**验证标准**:
- ✅ 正确发送协议请求
- ✅ 正确解析响应数据
- ✅ 单元测试覆盖正常和异常情况

**依赖**: Task 2.2

---

#### Task 2.5: 实现用户信息设置方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `setUserInfo(String deviceId, {required UserInfoRequest request})` 方法
2. 使用 `request.toBytes()` 构建协议内容
3. 使用 `sendCommand()` 发送参数设置（0x05）
4. 验证响应状态码（Status=0x00）
5. 添加文档注释和使用示例

**验证标准**:
- ✅ 正确发送协议请求
- ✅ 正确验证响应状态
- ✅ 单元测试覆盖成功和失败情况

**依赖**: Task 2.3

---

### 阶段3: 监测计划参数（预计2-3天）

#### Task 3.1: 创建 OSA 监测状态枚举
**文件**: `lib/src/models/config/osa_status.dart`

**实施步骤**:
1. 创建 `OsaStatus` 枚举（closed=0x00, monitoring=0x01, pendingClose=0x02）
2. 添加 `value` 属性
3. 实现 `fromValue()` 工厂方法
4. 添加文档注释说明 `pendingClose` 的睡眠保护机制

**验证标准**:
- ✅ `fromValue()` 对非法值默认返回 `OsaStatus.closed`（安全）
- ✅ 文档明确说明 `pendingClose` 的含义
- ✅ 单元测试覆盖所有枚举值

**依赖**: 无

---

#### Task 3.2: 实现 OSA 监测状态查询方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `getOsaMonitoringStatus(String deviceId)` 方法
2. 使用 `sendCommand()` 发送参数请求（0x04, type=0x22）
3. 验证响应类型（0x84）
4. 使用 `OsaStatus.fromValue()` 解析状态
5. 添加文档注释

**协议细节**:
```
请求: [0x04, 0x22, BCC]
响应: [0x84, 0x22, status, BCC]
```

**验证标准**:
- ✅ 正确解析所有状态值
- ✅ 单元测试覆盖所有状态

**依赖**: Task 3.1

---

#### Task 3.3: 实现 OSA 监测设置方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `setOsaMonitoring(String deviceId, {required bool enable, bool forceClose = false})` 方法
2. 根据 `enable` 和 `forceClose` 确定状态值：
   - `enable=true` → `0x01` (启动)
   - `enable=false, forceClose=false` → `0x00` (正常关闭)
   - `enable=false, forceClose=true` → `0x02` (立即关闭)
3. 使用 `sendCommand()` 发送参数设置（0x05, type=0x22）
4. 验证响应状态码
5. 添加文档注释和使用示例

**协议细节**:
```
请求: [0x05, 0x22, status, BCC]
响应: [0x85, 0x22, Status, BCC]
```

**验证标准**:
- ✅ 正确映射 API 参数到协议值
- ✅ 文档明确说明 `forceClose` 的影响
- ✅ 单元测试覆盖所有组合（启动、正常关闭、强制关闭）

**依赖**: Task 3.1

---

#### Task 3.4: 实现自适应运动监测查询方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `getSportsMonitoringStatus(String deviceId)` 方法
2. 使用 `sendCommand()` 发送参数请求（0x04, type=0x23）
3. 验证响应类型（0x84）
4. 解析状态值（0x00=false, 0x01=true）
5. 添加文档注释

**协议细节**:
```
请求: [0x04, 0x23, BCC]
响应: [0x84, 0x23, status, BCC]
```

**验证标准**:
- ✅ 正确解析布尔值
- ✅ 单元测试覆盖两种状态

**依赖**: 无

---

#### Task 3.5: 实现自适应运动监测设置方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 `setSportsMonitoring(String deviceId, {required bool enable})` 方法
2. 将 `enable` 转换为协议值（true → 0x01, false → 0x00）
3. 使用 `sendCommand()` 发送参数设置（0x05, type=0x23）
4. 验证响应状态码
5. 添加文档注释和使用示例

**协议细节**:
```
请求: [0x05, 0x23, status, BCC]
响应: [0x85, 0x23, Status, BCC]
```

**验证标准**:
- ✅ 正确映射布尔值到协议值
- ✅ 单元测试覆盖启用和关闭

**依赖**: 无

---

### 阶段4: AlloopDevice 集成和文档（预计1-2天）

#### Task 4.1: 在 AlloopDevice 中添加参数配置方法
**文件**: `lib/src/api/alloop_device.dart`

**实施步骤**:
1. 添加私有 `DeviceConfigManager _deviceConfigManager` 字段
2. 在构造函数中初始化管理器
3. 添加以下语义化方法（不暴露 manager）：
   - `Future<MeasurementInterval> getMeasurementInterval()`
   - `Future<void> setMeasurementInterval(MeasurementInterval interval)`
   - `Future<UserInfo> getUserInfo()`
   - `Future<void> setUserInfo({required UserInfoRequest request})`
   - `Future<OsaStatus> getOsaMonitoringStatus()`
   - `Future<void> setOsaMonitoring({required bool enable, bool forceClose = false})`
   - `Future<bool> getSportsMonitoringStatus()`
   - `Future<void> setSportsMonitoring({required bool enable})`
4. 方法内部调用 `_deviceConfigManager` 对应方法，传入 `_device.id`
5. 添加完整的文档注释和使用示例

**参考模式** (AlloopDevice 现有实现):
```dart
// ❌ 错误：直接暴露 manager
DeviceConfigManager get deviceConfigManager => _deviceConfigManager;

// ✅ 正确：语义化方法，内部调用 manager
Future<MeasurementInterval> getMeasurementInterval() async {
  _ensureConnectedAndAuthorized();
  return await _deviceConfigManager.getMeasurementInterval(_device.id);
}
```

**验证标准**:
- ✅ 不暴露 `_deviceConfigManager`（遵循 SDK 设计模式）
- ✅ 所有方法内部调用 `_deviceConfigManager` 并传入 `_device.id`
- ✅ 所有方法调用 `_ensureConnectedAndAuthorized()` 检查状态
- ✅ 文档注释完整，包含使用示例

**依赖**: 所有前置任务

---

#### Task 4.2: 在 AlloopBlue 中添加全局便捷方法
**文件**: `lib/src/api/alloop_blue.dart`

**实施步骤**:
1. 添加全局便捷方法（可选，方便临时查询）：
   - `Future<MeasurementInterval> getMeasurementInterval(String deviceId)`
   - `Future<void> setMeasurementInterval(String deviceId, MeasurementInterval interval)`
   - 其他参数配置方法
2. 方法内部通过 `getDevice(deviceId)` 获取设备实例并调用
3. 添加文档注释说明使用场景（临时查询 vs 频繁操作）

**验证标准**:
- ✅ 全局方法正确委托给 AlloopDevice
- ✅ 文档说明何时使用全局方法 vs AlloopDevice 方法

**依赖**: Task 4.1

---

#### Task 4.3: 导出数据模型
**文件**: `lib/alloop_blue.dart`

**实施步骤**:
1. 导出所有配置相关模型：
   - `MeasurementInterval`
   - `Gender`
   - `UserInfo`
   - `UserInfoRequest`
   - `OsaStatus`
   - `ParameterType`
2. 导出 `DeviceConfigManager`（虽然不直接使用，但便于类型引用）
3. 按类别组织导出

**验证标准**:
- ✅ 所有模型可从 `package:alloop_blue/alloop_blue.dart` 导入
- ✅ 导出顺序清晰

**依赖**: 所有前置任务

---

#### Task 4.4: 更新 README 使用示例
**文件**: `README.md`

**实施步骤**:
1. 在 README 添加 "设备参数配置" 章节
2. 添加以下使用示例：
   - 查询和设置测量间隔
   - 查询和设置用户信息
   - 管理 OSA 监测计划
   - 管理自适应运动监测
3. 添加完整流程示例（首次绑定设置）
4. 说明两种API使用方式：
   - 方式1: 保存设备实例（推荐，频繁操作）
   - 方式2: 全局便捷方法（临时查询）

**示例代码结构**:
```dart
// 方式1: 保存设备实例（推荐）
final device = AlloopBlue.instance.getDevice(deviceId);
final interval = await device.getMeasurementInterval();

// 方式2: 全局便捷方法（临时查询）
final interval = await AlloopBlue.instance.getMeasurementInterval(deviceId);
```

**验证标准**:
- ✅ 示例代码可直接运行
- ✅ 覆盖所有主要功能
- ✅ 说明两种 API 使用方式的适用场景

**依赖**: Task 4.1

---

#### Task 4.5: 编写单元测试
**文件**: `test/unit/managers/device_config_manager_test.dart`

**测试覆盖**:
1. **数据模型测试**:
   - `MeasurementInterval.fromValue()`
   - `Gender.fromValue()`
   - `UserInfo.fromBytes()`
   - `UserInfoRequest.toBytes()`
   - `OsaStatus.fromValue()`

2. **API 方法测试**:
   - `getMeasurementInterval()` - 正常和异常
   - `setMeasurementInterval()` - 成功和失败
   - `getUserInfo()` - 正常和异常
   - `setUserInfo()` - 成功和失败
   - `getOsaMonitoringStatus()` - 所有状态
   - `setOsaMonitoring()` - 所有组合
   - `getSportsMonitoringStatus()` - 启用和关闭
   - `setSportsMonitoring()` - 启用和关闭

3. **边界情况测试**:
   - 非法枚举值
   - 数组越界
   - 字节序错误
   - 精度转换错误

**验证标准**:
- ✅ 测试覆盖率 > 90%
- ✅ 所有边界情况有测试
- ✅ Mock 协议处理器行为

**依赖**: 所有前置任务

---

#### Task 4.6: 集成测试
**文件**: `test/integration/device_config_integration_test.dart`

**测试场景**:
1. **端到端参数配置流程**:
   - 连接设备 → 查询参数 → 设置参数 → 验证设置

2. **错误恢复**:
   - 设置失败后重试
   - 连接断开后重连

**验证标准**:
- ✅ 端到端流程通过
- ✅ 错误恢复正常

**依赖**: Task 4.5

---

#### Task 4.7: 代码审查
**负责人**: code-reviewer agent

**审查要点**:
- ✅ 代码符合项目规范
- ✅ 协议实现正确
- ✅ 错误处理完善
- ✅ 文档注释完整
- ✅ 测试覆盖充分
- ✅ **API 设计符合 AlloopDevice 模式**（不暴露 manager）

**验证标准**:
- ✅ 所有审查意见已修复
- ✅ 代码质量达标

**依赖**: 所有前置任务

---

### 阶段5: 硬件参数实现（预计3-4天）

#### Task 5.1: 创建 IDAC 配置模型
**文件**: `lib/src/models/config/idac_config.dart`

**实施步骤**:
1. 创建 `IdacPolarity` 枚举（positive=0, negative=1）
2. 创建 `IdacRange` 枚举（range1=0, range2=1, range3=2, range4=3）
3. 创建 `IdacConfig` 类（polarity, range, switchEnable）
4. 实现 `fromBytes()` 和 `toBytes()` 方法
5. 添加文档注释说明生产线使用场景

**协议细节**:
```
查询请求: [0x04, 0x02, BCC]
查询响应: [0x84, 0x02, Pol, IDAC_Range, SW, BCC]
设置请求: [0x05, 0x02, Pol, IDAC_Range, SW, BCC]
设置响应: [0x85, 0x02, Status, BCC]
```

**验证标准**:
- ✅ 枚举值正确映射到协议值
- ✅ 字节解析和构建正确
- ✅ 单元测试覆盖所有枚举组合

**依赖**: Task 1.1（ParameterType 枚举）

---

#### Task 5.2: 创建 LED IDAC 偏置模型
**文件**: `lib/src/models/config/led_idac.dart`

**实施步骤**:
1. 创建 `LedIdac` 类（idacLed1, idacLed2, idacLed3, idacLed4）
2. 实现 `fromBytes()` 和 `toBytes()` 方法
3. 添加范围验证（0-127）
4. 添加文档注释说明 IDAC 单位和范围

**协议细节**:
```
查询请求: [0x04, 0x03, BCC]
查询响应: [0x84, 0x03, IDAC_Led1, IDAC_Led2, IDAC_Led3, IDAC_Led4, BCC]
设置请求: [0x05, 0x03, IDAC_Led1, IDAC_Led2, IDAC_Led3, IDAC_Led4, BCC]
设置响应: [0x85, 0x03, Status, BCC]
```

**验证标准**:
- ✅ 范围验证正确（0-127）
- ✅ 边界检查防止数组越界
- ✅ 单元测试覆盖边界值

**依赖**: Task 1.1

---

#### Task 5.3: 创建 LED 电流模型
**文件**: `lib/src/models/config/led_current.dart`

**实施步骤**:
1. 创建 `LedCurrent` 类（curLed1, curLed2, curLed3, curLed4）
2. 实现 `fromBytes()` 和 `toBytes()` 方法
3. 添加范围验证（0-250, 单位 0.2mA）
4. 添加文档注释

**协议细节**:
```
查询请求: [0x04, 0x04, BCC]
查询响应: [0x84, 0x04, Cur_Led1, Cur_Led2, Cur_Led3, Cur_Led4, BCC]
设置请求: [0x05, 0x04, Cur_Led1, Cur_Led2, Cur_Led3, Cur_Led4, BCC]
设置响应: [0x85, 0x04, Status, BCC]
```

**验证标准**:
- ✅ 范围验证正确（0-250）
- ✅ 单元测试覆盖边界值

**依赖**: Task 1.1

---

#### Task 5.4: 创建 TIA 参数模型
**文件**: `lib/src/models/config/tia_config.dart`

**实施步骤**:
1. 创建 `TiaChannel` 枚举（channel0=0, channel1=1）
2. 创建 `TiaRf` 枚举（rf500K=0, rf250K=1, ...）
3. 创建 `TiaCf` 枚举（cf5p=0, cf2p5=1, ...）
4. 创建 `TiaConfig` 类（channel, rf, cf）
5. 实现 `fromBytes()` 和 `toBytes()` 方法
6. 添加文档注释

**协议细节**:
```
查询请求: [0x04, 0x05, BCC]
查询响应: [0x84, 0x05, Channel, RF, Cf, BCC]
设置请求: [0x05, 0x05, Channel, RF, Cf, BCC]
设置响应: [0x85, 0x05, Status, BCC]
```

**验证标准**:
- ✅ 枚举值正确映射到协议值
- ✅ 单元测试覆盖所有枚举组合

**依赖**: Task 1.1

---

#### Task 5.5: 实现硬件参数 API 方法
**文件**: `lib/src/core/managers/business/device_config_manager.dart`

**实施步骤**:
1. 实现 IDAC 参数方法：
   - `getIdacConfig(String deviceId)`
   - `setIdacConfig(String deviceId, IdacConfig config)`
2. 实现 LED IDAC 偏置方法：
   - `getLedIdac(String deviceId)`
   - `setLedIdac(String deviceId, LedIdac ledIdac)`
3. 实现 LED 电流方法：
   - `getLedCurrent(String deviceId)`
   - `setLedCurrent(String deviceId, LedCurrent current)`
4. 实现 TIA 参数方法：
   - `getTiaConfig(String deviceId)`
   - `setTiaConfig(String deviceId, TiaConfig config)`
5. 使用 `sendCommand()` 发送请求
6. 添加文档注释，标注为"生产线/工程师级功能"

**验证标准**:
- ✅ 所有方法正确发送协议请求
- ✅ 所有方法正确解析响应数据
- ✅ 单元测试覆盖正常和异常情况
- ✅ 文档说明使用场景（生产线校准）

**依赖**: Task 5.1, 5.2, 5.3, 5.4

---

#### Task 5.6: 在 AlloopDevice 中添加硬件参数方法
**文件**: `lib/src/api/alloop_device.dart`

**实施步骤**:
1. 添加硬件参数的语义化方法（遵循相同模式）：
   - `Future<IdacConfig> getIdacConfig()`
   - `Future<void> setIdacConfig(IdacConfig config)`
   - `Future<LedIdac> getLedIdac()`
   - `Future<void> setLedIdac(LedIdac ledIdac)`
   - `Future<LedCurrent> getLedCurrent()`
   - `Future<void> setLedCurrent(LedCurrent current)`
   - `Future<TiaConfig> getTiaConfig()`
   - `Future<void> setTiaConfig(TiaConfig config)`
2. 添加文档注释，标注为"生产线/工程师级功能"
3. 添加警告说明：仅供生产线使用，普通用户无需调用

**验证标准**:
- ✅ 遵循 AlloopDevice API 设计模式
- ✅ 文档明确说明使用场景和限制

**依赖**: Task 5.5

---

#### Task 5.7: 导出硬件参数模型
**文件**: `lib/alloop_blue.dart`

**实施步骤**:
1. 导出所有硬件参数模型：
   - `IdacConfig`, `IdacPolarity`, `IdacRange`
   - `LedIdac`
   - `LedCurrent`
   - `TiaConfig`, `TiaChannel`, `TiaRf`, `TiaCf`
2. 按类别组织导出

**验证标准**:
- ✅ 所有模型可从主包导入

**依赖**: Task 5.1, 5.2, 5.3, 5.4

---

#### Task 5.8: 更新 README 添加硬件参数示例
**文件**: `README.md`

**实施步骤**:
1. 在"设备参数配置"章节添加"硬件参数（生产线/工程师级）"小节
2. 添加使用示例和警告说明
3. 说明硬件参数的使用场景（生产线校准）

**验证标准**:
- ✅ 文档明确标注硬件参数的特殊用途
- ✅ 示例代码正确

**依赖**: Task 5.6

---

## Parallel Tasks

以下任务可以并行执行：

**并行组1（阶段1）**:
- Task 1.1（ParameterType 枚举）
- Task 1.2（MeasurementInterval 枚举）

**并行组2（阶段2）**:
- Task 2.1（Gender 枚举）
- Task 2.2（UserInfo 模型）
- Task 2.3（UserInfoRequest 模型）

**并行组3（阶段3）**:
- Task 3.1（OsaStatus 枚举）
- Task 3.4（自适应运动监测查询）
- Task 3.5（自适应运动监测设置）

**并行组4（阶段5）**:
- Task 5.1（IdacConfig 模型）
- Task 5.2（LedIdac 模型）
- Task 5.3（LedCurrent 模型）
- Task 5.4（TiaConfig 模型）

---

## Dependencies Graph

```
Task 1.1 (ParameterType) ──┐
Task 1.2 (MeasurementInterval) ──┤
                                 ├─→ Task 1.3 (查询间隔) ──┐
                                 └─→ Task 1.4 (设置间隔) ──┤
                                                           │
Task 2.1 (Gender) ──┐                                     │
                    ├─→ Task 2.2 (UserInfo) ──┐           │
                    └─→ Task 2.3 (UserInfoRequest) ──┤    │
                                                      ├─→ Task 2.4 (查询用户) ──┐
                                                      └─→ Task 2.5 (设置用户) ──┤
                                                                                │
Task 3.1 (OsaStatus) ──┐                                                       │
                       ├─→ Task 3.2 (查询OSA) ──┐                              │
                       └─→ Task 3.3 (设置OSA) ──┤                              │
                                                 ├─→ Task 3.4 (查询运动监测) ──┤
                                                 └─→ Task 3.5 (设置运动监测) ──┘
                                                                                │
                                                                                ├─→ Task 4.1 (AlloopDevice 集成)
                                                                                │         ↓
                                                                                │    Task 4.2 (AlloopBlue 集成)
                                                                                │         ↓
                                                                                │    Task 4.3 (导出模型)
                                                                                │         ↓
                                                                                │    Task 4.4 (更新README)
                                                                                │         ↓
                                                                                │    Task 4.5 (单元测试)
                                                                                │         ↓
                                                                                │    Task 4.6 (集成测试)
                                                                                │         ↓
                                                                                │    Task 4.7 (代码审查)
                                                                                │
Task 5.1 (IdacConfig) ──┐                                                      │
Task 5.2 (LedIdac) ──┤                                                         │
Task 5.3 (LedCurrent) ──┤─→ Task 5.5 (硬件参数 API) ──┐                        │
Task 5.4 (TiaConfig) ──┘                               ├─→ Task 5.6 (AlloopDevice 集成)
                                                        │         ↓
                                                        │    Task 5.7 (导出模型)
                                                        │         ↓
                                                        └─→ Task 5.8 (更新README)
```

---

## Estimated Timeline

| 阶段 | 任务 | 预计时间 | 可并行 |
|-----|------|---------|-------|
| 阶段1 | Task 1.1-1.4 | 2-3天 | Task 1.1, 1.2 可并行 |
| 阶段2 | Task 2.1-2.5 | 2-3天 | Task 2.1, 2.2, 2.3 可并行 |
| 阶段3 | Task 3.1-3.5 | 2-3天 | Task 3.1, 3.4, 3.5 可并行 |
| 阶段4 | Task 4.1-4.7 | 1-2天 | Task 4.1, 4.2 可并行 |
| 阶段5 | Task 5.1-5.8 | 3-4天 | Task 5.1-5.4 可并行 |

**总计**: 10-15天（不考虑并行），实际可能 6-9天（考虑并行）

---

## Validation Checklist

在完成所有任务后，验证以下清单：

### 功能验证（阶段1-4：日常参数）
- [x] 测量间隔查询和设置正常工作
- [x] 用户信息查询和设置正常工作
- [x] OSA 监测计划查询和设置正常工作
- [x] 自适应运动监测查询和设置正常工作
- [x] 所有数据模型解析正确
- [x] 所有错误情况有适当异常

### 功能验证（阶段5：硬件参数）
- [x] IDAC 参数查询和设置正常工作
- [x] LED IDAC 偏置查询和设置正常工作
- [x] LED 电流查询和设置正常工作
- [x] TIA 参数查询和设置正常工作

### 代码质量
- [x] 所有代码通过 `flutter analyze`
- [x] 所有代码符合项目规范
- [x] 所有方法有文档注释
- [x] 所有边界情况有检查
- [x] **API 设计符合 AlloopDevice 模式**（不暴露 manager）

### 测试覆盖
- [x] 单元测试覆盖率 > 90%
- [x] 集成测试通过
- [x] 所有边界情况有测试

### 文档完善
- [x] README 包含所有参数的使用示例
- [x] API 文档完整
- [x] 代码注释清晰
- [x] 区分用户级和生产线级功能

### 集成验证
- [x] AlloopDevice 暴露语义化方法（不暴露 manager）
- [x] AlloopBlue 提供全局便捷方法
- [x] 所有模型可从主包导入
- [x] 不破坏现有功能
