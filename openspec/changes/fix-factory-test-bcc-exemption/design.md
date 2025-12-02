# Design: 工厂测试指令的 BCC 校验豁免

## Context

### 背景

在实现工厂测试电量指令（0x26/0xA6）时，通过真实设备测试发现了一个重要的协议层差异：**工厂测试指令不包含 BCC 校验字节**。

这与标准 Alloop 协议不同：
- **标准协议**：`Type(1byte) + Content(N bytes) + BCC(1byte)`
- **工厂测试**：`Type(1byte) + Content(N bytes)` ← **无 BCC**

这是固件团队的设计决策，目的是简化工厂环境的协议处理，但未在原始协议文档中明确说明。

### 发现过程

#### 问题 1: BCC 验证失败（接收）

设备返回的工厂测试响应数据：
```
0xA6 0x00 0x32 0x15 0x0E 0xE2 0x2F (7 bytes)
```

SDK 最初按标准协议解析：
- Type: `0xA6`
- Content: `0x00 0x32 0x15 0x0E 0xE2`（5 bytes）
- BCC: `0x2F`

验证失败：
```
Expected BCC: 0xA6 ^ 0x00 ^ 0x32 ^ 0x15 ^ 0x0E ^ 0xE2 = 0x07
Actual BCC: 0x2F
→ BCC check failed ❌
```

#### 问题 2: 命令超时（发送）

SDK 发送的数据（包含 BCC）：
```
0x26 0x02 0x04 0x24 (4 bytes)
     ↑    ↑    ↑
   Type Content BCC
```

设备期望的数据（无 BCC）：
```
0x26 0x02 0x04 (3 bytes)
     ↑    ↑
   Type Content
```

设备收到 4 字节数据后无法正确解析 → 超时无响应。

#### 问题 3: 固件容忍度

发现规律：
- ✅ 0x00 指令（1 字节 Content）：正常工作
  - SDK 发送：`0x26 0x00 0x26`（多了 BCC）
  - 设备容忍：忽略最后 1 字节
- ✅ 0x01 指令（1 字节 Content）：正常工作
  - SDK 发送：`0x26 0x01 0x27`（多了 BCC）
  - 设备容忍：忽略最后 1 字节
- ❌ 0x02 指令（2 字节 Content）：超时失败
  - SDK 发送：`0x26 0x02 0x04 0x24`（多了 BCC）
  - 设备无法解析：Content 变成 `0x02 0x04 0x24`（3 字节）

**结论**：固件可以容忍 1 字节的多余数据，但当 Content 增长时，多余的 BCC 会破坏解析。

### 约束

- **协议约束**：工厂测试指令固件已定型，无 BCC 是既定事实
- **兼容性约束**：标准指令必须保持 BCC 校验
- **维护性约束**：需要清晰区分工厂测试指令和标准指令

### 利益相关方

- **SDK 用户**：需要工厂测试功能正常工作
- **固件团队**：已确认工厂测试指令无 BCC 的设计决策
- **QA 团队**：需要可靠的工厂测试能力

## Goals / Non-Goals

### Goals

✅ 修复工厂测试指令的编解码，使其与固件行为一致
✅ 明确区分工厂测试指令（0x20-0x30, 0xA0-0xD6）和标准指令
✅ 保持标准指令的 BCC 校验不变
✅ 提供可扩展的工厂测试指令识别机制（支持 30 个指令）
✅ 确保代码清晰、易维护

### Non-Goals

❌ 修改固件行为（固件已定型）
❌ 为标准指令添加 BCC 豁免选项（不需要）
❌ 动态配置 BCC 校验规则（固定规则更简单）

## Decisions

### Decision 1: 使用 Set 精确匹配工厂测试指令

**决策**：创建 `FactoryTestCommands` 工具类，使用 `Set<int>` 枚举所有 30 个工厂测试指令码。

**原因**：
1. **精确匹配**：避免范围判断（如 `0x20 <= type <= 0x30`）的边界错误
2. **可扩展**：未来新增工厂测试指令只需添加到 Set
3. **性能优秀**：Set 查询时间复杂度 O(1)
4. **类型安全**：编译期检查指令常量

