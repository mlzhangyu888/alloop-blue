# Design: 工厂测试 - 电量测试指令

## Context

### 背景

Alloop Blue SDK 当前缺少工厂测试能力。根据 Alloop 蓝牙协议 03 § 7.26-7.44，设备支持 16 个工厂模式指令，用于生产线测试和硬件校准。电量测试指令（0x26/0xA6）是最常用的工厂测试功能之一。

### 约束

- **协议约束**：必须严格遵循 Alloop 蓝牙协议 03 § 7.35 规范
- **架构约束**：必须继承 BaseBusinessManager 基类
- **安全约束**：危险指令（ADC 校准、充电电流设置）需明确警告
- **平台约束**：兼容 iOS 和 Android

### 利益相关方

- **SDK 用户**：工厂测试应用开发者
- **生产线**：质量测试工程师
- **硬件团队**：电池校准需求

## Goals / Non-Goals

### Goals

✅ 实现电量测试查询功能（安全指令 0x00）
✅ 支持 ADC 校准和充电电流设置（危险指令 0x01、0x02）
✅ 提供类型安全的响应数据模型
✅ 遵循 BaseBusinessManager 架构模式
✅ 为未来 15 个工厂测试指令预留扩展空间

### Non-Goals

❌ 实现其他 15 个工厂测试指令（留待后续 Phase）
❌ 工厂模式状态管理（协议层已处理）
❌ UI 界面或示例应用

## Decisions

### Decision 1: 创建独立的 FactoryTestManager

**决策**：创建新的 `FactoryTestManager` 管理器，而不是在 `SystemControlManager` 中添加。

**原因**：
1. **单一职责原则**：
   - SystemControlManager：用户级系统控制（重启、恢复出厂、飞行模式）
   - FactoryTestManager：工厂级硬件测试（电量、PPG、加速度等）
2. **未来扩展性**：16 个工厂测试指令聚合在一个管理器中更易维护
3. **代码组织**：避免 SystemControlManager 过度膨胀

**替代方案**：
- ❌ 在 SystemControlManager 中添加：违反单一职责原则，未来难以维护
- ❌ 每个工厂测试独立管理器：过度工程化，16 个管理器管理成本高

**风险**：无。这是最佳架构选择。

---

### Decision 2: 默认只暴露安全指令（0x00 查询）

**决策**：`testBattery()` 方法默认参数为 `testCommand = 0x00`（安全查询），危险指令需显式传参。

**原因**：
1. **安全优先**：防止误用 ADC 校准（0x01）和充电电流设置（0x02）
2. **协议警告**：协议文档明确标注"请谨慎使用"
3. **用户体验**：90% 场景只需查询，默认安全符合直觉

**实现**：
```dart
Future<BatteryTestResponse> testBattery(
  String deviceId, {
  int testCommand = 0x00,  // 默认安全查询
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
```

**替代方案**：
- ❌ 三个独立方法（queryBattery、calibrateADC、setChargingCurrent）：过度设计，增加 API 复杂度
- ❌ 无默认值，强制传参：降低易用性

**风险**：开发者仍可能传错参数。缓解措施：文档明确警告，日志记录危险操作。

---

### Decision 3: 使用 Big-Endian 字节序解析多字节数据

**决策**：AD Data 和 Voltage 使用 `ByteUtils.bytesToInt16(bytes, offset, Endian.big)` 解析。

**原因**：
1. **协议规范**：Alloop 协议 01 § 3 明确规定"数据模式为大端模式（高位在前）"
2. **一致性**：与现有代码（DeviceStatus、AuthResponse）保持一致

**实现**：
```dart
factory BatteryTestResponse.fromBytes(List<int> bytes) {
  if (bytes.length < 6) {
    throw AlloopProtocolException('Battery test response too short: ${bytes.length} bytes');
  }

  return BatteryTestResponse(
    status: bytes[0],
    adData: ByteUtils.bytesToInt16(bytes, 1, Endian.big),   // bytes[1-2]
    voltage: ByteUtils.bytesToInt16(bytes, 3, Endian.big),  // bytes[3-4]
    batteryLevel: bytes[5],
    rawData: List.from(bytes),
  );
}
```

**风险**：字节序错误会导致数据解析错误。缓解措施：单元测试覆盖边界情况。

---

### Decision 4: 响应数据包含原始字节

**决策**：`BatteryTestResponse` 保存 `rawData` 字段。

**原因**：
1. **调试支持**：工厂测试场景需要原始数据用于问题排查
2. **协议验证**：方便验证 BCC 校验和数据完整性
3. **存储成本低**：6 字节数据，内存开销可忽略

**实现**：
```dart
class BatteryTestResponse {
  final List<int> rawData;  // 原始响应字节

  BatteryTestResponse({
    required this.rawData,
    // ... other fields
  });
}
```

---

### Decision 5: 未来扩展计划 - 6 阶段路线图

**决策**：为 FactoryTestManager 制定 6 阶段扩展计划，优先级基于使用频率和实现复杂度。

**阶段划分**：

| 阶段 | 优先级 | 指令 | 复杂度 |
|------|--------|------|--------|
| Phase 1 | 🔴 当前 | 电量测试（0x26） | 简单 |
| Phase 2 | 🟠 高 | PPG、加速度、陀螺仪、四元数、温度、LED（6个） | 中等 |
| Phase 3 | 🟡 中 | 烧码、验证码（2个） | 中等 |
| Phase 4 | 🟢 低 | 蓝牙载波、充放电（2个） | 复杂 |
| Phase 5 | 🔵 低 | 退出工厂、进入船运、设备状态设置（3个） | 简单 |
| Phase 6 | 🟣 低 | 功耗测试（1个） | 非常复杂 |

