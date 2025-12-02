# Spec Delta: 协议处理 - 工厂测试指令 BCC 豁免

> **变更类型**：MODIFIED
> **影响能力**：`protocol-handler`（协议处理）
> **关联变更**：`add-factory-test-battery`

---

## MODIFIED Requirements

### Requirement: 协议数据帧编解码必须区分工厂测试指令和标准指令

**变更说明**：
- **之前**：所有指令统一使用 `Type + Content + BCC` 格式
- **现在**：工厂测试指令使用 `Type + Content` 格式（无 BCC）

**原因**：固件团队决定工厂测试指令不包含 BCC 校验字节，以简化工厂环境的协议处理。

---

#### Scenario: 编码工厂测试请求指令（发送）

**Given** SDK 需要发送工厂测试电量指令（0x26）
**And** 指令内容为 `[0x02, 0x04]`（设置充电电流，档位 4）
**When** 调用 `AlloopPacket.toBytes()`
**Then** 返回的字节数组为 `[0x26, 0x02, 0x04]`（3 字节）
**And** 不包含 BCC 校验字节
**And** 设备可以正确解析此数据帧

**对比标准指令**：
- 标准指令（如 0x01 授权）：`[0x01, 0x00, 0x01]`（包含 BCC）
- 工厂测试指令（0x26）：`[0x26, 0x02, 0x04]`（无 BCC）

---

#### Scenario: 解码工厂测试响应指令（接收）

**Given** 设备返回工厂测试电量响应（0xA6）
**And** 原始字节为 `[0xA6, 0x00, 0x32, 0x15, 0x0E, 0xE2, 0x2F]`（7 字节）
**When** 调用 `AlloopPacket.fromBytes()`
**Then** 成功解析为 AlloopPacket
**And** `type = 0xA6`
**And** `content = [0x00, 0x32, 0x15, 0x0E, 0xE2, 0x2F]`（6 字节，全部作为 Content）
**And** 不验证 BCC 校验字节
**And** 不抛出 BCC 验证失败异常

**对比标准指令**：
- 标准响应（如 0x81 授权响应）：最后 1 字节为 BCC，需要验证
- 工厂测试响应（0xA6）：无 BCC，Content 包含所有 Type 后的字节

---

#### Scenario: 工厂测试指令识别正确性

**Given** SDK 定义了 30 个工厂测试指令（15 请求 + 15 响应）
**When** 调用 `FactoryTestCommands.isFactoryTestCommand(type)`
**Then** 返回 `true` 对于以下指令：
  - 请求指令：0x20, 0x21, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x28, 0x29, 0x2A, 0x2B, 0x2D, 0x2E, 0x30
  - 响应指令：0xA0, 0xA1, 0xA2, 0xA3, 0xA4, 0xA6, 0xA7, 0xA8, 0xA9, 0xAA, 0xAB, 0xAC, 0xB0, 0xCD, 0xD6
**And** 返回 `false` 对于所有标准指令（如 0x01, 0x07, 0x10, 0x40 等）

---

#### Scenario: 标准指令不受影响

**Given** SDK 需要发送授权指令（0x01）
**When** 调用 `AlloopPacket.toBytes()`
**Then** 仍然添加 BCC 校验字节
**And** 格式为 `Type + Content + BCC`
**And** BCC 验证正常工作

**验证**：
- [x] 授权指令（0x01/0x81）正常工作
- [x] 设备状态查询（0x07/0x87）正常工作
- [x] 设备状态同步（0x10/0x90）正常工作
- [x] 所有标准指令的 BCC 校验仍然有效

---

#### Scenario: 固件容忍度边界情况

**Context**: 固件对多余字节有一定容忍度，但有限制。

**Scenario 1**: 1 字节 Content + BCC（固件容忍）
**Given** SDK 错误地发送 `[0x26, 0x00, 0x26]`（多了 BCC）
**When** 设备接收数据
**Then** 设备可以容忍最后 1 字节
**And** 正确解析为 Content = `[0x00]`
**And** 返回正常响应

**Scenario 2**: 2 字节 Content + BCC（固件无法容忍）
**Given** SDK 错误地发送 `[0x26, 0x02, 0x04, 0x24]`（多了 BCC）
**When** 设备接收数据
**Then** 设备无法正确解析
**And** Content 被误解析为 `[0x02, 0x04, 0x24]`（3 字节）
**And** 设备超时无响应

**结论**: 固件容忍度有限，SDK 必须严格跳过 BCC 编码。

---

## ADDED Requirements

### Requirement: 提供工厂测试指令识别工具类

**新增内容**：`FactoryTestCommands` 工具类