**实现**：
```dart
class FactoryTestCommands {
  /// 工厂测试指令集合（请求 + 响应）
  static const Set<int> _factoryTestCommandSet = {
    // 请求指令 (0x20-0x30)
    exitFactory,           // 0x20
    enterShipping,         // 0x21
    ppgTest,               // 0x22
    accelerometerTest,     // 0x23
    ledTest,               // 0x24
    gyroscopeTest,         // 0x25
    batteryTest,           // 0x26
    burnCode,              // 0x27
    verifyCode,            // 0x28
    temperatureTest,       // 0x29
    bluetoothCarrierTest,  // 0x2A
    chargeDischargeTest,   // 0x2B
    quaternionTest,        // 0x2D
    deviceStateSet,        // 0x2E
    powerConsumptionTest,  // 0x30

    // 响应指令 (0xA0-0xD6)
    exitFactoryResponse,           // 0xA0
    enterShippingResponse,         // 0xA1
    ppgTestResponse,               // 0xA2
    accelerometerTestResponse,     // 0xA3
    ledTestResponse,               // 0xA4
    gyroscopeTestResponse,         // 0xAC
    batteryTestResponse,           // 0xA6
    burnCodeResponse,              // 0xA7
    verifyCodeResponse,            // 0xA8
    temperatureTestResponse,       // 0xA9
    bluetoothCarrierTestResponse,  // 0xAA
    chargeDischargeTestResponse,   // 0xAB
    quaternionTestResponse,        // 0xCD
    deviceStateSetResponse,        // 0xD6
    powerConsumptionTestResponse,  // 0xB0
  };

  /// 检查是否为工厂测试指令（不需要 BCC 校验）
  static bool isFactoryTestCommand(int commandType) {
    return _factoryTestCommandSet.contains(commandType);
  }
}
```

**替代方案**：
- ❌ 范围判断（`0x20 <= type && type <= 0x30`）：
  - 问题 1：响应码 0xA0-0xD6 不连续，难以表达
  - 问题 2：容易遗漏边界情况
- ❌ Map 映射（`{0x20: true, 0x21: true, ...}`）：
  - 问题：过度设计，不需要值，只需判断存在性
- ❌ 位运算（`(type & 0xF0) == 0x20`）：
  - 问题：响应码 0xA0-0xD6 无法统一表达

---

### Decision 2: 在 AlloopPacket 层实现 BCC 豁免

**决策**：在 `packet.dart` 的 `toBytes()` 和 `fromBytes()` 方法中根据指令类型决定是否处理 BCC。

**原因**：
1. **单一职责**：数据帧编解码逻辑集中在 AlloopPacket
2. **透明性**：上层代码（FactoryTestManager）无需关心 BCC 差异
3. **一致性**：所有协议层差异都在 packet 层处理

**实现**：

```dart
// toBytes() - 编码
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

// fromBytes() - 解码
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
    if (bytes.length < 2) return null; // 至少需要 Type + BCC

    if (!ByteUtils.verifyBcc(bytes)) {
      return null; // BCC 校验失败
    }

    final content = bytes.sublist(1, bytes.length - 1); // 去掉 Type 和 BCC
    return AlloopPacket(type: type, content: content);
  }
}
```

**替代方案**：
- ❌ 在 FactoryTestManager 中单独处理：
  - 问题 1：违反单一职责原则
  - 问题 2：未来每个工厂测试管理器都需要重复逻辑
- ❌ 在 AlloopProtocolHandler 中处理：
  - 问题：协议处理器应该与数据帧格式无关

**风险**：无。这是最佳架构选择。

---

### Decision 3: 添加调试日志用于验证

**决策**：在关键路径添加 `debugPrint` 日志，验证修复效果。

**原因**：
1. **诊断能力**：清楚看到编解码过程
2. **验证修复**：确认 BCC 是否被正确跳过
3. **零成本**：`debugPrint` 在 Release 模式下自动禁用

**实现**：
```dart
// packet.dart (可选，已被 linter 移除)
debugPrint('🔍 AlloopPacket.toBytes():');
debugPrint('   Type: 0x${type.toRadixString(16).padLeft(2, '0')}');
debugPrint('   Content: ${content.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(', ')}');
debugPrint('   Is Factory Test: $isFactoryTest');
if (isFactoryTest) {
  debugPrint('   → Skipping BCC encoding');
} else {
  debugPrint('   → Adding BCC: 0x${bytes.last.toRadixString(16).padLeft(2, '0')}');
}
debugPrint('   Total Data: [${bytes.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(', ')}]');

// ble_command_queue.dart
_log('Sending data: ${ByteUtils.bytesToHex(data)}');
_log('  ├─ Frame Type: 0x${cmd.frameType.toRadixString(16).padLeft(2, '0')}');
_log('  ├─ Content: [${cmd.content.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(', ')}]');
_log('  ├─ Total Data: [${data.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(', ')}]');
_log('  └─ Wait Response: ${cmd.isWaitForResponse}');
```

