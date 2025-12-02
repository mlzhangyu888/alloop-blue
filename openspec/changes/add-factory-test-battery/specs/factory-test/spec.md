# Specification: 工厂测试能力

## ADDED Requirements

### Requirement: 电量测试查询功能

系统 SHALL 提供电量测试查询接口，允许工厂测试应用获取设备电池状态（ADC 值、电压、电量等级）。

**协议支持**: Alloop 蓝牙协议 03 § 7.35（指令 0x26/0xA6）

**API 定义**:
```dart
Future<BatteryTestResponse> testBattery(
  String deviceId, {
  int testCommand = 0x00,  // 默认安全查询
});
```

#### Scenario: 成功查询电量信息

- **GIVEN** 设备已连接且处于工厂模式
- **WHEN** 调用 `factoryTestManager.testBattery(deviceId)`（使用默认参数 0x00）
- **THEN** 系统 SHALL：
  1. 发送协议指令 0x26，Content=[0x00]
  2. 等待设备响应 0xA6
  3. 解析响应数据（6 字节）：
     - Byte 0: status（0x00 表示成功）
     - Bytes 1-2: AD Data（Big-Endian）
     - Bytes 3-4: Voltage（Big-Endian，单位 mV）
     - Byte 5: Battery Level（0-100%）
  4. 返回 `BatteryTestResponse` 对象
  5. 日志记录查询操作

#### Scenario: 查询失败 - 设备未处于工厂模式

- **GIVEN** 设备已连接但处于正常工作模式
- **WHEN** 调用 `factoryTestManager.testBattery(deviceId)`
- **THEN** 系统 SHALL：
  1. 发送协议指令 0x26
  2. 接收到设备错误响应（status != 0x00）
  3. 解析响应，`isSuccess` 返回 false
  4. 用户检查 `isSuccess` 并处理错误

#### Scenario: 查询失败 - 设备未连接

- **GIVEN** 设备未连接
- **WHEN** 调用 `factoryTestManager.testBattery(deviceId)`
- **THEN** 系统 SHALL：
  1. 抛出 `BleConnectionException`（由 BaseBusinessManager 自动处理）
  2. 异常消息说明"设备未连接"

#### Scenario: 响应数据不足

- **GIVEN** 设备返回不完整的响应数据（< 6 字节）
- **WHEN** 系统尝试解析响应数据
- **THEN** 系统 SHALL：
  1. 在 `BatteryTestResponse.fromBytes()` 中检测到字节不足
  2. 抛出 `AlloopProtocolException`，消息为"Battery test response too short: X bytes"
  3. 用户可通过 try-catch 捕获异常

---

### Requirement: 电量测试危险指令支持（ADC 校准、充电电流设置）

系统 SHALL 支持 ADC 校准和充电电流设置功能，但必须：
1. 默认禁用（不作为默认参数）
2. 需要显式传参启用
3. 记录警告日志
4. 文档明确标注危险性

**协议支持**: Alloop 蓝牙协议 03 § 7.35

**危险指令**:
- `0x01`: 启动 ADC 电压校准
- `0x02`: 设置充电电流（需额外参数 CC Level）

#### Scenario: 执行 ADC 校准

- **GIVEN** 设备已连接且处于工厂模式
- **WHEN** 调用 `factoryTestManager.testBattery(deviceId, testCommand: 0x01)`
- **THEN** 系统 SHALL：
  1. 记录警告日志："WARNING: Dangerous command 0x01"
  2. 发送协议指令 0x26，Content=[0x01]
  3. 等待设备响应 0xA6
  4. 解析响应数据
  5. 返回 `BatteryTestResponse` 对象

#### Scenario: 设置充电电流（当前不支持 CC Level 参数）

- **GIVEN** 设备已连接且处于工厂模式
- **WHEN** 调用 `factoryTestManager.testBattery(deviceId, testCommand: 0x02)`
- **THEN** 系统 SHALL：
  1. 记录警告日志："WARNING: Dangerous command 0x02"
  2. 发送协议指令 0x26，Content=[0x02]
  3. 等待设备响应
  4. 解析响应数据
  5. **注意**: CC Level 参数暂不支持（协议需要 3 字节：[0x26, 0x02, CC_Level]），留待未来扩展

#### Scenario: 文档警告 - 危险指令说明

- **GIVEN** 开发者阅读 API 文档
- **WHEN** 查看 `testBattery()` 方法文档
- **THEN** 文档 SHALL：
  1. 明确标注 ⚠️ 危险指令警告
  2. 说明默认参数为安全查询（0x00）
  3. 说明危险指令可能导致设备损坏
  4. 提供安全使用示例

---

### Requirement: BatteryTestResponse 数据模型

系统 SHALL 提供 `BatteryTestResponse` 类，用于封装电量测试响应数据。

