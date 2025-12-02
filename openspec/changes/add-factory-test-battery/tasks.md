# Tasks: 工厂测试 - 电量测试指令

## 1. OpenSpec 准备工作

- [x] 1.1 创建 OpenSpec 变更提案目录结构
- [x] 1.2 编写 proposal.md（Why/What/Impact）
- [x] 1.3 编写 design.md（Context/Decisions/Risks）
- [x] 1.4 编写 tasks.md（本文件）
- [ ] 1.5 编写 specs/factory-test/spec.md（ADDED Requirements）
- [ ] 1.6 运行 `openspec validate add-factory-test-battery --strict`
- [ ] 1.7 修复验证错误（如有）
- [ ] 1.8 等待用户批准提案

## 2. 协议常量定义

**文件**: `lib/src/core/constants/alloop_commands.dart`

- [ ] 2.1 添加电量测试请求常量 `batteryTest = 0x26`
- [ ] 2.2 添加电量测试响应常量 `batteryTestResponse = 0xA6`
- [ ] 2.3 在 `getCommandName()` 方法中添加 case 映射
- [ ] 2.4 验证常量值与协议文档一致

**预期代码**：
```dart
// 工厂模式指令
static const int batteryTest = 0x26;
static const int batteryTestResponse = 0xA6;

// 在 getCommandName() 中添加
case AlloopCommand.batteryTest:
  return 'batteryTest';
case AlloopCommand.batteryTestResponse:
  return 'batteryTestResponse';
```

## 3. 数据模型实现

**文件**: `lib/src/models/battery_test_response.dart`（新建）

- [ ] 3.1 创建 BatteryTestResponse 类
- [ ] 3.2 定义字段：status, adData, voltage, batteryLevel, rawData
- [ ] 3.3 实现 isSuccess getter（status == 0x00）
- [ ] 3.4 实现 fromBytes 工厂方法
  - [ ] 3.4.1 验证字节长度（最少 6 字节）
  - [ ] 3.4.2 使用 ByteUtils.bytesToInt16 解析 adData（Big-Endian）
  - [ ] 3.4.3 使用 ByteUtils.bytesToInt16 解析 voltage（Big-Endian）
  - [ ] 3.4.4 解析 batteryLevel
  - [ ] 3.4.5 保存原始字节 rawData
  - [ ] 3.4.6 抛出 AlloopProtocolException（如数据不足）
- [ ] 3.5 实现 toString() 方法（便于调试）
- [ ] 3.6 添加类级别文档注释

**预期代码**：
```dart
/// 电量测试响应数据
///
/// 对应协议: 0xA6 (batteryTestResponse)
/// 参考: Alloop蓝牙协议03.md § 7.35
class BatteryTestResponse {
  final int status;
  final int adData;
  final int voltage;
  final int batteryLevel;
  final List<int> rawData;

  bool get isSuccess => status == 0x00;

  BatteryTestResponse({...});

  factory BatteryTestResponse.fromBytes(List<int> bytes) {
    if (bytes.length < 6) {
      throw AlloopProtocolException('Battery test response too short: ${bytes.length} bytes');
    }
    return BatteryTestResponse(...);
  }

  @override
  String toString() => 'BatteryTestResponse(...)';
}
```

## 4. 业务管理器实现

**文件**: `lib/src/core/managers/business/factory_test_manager.dart`（新建）

- [ ] 4.1 创建 FactoryTestManager 类
- [ ] 4.2 继承 BaseBusinessManager
- [ ] 4.3 实现构造函数
  - [ ] 4.3.1 接收 AlloopProtocolHandler 参数
  - [ ] 4.3.2 调用 super(protocolHandler, 'FactoryTestManager')
- [ ] 4.4 实现 testBattery() 方法
  - [ ] 4.4.1 定义参数：deviceId, testCommand（默认 0x00）
  - [ ] 4.4.2 添加危险指令日志警告（0x01, 0x02）
  - [ ] 4.4.3 调用 sendCommand() 发送 0x26 指令
  - [ ] 4.4.4 验证响应类型为 0xA6
  - [ ] 4.4.5 解析响应为 BatteryTestResponse
  - [ ] 4.4.6 返回 BatteryTestResponse
- [ ] 4.5 添加方法级别文档注释（包含安全警告）
- [ ] 4.6 添加类级别文档注释（说明职责和未来扩展）

**预期代码**：
```dart
/// 工厂测试管理器
///
/// 负责管理所有工厂模式测试功能。
/// Phase 1: 电量测试
/// 未来扩展: PPG、加速度、陀螺仪等 15 个工厂测试指令
class FactoryTestManager extends BaseBusinessManager {
  FactoryTestManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'FactoryTestManager');

  /// 执行电量测试
  ///
  /// [testCommand]:
  /// - 0x00: 获取当前电量信息（默认，安全）
  /// - 0x01: 启动 ADC 电压校准 ⚠️ 危险指令，请谨慎使用
  /// - 0x02: 设置充电电流 ⚠️ 危险指令，请谨慎使用
  Future<BatteryTestResponse> testBattery(
    String deviceId, {
    int testCommand = 0x00,
  }) async {
    // 危险指令警告
    if (testCommand == 0x01 || testCommand == 0x02) {
      log('WARNING: Dangerous command 0x${testCommand.toRadixString(16).padLeft(2, '0')}');
    }

    final response = await sendCommand(
      deviceId,
      AlloopCommand.batteryTest,
      content: [testCommand],
      expectedResponseType: AlloopCommand.batteryTestResponse,
    );

    return BatteryTestResponse.fromBytes(response.content);
  }
}
```

