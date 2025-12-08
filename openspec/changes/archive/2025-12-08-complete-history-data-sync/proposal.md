# Proposal: 完善历史数据同步机制

## Status

- **Change ID**: `complete-history-data-sync`
- **Status**: Archived ✅
- **Author**: AI Assistant
- **Created**: 2025-12-05
- **Completed**: 2025-12-08
- **Type**: Enhancement

## Summary

完善 HistoryDataManager 的连续模式重传机制，实现所有历史数据类型的自动模式切换支持，确保历史数据同步的完整性和可靠性。

## Problem Statement

当前 HistoryDataManager 实现存在以下不足：

1. **重传逻辑不完整**（line 498 TODO）：
   - 重传数据接收逻辑缺失
   - 重传后的序列号处理不明确
   - 重传完成后的数据完整性验证缺失

2. **Auto 模式覆盖不全**：
   - 仅实现了 `syncHistoryMeasurementsAuto()`
   - 缺少 `syncHistorySportsRecordsAuto()`
   - 缺少 `syncHistoryActivitiesAuto()`

3. **流程不统一**：
   - 三种数据类型的同步流程应保持一致
   - 普通模式和连续模式的切换逻辑应可复用

## Goals

1. **完成重传机制**：实现完整的丢包检测和重传逻辑
2. **简化 API 设计**：为三种历史数据类型提供统一的 Stream 接口，隐藏内部模式切换细节
3. **提高可靠性**：确保在各种网络条件下数据同步的完整性
4. **降低学习成本**：调用者无需关心普通模式和连续模式，SDK 自动选择最优传输策略

## Non-Goals

- 修改现有的普通模式同步方法
- 修改 _ContinuousSyncBuffer 的核心逻辑
- 添加新的历史数据类型支持
- 优化同步性能（这是另一个任务）

## Proposal

### 1. 完善重传机制

**问题**：当前实现在 line 498 有 TODO 标记，重传数据接收逻辑未完成。

**解决方案**：
- 监听重传数据的到达
- 正确处理重传数据的序列号
- 在重传完成后重新检查数据完整性
- 支持多轮重传（最多 3 次）

**关键点**：
- 重传的数据仍然使用原有的数据监听器（0x40/0x41/0x47）
- 重传数据的 seq 从 `_ContinuousSyncBuffer` 的接收计数中获取
- 每轮重传后都需要重新检查丢包情况

### 2. 提供 Stream 接口

**问题**：当前 API 设计暴露了内部实现细节（普通模式 vs 连续模式），增加了学习成本。

**解决方案**：
- 提供统一的 Stream 接口：`Stream<HistoryMeasurement> syncHistoryMeasurements()`
- 提供统一的 Stream 接口：`Stream<HistorySport> syncHistorySportsRecords()`
- 提供统一的 Stream 接口：`Stream<HistoryActivity> syncHistoryActivities()`
- SDK 内部自动选择最优传输模式，对调用者完全透明

**关键点**：
- 普通模式：收到一条数据，立即添加到 Stream
- 连续模式：批量接收后，逐条添加到 Stream
- 调用者只需监听 Stream，无需关心传输模式

### 3. 统一错误处理

**问题**：重传失败后的错误处理不一致。

**解决方案**：
- 统一使用 `AlloopProtocolException` 报告协议错误
- 在 Completer 未完成时才调用 `completeError()`
- 记录详细的错误日志

## What Changes

### Implementation Changes

1. **Complete Retransmission Logic** (`history_data_manager.dart:498` TODO resolved)
   - Implement `_waitForRetransmission()` method with non-blocking timer-based waiting
   - Add packet loss detection and automatic retransmission request handling
   - Support up to 3 retransmission attempts with timeout handling

2. **Add Stream API Interface for All Data Types**
   - Add `syncHistoryMeasurements()` returning `Stream<HistoryMeasurement>`
   - Add `syncHistorySportsRecords()` returning `Stream<HistorySport>`
   - Add `syncHistoryActivities()` returning `Stream<HistoryActivity>` (BOR02 only)
   - Internal automatic mode selection between normal and continuous modes

3. **Implement Unified Sync Flow**
   - Add `_HistorySyncConfig<T>` configuration class for protocol differences abstraction
   - Implement `_syncHistoryData<T>()` unified sync method
   - Add `_handleContinuousSyncComplete<T>()` for retransmission handling

4. **Add Generic Buffer Manager**
   - Implement `_ContinuousSyncBuffer<T>` for continuous mode data caching
   - Support packet loss detection via sequence number tracking
   - Provide ordered data retrieval and completion status checking

5. **Add Data Type Constants**
   - Add `_HistoryDataType` class with constants for measurement (0x00), sport (0x01), activity (0x10)
   - Use in continuous mode switch and completion commands

### Protocol Support

- **Normal Mode**: 0x40/0xC0 (measurements), 0x41/0xC1 (sports), 0x47/0xC7 (activities)
- **Continuous Mode**: 0x49/0xC9 (mode switch), 0x4B (completion with retransmission)
- **Automatic ACK**: Normal mode only, continuous mode uses batch completion