**功能**：
1. 定义所有 30 个工厂测试指令常量
2. 提供静态方法 `isFactoryTestCommand(int type)` 判断指令类型
3. 使用 Set 数据结构确保 O(1) 查询性能

---

#### Scenario: 快速判断指令类型

**Given** SDK 需要编码/解码一个指令
**When** 调用 `FactoryTestCommands.isFactoryTestCommand(type)`
**Then** 在 O(1) 时间复杂度内返回结果
**And** 支持所有 30 个工厂测试指令
**And** 不误判标准指令

---

#### Scenario: 可扩展性

**Given** 协议未来新增工厂测试指令（如 0x31）
**When** 在 `_factoryTestCommandSet` 中添加新指令码
**Then** `isFactoryTestCommand()` 自动支持新指令
**And** 编解码逻辑自动应用 BCC 豁免

---

## 实现细节

### 核心代码路径

**编码（toBytes）**：
```dart
List<int> toBytes() {
  final bytes = <int>[];
  bytes.add(type);          // Type
  bytes.addAll(content);    // Content

  // 判断是否为工厂测试指令
  final isFactoryTest = FactoryTestCommands.isFactoryTestCommand(type);

  if (!isFactoryTest) {
    // 标准指令：添加 BCC 校验
    bytes.add(ByteUtils.blockCheckCharacter(bytes));
  }
  // 工厂测试指令：不添加 BCC，直接返回

  return bytes;
}
```

**解码（fromBytes）**：
```dart
static AlloopPacket? fromBytes(List<int> bytes) {
  if (bytes.isEmpty) return null;

  final type = bytes[0];
  final isFactoryTest = FactoryTestCommands.isFactoryTestCommand(type);

  if (isFactoryTest) {
    // 工厂测试指令：无 BCC 字节，直接解析
    final content = bytes.sublist(1);
    return AlloopPacket(type: type, content: content);
  } else {
    // 标准指令：需要 BCC 校验
    if (bytes.length < 2) return null;

    if (!ByteUtils.verifyBcc(bytes)) {
      return null; // BCC 校验失败
    }

    final content = bytes.sublist(1, bytes.length - 1);
    return AlloopPacket(type: type, content: content);
  }
}
```

**指令识别（FactoryTestCommands）**：
```dart
class FactoryTestCommands {
  static const Set<int> _factoryTestCommandSet = {
    // 请求指令 (0x20-0x30)
    0x20, 0x21, 0x22, 0x23, 0x24, 0x25, 0x26,
    0x27, 0x28, 0x29, 0x2A, 0x2B, 0x2D, 0x2E, 0x30,

    // 响应指令 (0xA0-0xD6)
    0xA0, 0xA1, 0xA2, 0xA3, 0xA4, 0xA6, 0xA7,
    0xA8, 0xA9, 0xAA, 0xAB, 0xAC, 0xB0, 0xCD, 0xD6,
  };

  static bool isFactoryTestCommand(int commandType) {
    return _factoryTestCommandSet.contains(commandType);
  }
}
```

---

## 验证标准

### 单元测试

- [x] `FactoryTestCommands.isFactoryTestCommand()` 正确识别所有 30 个工厂测试指令
- [x] `FactoryTestCommands.isFactoryTestCommand()` 不误判标准指令
- [x] `AlloopPacket.toBytes()` 工厂测试指令无 BCC
- [x] `AlloopPacket.toBytes()` 标准指令仍有 BCC
- [x] `AlloopPacket.fromBytes()` 工厂测试响应成功解析（无 BCC 验证）
- [x] `AlloopPacket.fromBytes()` 标准响应仍验证 BCC

### 集成测试

- [x] 真实设备测试 0x26 请求 → 0xA6 响应（电量查询）
- [x] 真实设备测试 0x26 请求（0x01 ADC 校准）
- [x] 标准指令（授权、状态查询）不受影响

---

## 已知限制

1. **0x02 充电电流设置指令**：当前固件不支持此子命令
   - SDK 正确发送：`[0x26, 0x02, 0x04]`（无 BCC）
   - 设备响应：超时无响应
   - 结论：固件限制，非 SDK 问题

2. **响应码不连续**：工厂测试响应码不按 `+0x80` 规则
   - 例如：0x2D → 0xCD（而非 0xAD）
   - 解决方案：使用 Set 精确匹配，不依赖范围判断

---

## 相关文档

- 协议文档：`docs/Alloop蓝牙协议03.md` § 7.27-7.42（工厂模式指令）
- 设计文档：`openspec/changes/fix-factory-test-bcc-exemption/design.md`
- 任务清单：`openspec/changes/fix-factory-test-bcc-exemption/tasks.md`
