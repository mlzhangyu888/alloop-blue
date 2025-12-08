# Tasks: 完善历史数据同步机制

## 任务概览

本提案共包含 **3 个阶段 15 个任务**，预计开发周期 3-5 天。

## Phase 1: 完成重传机制 (优先级: P0)

### Task 1.1: 实现 _waitForRetransmission() 方法

**文件**: `lib/src/core/managers/business/history_data_manager.dart`

**目标**: 替换 `Future.delayed()` 临时方案，实现基于 Completer 和 Timer 的重传等待机制

**实现步骤**:
1. 在 HistoryDataManager 类中添加 `_waitForRetransmission()` 私有方法
2. 使用 `Timer.periodic` 定时检查 buffer.receivedCount 变化
3. 实现超时机制（5秒超时）
4. 返回 Future<bool> 表示是否成功接收到重传数据

**验收标准**:
- 方法签名正确：`Future<bool> _waitForRetransmission(_ContinuousSyncBuffer buffer, int expectedNewCount, Duration timeout)`
- 能够正确检测新数据接收（receivedCount 增加）
- 超时后正确返回 false
- 成功接收后及时返回 true

**依赖**: 无

**预计工作量**: 0.5 天

---

### Task 1.2: 替换 syncHistoryMeasurementsAuto() 中的 TODO

**文件**: `lib/src/core/managers/business/history_data_manager.dart:498`

**目标**: 使用 `_waitForRetransmission()` 替换临时的 `Future.delayed()`

**实现步骤**:
1. 定位 line 498 的 TODO 注释
2. 删除 `await Future.delayed(Duration(seconds: 2));` 临时等待
3. 调用 `_waitForRetransmission(buffer, missing.length, Duration(seconds: 5))`
4. 根据返回值处理重传结果（成功/超时）

**验收标准**:
- TODO 注释已删除
- 使用 `_waitForRetransmission()` 等待重传数据
- 超时时记录警告日志
- 成功接收后继续丢包检测循环

**依赖**: Task 1.1

**预计工作量**: 0.5 天

---

### Task 1.3: 测试重传流程

**文件**: 新建 `test/unit/history_data_manager_retransmission_test.dart`

**目标**: 验证丢包检测和重传机制的正确性

**测试用例**:
1. 测试无丢包场景（完整接收）
2. 测试单包丢失场景（重传成功）
3. 测试多包丢失场景（重传成功）
4. 测试重传超时场景（放弃重传）
5. 测试最大重传次数限制（3次）

**验收标准**:
- 所有测试用例通过
- 覆盖率 ≥ 80%

**依赖**: Task 1.2

**预计工作量**: 1 天

---

## Phase 2: 实现历史数据同步 Stream 接口 (优先级: P0)

### Task 2.1: 实现 syncHistorySportsRecords()

**文件**: `lib/src/core/managers/business/history_data_manager.dart`

**目标**: 按照 design.md 中的 Stream 接口模板，实现历史运动记录的同步

**实现步骤**:
1. 添加公开方法签名：
   ```dart
   Stream<HistorySport> syncHistorySportsRecords(String deviceId)
   ```
2. 实现内部方法 `_syncHistorySportsRecordsInternal()`，接收 `StreamController<HistorySport>`
3. 监听连续模式切换（0x49，dataType=0x01）
4. 监听数据同步（0x41）
5. 普通模式：立即添加到 Stream (`controller.add()`)
6. 连续模式：缓存后批量添加到 Stream
7. 实现 ACK 确认（普通模式，0xC1）
8. 实现丢包检测与重传（连续模式）

**验收标准**:
- 方法签名正确：返回 `Stream<HistorySport>`
- 普通模式：数据立即通过 Stream 发出
- 连续模式：批量接收后逐条通过 Stream 发出
- Stream 在同步完成后正确关闭
- 丢包检测和重传逻辑正确
- 错误处理完整（通过 `controller.addError()`）

**依赖**: Task 1.2

**预计工作量**: 1 天

---

### Task 2.2: 实现 syncHistoryActivities()

**文件**: `lib/src/core/managers/business/history_data_manager.dart`

**目标**: 按照 design.md 中的 Stream 接口模板，实现历史活动信息的同步

**实现步骤**:
1. 添加公开方法签名：
   ```dart
   Stream<HistoryActivity> syncHistoryActivities(String deviceId)
   ```