**原因**：
1. **优先级基于使用频率**：电量测试是最常用的工厂测试
2. **复杂度递增**：从简单查询逐步到复杂的功耗测试
3. **风险隔离**：每个阶段独立迭代，降低风险

详细扩展计划见 `proposal.md § 未来扩展路线图`。

## Risks / Trade-offs

### Risk 1: 危险指令误用 🔴 高

**风险描述**：开发者可能误用 ADC 校准（0x01）或充电电流设置（0x02），导致设备损坏。

**影响**：设备硬件损坏，生产线安全风险。

**缓解措施**：
1. ✅ 默认参数为安全查询（0x00）
2. ✅ 危险指令需显式传参
3. ✅ 代码日志记录警告信息
4. ✅ 文档明确标注"⚠️ 危险指令"
5. ✅ API 文档提供安全使用示例

**接受度**：可接受（已充分缓解）

---

### Risk 2: 未来扩展混乱 🟡 中

**风险描述**：16 个工厂测试指令如无规划，可能导致代码混乱。

**影响**：代码维护成本高，职责不清晰。

**缓解措施**：
1. ✅ 制定 6 阶段扩展路线图
2. ✅ 每个指令独立方法，单一职责
3. ✅ 设计文档明确架构原则
4. ✅ 每个 Phase 独立 OpenSpec 变更

**接受度**：可接受（已充分缓解）

---

### Risk 3: 字节解析错误 🟢 低

**风险描述**：Big-Endian 字节序解析错误，导致数据错误。

**影响**：测试结果不准确。

**缓解措施**：
1. ✅ 使用 ByteUtils 统一字节序处理
2. ✅ 单元测试覆盖边界情况
3. ✅ 保留原始字节用于调试

**接受度**：可接受（已充分缓解）

## Trade-offs

### Trade-off 1: 简单 API vs 安全性

**选择**：安全性优先。

**取舍**：
- ✅ 增加安全性：默认参数、日志警告、文档说明
- ❌ 降低便利性：危险指令需显式传参（但使用频率低，可接受）

**理由**：工厂测试涉及硬件操作，安全性优先于便利性。

---

### Trade-off 2: 独立管理器 vs 集中管理器

**选择**：独立 FactoryTestManager。

**取舍**：
- ✅ 增加清晰度：职责明确，易于维护
- ❌ 增加文件数：多 1 个管理器文件（但可接受，符合 SOLID 原则）

**理由**：长期可维护性优先于短期开发成本。

## Migration Plan

### 步骤

**无需迁移**。这是纯新增功能，不影响现有 API。

### 兼容性

- ✅ 完全向后兼容
- ✅ 无 BREAKING 变更
- ✅ 现有代码无需修改

### 回滚计划

如需回滚：
1. 从 AlloopDevice 移除 `factoryTestManager` getter
2. 从 alloop_blue.dart 移除导出
3. 删除新增文件

风险：低（独立模块，无依赖）。

## Open Questions

### Q1: 是否需要工厂模式状态检查？

**问题**：是否需要在 SDK 层检查设备是否处于工厂模式？

**当前决策**：❌ 不需要。

**原因**：
1. 协议层已处理：设备会返回错误状态码
2. 增加复杂度：需要同步设备状态
3. 性能影响：每次调用需额外查询

**待验证**：真实设备测试时确认协议层错误处理是否充分。

---

### Q2: 是否需要批量测试接口？

**问题**：生产线是否需要批量测试多个设备？

**当前决策**：⏳ 暂不实现。

**原因**：
1. 当前需求不明确
2. 多设备管理属于应用层职责
3. 可在未来 Phase 根据反馈添加

**待验证**：与工厂测试团队确认实际需求。

---

## Implementation Notes

### 关键代码路径

1. **用户调用**：
   ```
   AlloopDevice.factoryTestManager.testBattery(deviceId)
   ```

2. **协议流程**：
   ```
   FactoryTestManager.testBattery()
     ↓
   BaseBusinessManager.sendCommand(0x26, [0x00])
     ↓
   AlloopProtocolHandler.sendCommand()
     ↓
   BleCommandQueue (FIFO, 重试, 超时)
     ↓
   FlutterBluePlusAdapter.writeCharacteristic()
     ↓
   设备返回 0xA6 响应
     ↓
   BatteryTestResponse.fromBytes(response.content)
   ```

3. **异常处理**：
   - 协议异常：BaseBusinessManager 自动处理
   - 解析异常：BatteryTestResponse.fromBytes 抛出 AlloopProtocolException
   - 超时异常：BleCommandQueue 处理（默认 5 秒）

### 测试策略

1. **单元测试**：
   - BatteryTestResponse.fromBytes() 边界测试
   - Big-Endian 字节序验证
   - 危险指令警告日志

2. **集成测试**（需真实设备）：
   - 安全查询（0x00）
   - ADC 校准（0x01）- ⚠️ 谨慎测试
   - 充电电流设置（0x02）- ⚠️ 谨慎测试

3. **回归测试**：
   - 验证不影响现有设备状态查询
   - 验证不影响授权流程

---

**设计评审状态**：✅ 已完成
**开发状态**：⏳ 待实施
**预估工作量**：1-2 天