**字段定义**:
- `status` (int): 响应状态码（0x00 表示成功）
- `isSuccess` (bool, getter): 是否成功（status == 0x00）
- `adData` (int): ADC 检测值（2 字节，Big-Endian）
- `voltage` (int): 电池电压（2 字节，Big-Endian，单位 mV）
- `batteryLevel` (int): 电量等级（0-100%）
- `rawData` (List\<int\>): 原始响应字节（用于调试）

#### Scenario: 成功解析响应数据

- **GIVEN** 设备返回完整响应数据（6 字节）
  ```
  [0x00, 0x01, 0x2C, 0x0F, 0xA0, 0x64]
  ```
- **WHEN** 调用 `BatteryTestResponse.fromBytes(bytes)`
- **THEN** 系统 SHALL 解析为：
  - status: 0x00
  - isSuccess: true
  - adData: 0x012C (300)
  - voltage: 0x0FA0 (4000 mV)
  - batteryLevel: 0x64 (100%)
  - rawData: [0x00, 0x01, 0x2C, 0x0F, 0xA0, 0x64]

#### Scenario: 解析 Big-Endian 多字节数据

- **GIVEN** 响应数据包含 Big-Endian 多字节值
  ```
  AD Data: [0x01, 0x2C] → 0x012C = 300
  Voltage: [0x0F, 0xA0] → 0x0FA0 = 4000 mV
  ```
- **WHEN** 调用 `BatteryTestResponse.fromBytes(bytes)`
- **THEN** 系统 SHALL：
  1. 使用 `ByteUtils.bytesToInt16(bytes, offset, Endian.big)` 解析
  2. 高位字节在前，低位字节在后
  3. adData = 300（正确），而非 11265（错误的 Little-Endian）

#### Scenario: toString() 方法输出

- **GIVEN** BatteryTestResponse 对象已创建
- **WHEN** 调用 `response.toString()`
- **THEN** 系统 SHALL 返回格式化字符串，包含：
  - status
  - isSuccess
  - adData
  - voltage
  - batteryLevel
  - 示例："BatteryTestResponse(status=0, isSuccess=true, adData=300, voltage=4000mV, level=100%)"

---

### Requirement: FactoryTestManager 业务管理器

系统 SHALL 提供 `FactoryTestManager` 业务管理器，负责管理所有工厂测试相关功能。

**架构要求**:
- 继承 `BaseBusinessManager` 基类
- 使用 `sendCommand()` 方法发送协议指令
- 自动验证响应类型（0x26 → 0xA6）
- 记录日志（使用 `log()` 方法）

**职责**:
- Phase 1: 电量测试（当前）
- 未来扩展: PPG、加速度、陀螺仪、四元数、温度、LED 等 15 个工厂测试指令

#### Scenario: 管理器初始化

- **GIVEN** AlloopDevice 实例正在初始化
- **WHEN** AlloopDevice 构造函数执行
- **THEN** 系统 SHALL：
  1. 创建 `FactoryTestManager` 实例
  2. 传递 `AlloopProtocolHandler` 依赖
  3. 调用 `super(protocolHandler, 'FactoryTestManager')`
  4. 存储到 `_factoryTestManager` 私有字段
  5. 通过 `factoryTestManager` getter 暴露给外部

#### Scenario: 使用 BaseBusinessManager 发送命令

- **GIVEN** FactoryTestManager 实例已创建
- **WHEN** 调用 `testBattery(deviceId)` 方法
- **THEN** 系统 SHALL：
  1. 调用 `sendCommand(deviceId, AlloopCommand.batteryTest, content: [0x00], expectedResponseType: AlloopCommand.batteryTestResponse)`
  2. BaseBusinessManager 自动：
     - 编码协议帧（Type=0x26, Content=[0x00], BCC）
     - 通过命令队列发送
     - 等待响应（超时 5 秒）
     - 验证响应类型为 0xA6
     - 返回 RawResponse
  3. FactoryTestManager 解析响应为 `BatteryTestResponse`

#### Scenario: 日志记录 - 安全查询

- **GIVEN** 用户调用安全查询（testCommand=0x00）
- **WHEN** `testBattery()` 方法执行
- **THEN** 系统 SHALL 记录日志（通过 BaseBusinessManager）：
  ```
  [FactoryTestManager] Sending command: batteryTest (0x26)
  [FactoryTestManager] Received response: batteryTestResponse (0xA6)
  ```

#### Scenario: 日志记录 - 危险指令警告

- **GIVEN** 用户调用危险指令（testCommand=0x01 或 0x02）
- **WHEN** `testBattery()` 方法检测到危险指令
- **THEN** 系统 SHALL 额外记录警告日志：
  ```
  [FactoryTestManager] WARNING: Dangerous command 0x01
  ```

---

### Requirement: API 暴露 - AlloopDevice 集成

系统 SHALL 在 `AlloopDevice` 类中暴露 `factoryTestManager` getter，允许外部访问工厂测试功能。