2. 实现内部方法 `_syncHistoryActivitiesInternal()`，接收 `StreamController<HistoryActivity>`
3. 监听连续模式切换（0x49，dataType=0x10）
4. 监听数据同步（0x47）
5. 普通模式：立即添加到 Stream (`controller.add()`)
6. 连续模式：缓存后批量添加到 Stream
7. 实现 ACK 确认（普通模式，0xC7）
8. 实现丢包检测与重传（连续模式）

**验收标准**:
- 方法签名正确：返回 `Stream<HistoryActivity>`
- 普通模式：数据立即通过 Stream 发出
- 连续模式：批量接收后逐条通过 Stream 发出
- Stream 在同步完成后正确关闭
- 丢包检测和重传逻辑正确
- 错误处理完整（通过 `controller.addError()`）
- ⚠️ 注意：仅适用于 BOR02（两个温度传感器的型号）

**依赖**: Task 1.2

**预计工作量**: 1 天

---

### Task 2.3: 添加数据类型常量

**文件**: `lib/src/core/managers/business/history_data_manager.dart`

**目标**: 定义数据类型常量，统一三个 Auto 方法

**实现步骤**:
1. 在 HistoryDataManager 类内添加私有常量类：
   ```dart
   class _HistoryDataType {
     static const int measurement = 0x00;  // 历史测量信息
     static const int sport = 0x01;        // 历史运动记录
     static const int activity = 0x10;     // 历史活动信息V2
   }
   ```
2. 在三个 Auto 方法中使用这些常量

**验收标准**:
- 常量定义正确
- 三个 Auto 方法都使用常量代替魔法数字

**依赖**: Task 2.1, Task 2.2

**预计工作量**: 0.5 天

---

### Task 2.4: 测试三种数据类型的同步

**文件**: 新建 `test/unit/history_data_manager_stream_test.dart`

**目标**: 验证三种数据类型的 Stream 接口正确性

**测试用例**:
1. 测试 Measurement 数据同步（普通模式 + 连续模式）
   - 验证 Stream 逐条接收数据
   - 验证 Stream 批量接收数据
   - 验证 Stream 正确关闭
2. 测试 Sport 数据同步（普通模式 + 连续模式）
3. 测试 Activity 数据同步（普通模式 + 连续模式）
4. 测试模式切换逻辑（设备自动切换到连续模式）
5. 测试 Stream 生命周期管理
6. 测试错误通过 Stream 正确传播

**验收标准**:
- 所有测试用例通过
- 验证 Stream 数据顺序正确
- 验证 Stream 关闭时机正确
- 验证错误处理正确
- 覆盖率 ≥ 80%

**依赖**: Task 2.3

**预计工作量**: 1 天

---

## Phase 3: 文档和示例 (优先级: P1)

### Task 3.1: 更新 README.md 使用示例

**文件**: `README.md`

**目标**: 添加历史数据同步的完整示例

**实现步骤**:
1. 在 § 10 历史数据同步章节添加三种数据类型的示例
2. 说明普通模式和连续模式的区别
3. 添加丢包重传的说明
4. 添加注意事项（蓝牙连接稳定性、同步完成后数据清除等）

**验收标准**:
- 示例代码完整且可运行
- 注释清晰易懂
- 包含错误处理示例

**依赖**: Task 2.4

**预计工作量**: 0.5 天

---

### Task 3.2: 更新 CODE_MAP.md 架构说明

**文件**: `docs/CODE_MAP.md`

**目标**: 更新历史数据同步架构章节

**实现步骤**:
1. 添加双模式同步机制说明
2. 更新 HistoryDataManager 方法列表
3. 添加 _ContinuousSyncBuffer 说明
4. 添加重传机制流程图

**验收标准**:
- 架构说明准确完整
- 流程图清晰易懂

**依赖**: Task 2.4

**预计工作量**: 0.5 天

---

### Task 3.3: 更新 QUICK_REFERENCE.md

**文件**: `docs/QUICK_REFERENCE.md`

**目标**: 更新协议指令速查表和常见问题

**实现步骤**:
1. 确认历史数据同步指令的完整性（0x40/C0, 0x41/C1, 0x47/C7, 0x49/C9, 0x4B）
2. 在常见问题中添加 Q10: 历史数据同步常见问题
3. 添加数据模型索引（HistoryMeasurement, HistorySport, HistoryActivity）

**验收标准**:
- 指令速查表完整
- 常见问题清晰准确

**依赖**: Task 2.4

**预计工作量**: 0.5 天

---

### Task 3.4: 添加单元测试

