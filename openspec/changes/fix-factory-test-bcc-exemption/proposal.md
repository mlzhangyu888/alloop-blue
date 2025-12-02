# Change: 修复工厂测试指令的 BCC 校验豁免

## Why

**问题/机会**：
在实现工厂测试电量指令（0x26）时，发现设备固件对工厂测试指令采用了**无 BCC 校验**的数据帧格式，这与标准 Alloop 协议不同。SDK 最初按照标准协议实现（包含 BCC），导致以下问题：

1. **BCC 验证失败**：设备返回的工厂测试响应（0xA6）不包含 BCC 字节，SDK 的 `fromBytes()` 因 BCC 校验失败而拒绝解析
2. **命令超时**：SDK 发送的工厂测试请求（0x26）包含 BCC 字节，设备无法正确解析，导致超时无响应
3. **固件容忍度有限**：对于 1 字节 Content 的指令，设备可以容忍多余的 BCC 字节；但对于 2+ 字节 Content（如 0x02 设置充电电流），多余的 BCC 字节会破坏解析

**根本原因**：
固件团队决定工厂测试指令**不包含 BCC 校验字节**，以简化工厂环境的协议处理。这是协议的例外规则，未在原始文档中明确说明。

**业务价值**：
- ✅ 修复工厂测试功能，使其可正常工作
- ✅ 支持完整的工厂测试指令集（30 个指令）
- ✅ 为未来工厂测试扩展奠定基础

## What Changes

### 核心变更

1. **修改 AlloopPacket 编码逻辑**（`packet.dart`）
   - `toBytes()` 方法：工厂测试指令跳过 BCC 编码
   - 格式变化：
     - 标准指令：`Type(1byte) + Content(N bytes) + BCC(1byte)`
     - 工厂测试：`Type(1byte) + Content(N bytes)` ← **无 BCC**

2. **修改 AlloopPacket 解码逻辑**（`packet.dart`）
   - `fromBytes()` 方法：工厂测试响应跳过 BCC 验证
   - 格式处理：
     - 标准指令：验证最后 1 字节 BCC
     - 工厂测试：Content 包含所有 Type 后的字节，无需验证

3. **新增 FactoryTestCommands 工具类**（`alloop_commands.dart`）
   - 定义 30 个工厂测试指令常量（15 请求 + 15 响应）
   - 提供 `isFactoryTestCommand(int type)` 静态方法判断是否为工厂测试指令
   - 指令范围：
     - 请求指令：`0x20-0x30`（退出工厂、进入船运、PPG测试、电量测试等）
     - 响应指令：`0xA0-0xD6`（对应的响应码）

4. **增强调试日志**（临时，可选）
   - `ble_command_queue.dart`：记录详细的发送/接收数据
   - `packet.dart`：记录编码过程（已被 linter 移除，视为临时调试工具）

### 非功能性变更

- 更新设计文档：补充 BCC 豁免机制的架构决策
- 更新协议处理文档：说明工厂测试指令的特殊性

### 不包含的变更（Non-Goals）

- ❌ 修改协议规范文档（固件行为已确定）
- ❌ 修改其他协议指令的 BCC 处理（仅限工厂测试）
- ❌ 添加配置选项动态控制 BCC（固定规则更简单）

## Impact

### 影响的能力（Affected Capabilities）

- **修改能力**：`protocol-handler`（协议处理）
- **修复能力**：`factory-test`（工厂测试）
- **依赖能力**：`device-management`（设备管理）

### 影响的代码

**修改文件**：
- `lib/src/models/protocol/packet.dart`（+15 行，修改编解码逻辑）
- `lib/src/core/constants/alloop_commands.dart`（+152 行，新增 FactoryTestCommands 类）
- `lib/src/core/queue/ble_command_queue.dart`（+7 行，增强调试日志，临时）

**影响的测试**：
- 需要更新 `packet_test.dart`：测试工厂测试指令的编解码
- 需要更新 `alloop_commands_test.dart`：测试 `isFactoryTestCommand()` 方法

### 风险和缓解措施

| 风险 | 严重性 | 缓解措施 |
|------|--------|----------|
| 标准指令误判为工厂测试指令 | 🔴 高 | 1. 使用 Set 精确匹配 30 个指令码<br>2. 单元测试覆盖边界情况<br>3. 标准指令不受影响（0x01-0x11, 0x40-0x50等） |
| 工厂测试指令误判为标准指令 | 🟡 中 | 1. 枚举所有 30 个工厂测试指令<br>2. 集成测试验证真实设备行为 |
| 调试日志影响性能 | 🟢 低 | 1. 使用 debugPrint（Release 模式下自动禁用）<br>2. 未来可移除临时日志 |

### Breaking Changes

**无 BREAKING 变更**。这是协议层内部修复，不影响公共 API。

**向后兼容性**：
- ✅ 标准指令（非工厂测试）完全不受影响
- ✅ 现有代码无需修改
- ✅ 工厂测试指令从"不可用"变为"可用"

### 依赖变更

无新增外部依赖。添加了 Flutter 内部依赖：
- `import 'package:flutter/foundation.dart';`（用于 debugPrint）

### 部署注意事项

- ✅ 需要重新测试所有工厂测试指令（0x20-0x30）
- ✅ 确认标准指令（0x01-0x11 等）不受影响
- ⚠️ 注意：0x02 充电电流设置指令当前固件不支持（已知限制）

### 迁移指南

无需迁移。现有代码完全兼容。

---

**变更规模**：小（Small）
- 新增代码：约 160 行（FactoryTestCommands 类 ~150 行，调试日志 ~10 行）
- 修改代码：约 15 行（packet.dart 编解码逻辑）
- 影响文件：3 个文件
- 开发时间：已完成（在调试过程中实施）

---

**调试日志**：
成功验证修复后的日志输出：
```
📤 Sending battery test command: testCommand=0x02, ccLevel=0x04
   Content: [0x02, 0x04]

🔍 AlloopPacket.toBytes():
   Type: 0x26 (Factory Test)
   Content: [0x02, 0x04] (2 bytes)
   Is Factory Test: true
   → Skipping BCC encoding
   Total Data: [0x26, 0x02, 0x04] (3 bytes) ← 正确：无 BCC

📨 Response received: 0xA6 0x00 0x32 0x15 0x0E 0xE2 0x2F
   Type: 0xA6 (Factory Test Response)
   Data Length: 7 bytes
   Is Factory Test: true
   → Skipping BCC validation
   Parsed Content: [0x00, 0x32, 0x15, 0x0E, 0xE2, 0x2F] ← 正确：全部作为 Content
```

**已知限制**：
- 0x02 充电电流设置指令：固件当前不支持，超时无响应（非 SDK 问题）
- 0x00 查询电量：✅ 正常工作
- 0x01 ADC 校准：✅ 正常工作