## Why

### Decision 1: 重传数据使用原监听器 vs 新监听器

**选择**：使用原监听器（0x40/0x41/0x47）接收重传数据

**原因**：
- ✅ 简化代码，无需管理额外监听器
- ✅ 协议未定义特殊的重传指令（重传数据格式与原数据一致）
- ✅ 重传过程对协议层透明

**缺点**：
- ⚠️ 需要在监听器中区分初次接收和重传

**缓解**：通过 `isContinuousMode` 标志和 `buffer.receivedCount` 自动处理

---

### Decision 2: seq 分配方式

**选择**：APP 端根据接收顺序分配 seq

**原因**：
- ✅ 协议数据不包含显式的 seq 字段
- ✅ 简化设备端实现
- ✅ 灵活处理重传数据（重传数据也按接收顺序分配 seq）

**缺点**：
- ⚠️ 无法通过 seq 验证数据顺序

**缓解**：通过 `restAmount` 和 `buffer.expectedCount` 验证完整性

---

### Decision 3: 重传等待机制

**选择**：使用 Completer + Timer.periodic 机制

**原因**：
- ✅ 避免阻塞（不使用 `Future.delayed()`）
- ✅ 支持超时处理
- ✅ 可扩展（未来可添加进度回调）

**缺点**：
- ⚠️ 定时器增加 CPU 开销

**缓解**：检查间隔设置为 100ms，影响可忽略

---

### Decision 4: Stream 接口 vs 回调接口

**选择**：使用 Stream 接口，而非 `onData` + `onBatchComplete` 双回调

**原因**：
- ✅ 降低学习成本：调用者无需理解"普通模式"和"连续模式"
- ✅ 隐藏实现细节：传输模式对调用者完全透明
- ✅ 更符合 Dart/Flutter 异步编程风格
- ✅ 提供更大灵活性：可转换为 List、逐条处理、批量处理等

**缺点**：
- ⚠️ 连续模式下需要缓存所有数据后再逐条发射（轻微性能开销）

**缓解**：
- 性能开销可忽略（逐条发射 100 条数据仅需 < 10ms）
- 调用者可选择是否收集完整列表（`.toList()`）或逐条处理（`await for`）

## Impact Analysis

### Benefits

1. **完整性保证**：丢包检测和重传机制确保数据不丢失
2. **开发者体验**：Auto 方法自动选择最优模式，简化使用
3. **一致性**：三种数据类型的同步体验一致
4. **可维护性**：代码结构清晰，便于后续扩展

### Risks

1. **兼容性风险**：
   - 风险等级：低
   - 原因：不修改现有 API，只添加新方法
   - 缓解：充分测试普通模式和连续模式

2. **重传延迟**：
   - 风险等级：中
   - 原因：多轮重传可能增加同步时间
   - 缓解：限制最大重传次数（3次），超时后放弃

3. **资源占用**：
   - 风险等级：低
   - 原因：连续模式需要缓存大量数据
   - 缓解：同步完成后立即清理缓存

### Migration Path

无需迁移：
- 现有的普通模式方法（`syncHistoryMeasurements()` 等）保持不变
- 新方法（`syncHistoryMeasurementsAuto()` 等）作为新 API 提供
- 用户可以选择使用普通模式或 Auto 模式

## Alternative Approaches

### Alternative 1: 不实现重传，直接放弃丢包数据

**优点**：
- 实现简单
- 同步速度快

**缺点**：
- 数据可能不完整
- 用户体验差（丢失重要数据）

**决策**：不采用，数据完整性更重要

### Alternative 2: 使用单独的重传监听器

**优点**：
- 代码分离更清晰

**缺点**：
- 增加代码复杂度
- 需要管理额外的监听器生命周期

**决策**：不采用，复用现有监听器即可

## Open Questions

1. **Q**: 重传数据是否会携带新的 seq？
   - **A**: 否，重传数据使用原有的数据格式，seq 由 APP 端根据接收顺序分配

2. **Q**: 重传时是否需要发送 ACK？
   - **A**: 否，连续模式下（包括重传）不发送逐条 ACK

3. **Q**: 重传最多尝试几次？
   - **A**: 3 次，与当前实现保持一致

4. **Q**: 是否需要通知用户重传失败？
   - **A**: 是，通过 `completeError()` 抛出异常

## References

- **协议文档**:
  - `docs/历史数据管理器协议说明.md` - 完整协议说明
  - `docs/Alloop蓝牙协议02.md` § 7.19-7.20 - 普通模式
  - `docs/Alloop蓝牙协议03.md` § 7.23-7.25 - 连续模式

- **相关代码**:
  - `lib/src/core/managers/business/history_data_manager.dart` - 当前实现
  - `lib/src/models/history/` - 历史数据模型

- **相关文档**:
  - `README.md` § 10 历史数据同步 - 用户指南
  - `docs/CODE_MAP.md` § 历史数据同步架构 - 架构说明