**文件**: 新建 `test/unit/continuous_sync_buffer_test.dart`

**目标**: 为 _ContinuousSyncBuffer 编写完整的单元测试

**测试用例**:
1. 测试 `setExpectedCount()` 和 `add()` 基本功能
2. 测试 `isComplete()` 边界情况
3. 测试 `getMissingSeqs()` 丢包检测算法
   - 无丢包场景
   - 单包丢失场景
   - 多包丢失场景（连续/非连续）
   - 边界情况（第一包/最后一包丢失）
4. 测试 `getAllInOrder()` 排序功能

**验收标准**:
- 所有测试用例通过
- 覆盖率 = 100%

**依赖**: Task 2.4

**预计工作量**: 1 天

---

### Task 3.5: 添加集成测试

**文件**: 新建 `test/integration/history_data_sync_integration_test.dart`

**目标**: 模拟真实设备，测试完整的历史数据同步流程

**测试场景**:
1. 普通模式完整流程（< 50 条数据）
2. 连续模式完整流程（≥ 50 条数据，无丢包）
3. 连续模式丢包场景（重传成功）
4. 连续模式丢包场景（重传失败，超时）
5. 模式切换场景（设备主动切换到连续模式）

**验收标准**:
- 所有测试场景通过
- Mock 设备行为符合协议规范

**依赖**: Task 3.4

**预计工作量**: 1.5 天

---

## 任务依赖关系图

```
Phase 1 (完成重传机制)
  Task 1.1 _waitForRetransmission()
    ↓
  Task 1.2 替换 TODO
    ↓
  Task 1.3 测试重传流程
    ↓
Phase 2 (实现缺失的 Auto 方法)
  Task 2.1 syncHistorySportsRecordsAuto() ──┐
  Task 2.2 syncHistoryActivitiesAuto() ────┤
                                           ↓
                                    Task 2.3 数据类型常量
                                           ↓
                                    Task 2.4 测试三种数据类型
                                           ↓
Phase 3 (文档和示例)
  Task 3.1 更新 README.md ──────┐
  Task 3.2 更新 CODE_MAP.md ────┤
  Task 3.3 更新 QUICK_REFERENCE ┤
  Task 3.4 单元测试 ───────────┤
  Task 3.5 集成测试 ───────────┘
```

## 工作量估算

| 阶段 | 任务数 | 预计工作量 |
|------|--------|-----------|
| Phase 1: 完成重传机制 | 3 | 2 天 |
| Phase 2: 实现缺失的 Auto 方法 | 4 | 3.5 天 |
| Phase 3: 文档和示例 | 5 | 4 天 |
| **总计** | **12** | **9.5 天** |

## 里程碑

- **Milestone 1** (Day 2): Phase 1 完成，重传机制可用
- **Milestone 2** (Day 5.5): Phase 2 完成，三种数据类型 Auto 方法全部实现
- **Milestone 3** (Day 9.5): Phase 3 完成，文档和测试完整

## 风险与缓解

| 风险 | 可能性 | 影响 | 缓解措施 |
|------|--------|------|---------|
| 重传超时机制不稳定 | 中 | 高 | 充分测试各种网络条件，调整超时参数 |
| 丢包检测算法边界情况 | 中 | 中 | 完善单元测试，覆盖所有边界情况 |
| 三种数据类型差异导致代码不一致 | 低 | 中 | 提取通用逻辑，使用模板方法模式 |
| 集成测试 Mock 设备行为复杂 | 高 | 低 | 优先保证核心流程测试，边界情况可后续补充 |

## 验收标准（整体）

1. **功能完整性**:
   - ✅ 重传机制完整可用（无 TODO）
   - ✅ 三种数据类型都有 Auto 方法
   - ✅ 普通模式和连续模式切换正确

2. **代码质量**:
   - ✅ 单元测试覆盖率 ≥ 80%
   - ✅ 集成测试通过
   - ✅ 无魔法数字，使用常量

3. **文档完整性**:
   - ✅ README.md 有完整示例
   - ✅ CODE_MAP.md 架构说明更新
   - ✅ QUICK_REFERENCE.md 指令速查完整

4. **性能要求**:
   - ✅ 普通模式：约 100ms/条
   - ✅ 连续模式：约 50ms/条
   - ✅ 重传超时：≤ 5 秒

5. **可靠性要求**:
   - ✅ 丢包率 < 5% 时能成功重传
   - ✅ 最多重传 3 次
   - ✅ 超时后正确处理（放弃或重试）