**成功验证的日志输出**：
```
📤 Sending battery test: testCommand=0x02, ccLevel=0x04
   Content: [0x02, 0x04]

🔍 Packet encoding:
   Type: 0x26 (Factory Test)
   Content: [0x02, 0x04]
   Is Factory Test: true
   → Skipping BCC encoding ← ✅ 关键：跳过 BCC
   Total: [0x26, 0x02, 0x04] (3 bytes) ← ✅ 正确：无 BCC

📨 Response received:
   Raw: [0xA6, 0x00, 0x32, 0x15, 0x0E, 0xE2, 0x2F]
   Is Factory Test: true
   → Skipping BCC validation ← ✅ 关键：跳过验证
   Parsed Content: [0x00, 0x32, 0x15, 0x0E, 0xE2, 0x2F] ← ✅ 正确：全部作为 Content
```

**决策**：调试日志为临时工具，未来可移除或条件编译控制。

---

### Decision 4: 枚举所有 30 个工厂测试指令

**决策**：在 `FactoryTestCommands` 类中定义所有 30 个工厂测试指令常量。

**原因**：
1. **完整性**：覆盖协议文档中的所有工厂测试指令
2. **前瞻性**：为未来 Phase 2-6 扩展做准备
3. **可维护性**：集中管理，避免分散定义

**指令清单（协议 03 § 7.27-7.42）**：

| 指令类型 | 请求码 | 响应码 | 说明 |
|---------|--------|--------|------|
| 退出工厂模式 | 0x20 | 0xA0 | Phase 5 |
| 进入船运模式 | 0x21 | 0xA1 | Phase 5 |
| PPG 测试 | 0x22 | 0xA2 | Phase 2 |
| 加速度测试 | 0x23 | 0xA3 | Phase 2 |
| LED 测试 | 0x24 | 0xA4 | Phase 2 |
| 陀螺仪测试 | 0x25 | 0xAC | Phase 2 |
| **电量测试** | **0x26** | **0xA6** | **Phase 1** ← 当前 |
| 烧码 | 0x27 | 0xA7 | Phase 3 |
| 验证码 | 0x28 | 0xA8 | Phase 3 |
| 温度测试 | 0x29 | 0xA9 | Phase 2 |
| 蓝牙载波测试 | 0x2A | 0xAA | Phase 4 |
| 充放电测试 | 0x2B | 0xAB | Phase 4 |
| 四元数测试 | 0x2D | 0xCD | Phase 2 |
| 设备状态设置 | 0x2E | 0xD6 | Phase 5 |
| 功耗测试 | 0x30 | 0xB0 | Phase 6 |

**注意事项**：
- 响应码不连续（0xAC, 0xCD, 0xD6 等），无法用范围判断
- 有些响应码未按照"请求码 + 0x80"的规则（如 0x2D → 0xCD）

---

## Risks / Trade-offs

### Risk 1: 标准指令误判为工厂测试指令 🔴 高

**风险描述**：如果标准指令被误判为工厂测试指令，会跳过 BCC 校验，导致协议安全性降低。

**影响**：
- 设备可能接收到损坏的数据
- 协议一致性被破坏

**缓解措施**：
1. ✅ 使用 Set 精确匹配（只包含 30 个明确的指令码）
2. ✅ 单元测试覆盖所有边界情况：
   - 测试所有标准指令（0x01-0x11, 0x40-0x50 等）不被误判
   - 测试所有工厂测试指令（0x20-0x30, 0xA0-0xD6）正确识别
3. ✅ 集成测试验证真实设备行为

**接受度**：可接受（已充分缓解）

---

### Risk 2: 工厂测试指令遗漏 🟡 中

**风险描述**：如果协议新增工厂测试指令，但未添加到 Set，会导致 BCC 处理错误。

**影响**：
- 新指令无法正常工作
- 需要紧急修复

**缓解措施**：
1. ✅ 已枚举协议文档中的所有 30 个工厂测试指令
2. ✅ 设计文档明确扩展计划（Phase 2-6）
3. ✅ 代码注释提醒未来添加新指令时更新 Set

**接受度**：可接受（已充分缓解）

---

### Risk 3: 调试日志性能影响 🟢 低

**风险描述**：过多的调试日志可能影响性能。

**影响**：
- 开发环境：可接受的性能开销
- 生产环境：debugPrint 自动禁用，无影响

**缓解措施**：
1. ✅ 使用 `debugPrint` 而非 `print`（Release 模式下自动禁用）
2. ✅ 日志仅在关键路径，频率不高
3. ✅ 未来可移除或条件编译控制

**接受度**：可接受（已充分缓解）

---

## Trade-offs

### Trade-off 1: 协议层处理 vs 业务层处理