## 5. 集成到 AlloopDevice

**文件**: `lib/src/api/alloop_device.dart`

- [ ] 5.1 添加私有字段 `late final FactoryTestManager _factoryTestManager;`
- [ ] 5.2 在构造函数中初始化管理器
  ```dart
  _factoryTestManager = FactoryTestManager(_protocolHandler);
  ```
- [ ] 5.3 添加 public getter
  ```dart
  /// 工厂测试管理器
  FactoryTestManager get factoryTestManager => _factoryTestManager;
  ```
- [ ] 5.4 在 dispose() 方法中清理资源（如需要）

## 6. 导出新模型和管理器

**文件**: `lib/alloop_blue.dart`

- [ ] 6.1 导出数据模型：`export 'src/models/battery_test_response.dart';`
- [ ] 6.2 导出业务管理器：`export 'src/core/managers/business/factory_test_manager.dart';`
- [ ] 6.3 验证导出顺序（按字母排序，保持一致性）

## 7. 文档更新

### 7.1 README.md

- [ ] 7.1.1 在"阶段1 已完成功能"中添加"工厂测试 - 电量测试"（如已合并到 main）
- [ ] 7.1.2 在"快速开始"章节添加电量测试示例
  ```dart
  // 工厂测试：查询电量
  final batteryTest = await device.factoryTestManager.testBattery(deviceId);
  print('电池电压: ${batteryTest.voltage} mV');
  print('电量等级: ${batteryTest.batteryLevel}%');
  ```
- [ ] 7.1.3 添加安全警告说明

### 7.2 QUICK_REFERENCE.md

- [ ] 7.2.1 在"核心类索引 - 业务管理（Core Layer）"表格中添加：
  ```
  | FactoryTestManager | lib/src/core/managers/business/factory_test_manager.dart | 工厂测试管理 | 0x26/0xA6 | ✅ Phase 1 |
  ```
- [ ] 7.2.2 在"数据模型索引"表格中添加：
  ```
  | BatteryTestResponse | lib/src/models/battery_test_response.dart | 电量测试响应数据 | status, adData, voltage, batteryLevel (0xA6) |
  ```

### 7.3 CODE_MAP.md

- [ ] 7.3.1 在"第 2 层：核心层（业务逻辑）"中添加 FactoryTestManager
  ```
  ├── factory_test_manager.dart      # 工厂测试管理 ✅ Phase 1
  │   ├── testBattery()              #    电量测试
  ```
- [ ] 7.3.2 在"数据模型 & 工具类 - 数据模型"中添加 BatteryTestResponse
  ```
  ├── battery_test_response.dart     # 电量测试响应数据
  │   └── BatteryTestResponse        #    status, adData, voltage, batteryLevel
  │       └── fromBytes()            #    从协议数据解析（0xA6）
  ```
- [ ] 7.3.3 在"常见修改场景 - 场景 2: 添加新的业务功能"中添加 FactoryTestManager 作为示例

## 8. 代码审查

- [ ] 8.1 运行 code-reviewer agent 审查新增代码
  - [ ] 8.1.1 检查字节序（Big-Endian）
  - [ ] 8.1.2 检查边界条件（bytes.length < 6）
  - [ ] 8.1.3 检查日志记录
  - [ ] 8.1.4 检查文档注释完整性
- [ ] 8.2 修复审查发现的问题

## 9. 测试（手动测试，单元测试待后续）

- [ ] 9.1 编译检查（flutter analyze）
- [ ] 9.2 连接真实设备测试（如有）
  - [ ] 9.2.1 测试安全查询（0x00）
  - [ ] 9.2.2 验证响应数据解析正确
  - [ ] 9.2.3 验证 Big-Endian 字节序
  - [ ] 9.2.4 ⚠️ 谨慎测试危险指令（0x01, 0x02）
- [ ] 9.3 回归测试：验证不影响现有功能

## 10. OpenSpec 归档（部署后）

- [ ] 10.1 合并代码到 main 分支
- [ ] 10.2 运行 `openspec archive add-factory-test-battery --yes`
- [ ] 10.3 验证归档成功
- [ ] 10.4 更新 `openspec/specs/factory-test/spec.md`（如需要）

---

## 任务进度追踪

- **已完成**: 4 / 65
- **进行中**: 1（编写 specs/factory-test/spec.md）
- **待开始**: 60
- **预估时间**: 1-2 天

## 注意事项

⚠️ **危险指令警告**：
- ADC 校准（0x01）和充电电流设置（0x02）可能损坏设备
- 仅在工厂模式下使用
- 测试前请确认设备可丢弃或有备份

✅ **质量标准**：
- 所有代码必须有文档注释
- 字节序必须为 Big-Endian
- 异常处理必须完善
- 日志记录清晰可追踪

📚 **参考文档**：
- 协议文档：`docs/Alloop蓝牙协议03.md` § 7.35
- 架构设计：`docs/alloop_blue SDK架构设计方案.md`
- 业务管理器开发：`docs/alloop_blue SDK管理器开发指引.md`
- 快速参考：`docs/QUICK_REFERENCE.md`