#### Scenario: 外部调用工厂测试

- **GIVEN** 用户持有 AlloopDevice 实例
  ```dart
  final device = AlloopBlue.instance.getDevice(deviceId);
  ```
- **WHEN** 用户访问工厂测试管理器
  ```dart
  final manager = device.factoryTestManager;
  ```
- **THEN** 系统 SHALL：
  1. 返回 `FactoryTestManager` 实例
  2. 用户可调用 `manager.testBattery(deviceId)`

#### Scenario: 完整调用流程示例

- **GIVEN** 用户需要查询电量
- **WHEN** 执行以下代码：
  ```dart
  final device = AlloopBlue.instance.getDevice(deviceId);
  final batteryTest = await device.factoryTestManager.testBattery(deviceId);

  if (batteryTest.isSuccess) {
    print('电池电压: ${batteryTest.voltage} mV');
    print('电量等级: ${batteryTest.batteryLevel}%');
  } else {
    print('测试失败: status=${batteryTest.status}');
  }
  ```
- **THEN** 系统 SHALL：
  1. 通过 AlloopDevice 获取设备实例
  2. 访问 factoryTestManager
  3. 调用 testBattery() 方法
  4. 发送协议指令 0x26
  5. 解析响应 0xA6
  6. 返回 BatteryTestResponse 对象
  7. 用户根据 isSuccess 处理结果

---

### Requirement: 协议常量定义

系统 SHALL 在 `AlloopCommand` 类中定义电量测试相关的协议常量。

#### Scenario: 常量定义

- **GIVEN** 开发者需要引用电量测试指令
- **WHEN** 访问 `AlloopCommand` 类
- **THEN** 系统 SHALL 提供以下常量：
  - `batteryTest = 0x26`（请求指令）
  - `batteryTestResponse = 0xA6`（响应指令）

#### Scenario: getCommandName() 映射

- **GIVEN** 日志系统需要指令名称
- **WHEN** 调用 `AlloopCommand.getCommandName(0x26)`
- **THEN** 系统 SHALL 返回 "batteryTest"

- **WHEN** 调用 `AlloopCommand.getCommandName(0xA6)`
- **THEN** 系统 SHALL 返回 "batteryTestResponse"

---

### Requirement: 模块导出 - alloop_blue.dart

系统 SHALL 在 SDK 主导出文件 `alloop_blue.dart` 中导出新增的模型和管理器。

#### Scenario: 外部导入 SDK

- **GIVEN** 用户在应用中导入 SDK
  ```dart
  import 'package:alloop_blue/alloop_blue.dart';
  ```
- **WHEN** 用户使用电量测试功能
- **THEN** 系统 SHALL 自动导出：
  - `BatteryTestResponse` 类（from 'src/models/battery_test_response.dart'）
  - `FactoryTestManager` 类（from 'src/core/managers/business/factory_test_manager.dart'）
  - 用户可直接使用，无需额外导入

---

## Non-Functional Requirements

### Performance

- 电量测试查询响应时间 SHALL <= 5 秒（包含超时时间）
- 数据解析时间 SHALL <= 1ms（6 字节数据）

### Security

- 危险指令（0x01, 0x02）SHALL 默认禁用
- 危险指令调用 SHALL 记录警告日志
- 文档 SHALL 明确标注危险性

### Reliability

- 字节解析 SHALL 使用 Big-Endian 字节序（符合协议规范）
- 数据不足 SHALL 抛出 `AlloopProtocolException`
- 响应类型不匹配 SHALL 由 BaseBusinessManager 自动处理

### Maintainability

- FactoryTestManager SHALL 遵循 SOLID 原则
- 未来扩展 SHALL 通过独立方法实现（每个工厂测试指令一个方法）
- 代码 SHALL 包含完整的文档注释

### Usability

- API SHALL 默认参数为安全查询（testCommand=0x00）
- 危险指令 SHALL 需要显式传参
- 错误消息 SHALL 清晰描述问题（如"Battery test response too short"）

---

## Compliance

- ✅ 符合 Alloop 蓝牙协议 03 § 7.35 规范
- ✅ 符合 SDK 架构设计（继承 BaseBusinessManager）
- ✅ 符合 OpenSpec 规范（包含 Requirements 和 Scenarios）
- ✅ 符合 SOLID 原则（单一职责、开闭原则）

---

## Future Expansion

本规范定义 Phase 1 功能（电量测试）。未来扩展计划：

- **Phase 2**: PPG、加速度、陀螺仪、四元数、温度、LED 测试（6 个指令）
- **Phase 3**: 烧码、验证码（2 个指令）
- **Phase 4**: 蓝牙载波、充放电测试（2 个指令）
- **Phase 5**: 退出工厂、进入船运、设备状态设置（3 个指令）
- **Phase 6**: 功耗测试（1 个指令）

详细扩展计划见 `design.md § Decision 5: 未来扩展计划`。