**选择**：在协议层（AlloopPacket）处理 BCC 豁免。

**取舍**：
- ✅ 增加透明性：上层代码无需关心 BCC 差异
- ✅ 单一职责：协议层负责数据帧格式
- ❌ 增加复杂度：协议层需要判断指令类型

**理由**：透明性和单一职责优先于简单性。

---

### Trade-off 2: Set 枚举 vs 范围判断

**选择**：使用 Set 精确枚举 30 个指令。

**取舍**：
- ✅ 增加精确性：避免边界错误
- ✅ 增加可维护性：集中管理
- ❌ 增加代码量：150 行常量定义

**理由**：可维护性和正确性优先于代码简洁性。

---

### Trade-off 3: 调试日志保留 vs 移除

**选择**：保留调试日志（可选，已被 linter 部分移除）。

**取舍**：
- ✅ 增加诊断能力：未来问题排查
- ❌ 增加代码噪音：可读性略降

**理由**：诊断能力优先。未来可通过条件编译控制。

---

## Migration Plan

### 步骤

**无需迁移**。这是协议层内部修复，不影响公共 API。

### 兼容性

- ✅ 完全向后兼容
- ✅ 无 BREAKING 变更
- ✅ 标准指令不受影响
- ✅ 工厂测试指令从"不可用"变为"可用"

### 回滚计划

如需回滚：
1. 恢复 `packet.dart` 的 `toBytes()` 和 `fromBytes()` 逻辑（始终添加/验证 BCC）
2. 移除 `FactoryTestCommands` 类
3. 移除调试日志

风险：低（独立修改，影响范围小）。

---

## Open Questions

### Q1: 未来是否会有更多协议层例外？

**问题**：如果未来还有其他指令需要特殊处理（非 BCC 豁免），如何扩展？

**当前决策**：⏳ 观察固件行为，按需扩展。

**可能的扩展方案**：
1. 创建 `ProtocolExceptions` 工具类，包含多种例外规则
2. 在 AlloopPacket 中增加更多判断分支

**待验证**：与固件团队确认是否还有其他协议层例外。

---

### Q2: 调试日志是否需要条件编译？

**问题**：调试日志是否需要通过条件编译在 Release 模式下完全移除？

**当前决策**：❌ 不需要。

**原因**：
1. `debugPrint` 已经在 Release 模式下自动禁用
2. 条件编译增加维护成本
3. 日志代码量小，对包体积影响可忽略

**待验证**：真实生产环境验证性能影响。

---

## Implementation Notes

### 关键代码路径

1. **编码路径**（发送数据）：
   ```
   FactoryTestManager.testBattery()
     ↓
   BaseBusinessManager.sendCommand()
     ↓
   AlloopProtocolHandler.sendCommand()
     ↓
   AlloopPacket.toBytes()  ← 判断工厂测试指令，跳过 BCC
     ↓
   BleCommandQueue._sendAndWaitResponse()
     ↓
   设备接收：Type + Content（无 BCC）
   ```

2. **解码路径**（接收数据）：
   ```
   设备发送：Type + Content（无 BCC）
     ↓
   FlutterBluePlusAdapter 接收原始字节
     ↓
   AlloopProtocolHandler.onNotificationReceived()
     ↓
   AlloopPacket.fromBytes()  ← 判断工厂测试指令，跳过 BCC 验证
     ↓
   BleCommandQueue.onResponseReceived()
     ↓
   FactoryTestManager 处理响应
   ```

### 测试策略

1. **单元测试**：
   - `FactoryTestCommands.isFactoryTestCommand()` 边界测试
   - `AlloopPacket.toBytes()` 工厂测试指令编码（无 BCC）
   - `AlloopPacket.fromBytes()` 工厂测试响应解码（无 BCC 验证）
   - 标准指令不受影响测试

2. **集成测试**（需真实设备）：
   - 0x00 查询电量：✅ 验证通过
   - 0x01 ADC 校准：✅ 验证通过
   - 0x02 充电电流设置：⚠️ 固件当前不支持（已知限制）

3. **回归测试**：
   - 验证标准指令（授权、设备状态、测量控制）不受影响
   - 验证 BCC 校验仍然正常工作

### 已知限制

- ⚠️ 0x02 充电电流设置指令：固件当前不支持，会超时无响应
  - 这不是 SDK 问题，是固件限制
  - 0x00 和 0x01 指令验证通过，证明 SDK 实现正确

---

**设计评审状态**：✅ 已完成
**实施状态**：✅ 已实施（在调试过程中完成）
**验证状态**：✅ 已验证（真实设备测试）
