# Spec: History Data Sync Capability

## Overview

历史数据同步能力负责从 Alloop 设备同步历史记录数据，支持三种数据类型：
- 历史测量信息（心率/血氧）
- 历史运动记录
- 历史活动信息V2（仅BOR02）

该能力支持**双模式架构**：根据数据量自动选择普通模式或连续模式。

---

## ADDED Requirements

### Requirement: History Measurements Sync Stream Interface

**ID**: HISTORY-SYNC-001

**Description**: HistoryDataManager MUST provide `syncHistoryMeasurements()` method that returns a Stream and automatically switches between normal mode and continuous mode based on the number of history records.

**API**:
```dart
Stream<HistoryMeasurement> syncHistoryMeasurements(String deviceId)
```

**Parameters**:
- `deviceId`: 设备 ID

**Return Value**:
- Returns a `Stream<HistoryMeasurement>` that emits measurement records one by one
- Stream emits data immediately in normal mode (< 50 records)
- Stream emits all data sequentially after batch reception in continuous mode (≥ 50 records)
- Stream closes automatically when sync completes
- Stream emits errors if sync fails

**Behavior**:

The method SHALL:
- Use normal mode for < 50 records: receive one by one, send ACK (0xC0) for each, emit to Stream immediately
- Use continuous mode for ≥ 50 records: batch receive, detect packet loss and retransmit (max 3 times), then emit all records to Stream sequentially
- Emit measurement records through Stream in the order they were received
- Close the Stream when sync completes successfully
- Emit error through Stream and close if sync fails

**Exceptions** (emitted through Stream):
- `BleConnectionException`: 设备未连接
- `AlloopProtocolException`: 协议错误或数据解析失败
- `TimeoutException`: 同步超时

#### Scenario: Normal Mode Sync (< 50 records)

**Given**: 设备有 30 条历史测量记录

**When**: 监听 `syncHistoryMeasurements(deviceId)` 返回的 Stream

**Then**:
- SDK 使用普通模式同步
- 设备逐条发送记录（0x40）
- SDK 每条记录发送 ACK（0xC0）
- 每条记录立即通过 Stream 发送给调用者（`controller.add(measurement)`）
- 同步完成后 Stream 自动关闭（`controller.close()`）

#### Scenario: Continuous Mode Sync (≥ 50 records)

**Given**: 设备有 100 条历史测量记录

**When**: 监听 `syncHistoryMeasurements(deviceId)` 返回的 Stream

**Then**:
- 设备发送连续模式切换指令（0x49, recordCnt=100）
- SDK 确认切换（0xC9）
- 设备批量发送 100 条记录（0x40）
- SDK 缓存所有记录到 _ContinuousSyncBuffer
- SDK 检测丢包（如果有）
- SDK 发送完成确认（0x4B, status=0x00）
- SDK 逐条通过 Stream 发送所有记录（按 seq 排序）
- Stream 自动关闭

#### Scenario: Continuous Mode with Packet Loss

**Given**: 设备有 100 条记录，传输过程中丢失了 seq=2, 5, 7 的数据包

**When**: 监听 `syncHistoryMeasurements(deviceId)` 返回的 Stream

**Then**:
- SDK 接收到 97 条记录（缺少 seq=2, 5, 7）
- SDK 检测到丢包：`buffer.getMissingSeqs() → [2, 5, 7]`
- SDK 发送重传请求（0x4B, status=0x01, missingSeqs=[2,5,7]）
- 设备重传丢失的 3 条记录（0x40）
- SDK 接收重传数据并添加到缓存
- SDK 重新检查完整性：`buffer.isComplete() → true`
- SDK 发送完成确认（0x4B, status=0x00）
- SDK 逐条通过 Stream 发送完整的 100 条记录（按 seq 排序）
- Stream 自动关闭

#### Scenario: Retransmission Timeout

**Given**: 设备有 100 条记录，丢失了 seq=2，但重传超时（5 秒内未收到）

**When**: 监听 `syncHistoryMeasurements(deviceId)` 返回的 Stream

**Then**:
- SDK 发送重传请求（0x4B, status=0x01, missingSeqs=[2]）
- SDK 等待 5 秒，未收到重传数据
- SDK 记录警告日志："重传超时，部分数据未接收"
- SDK 发送放弃确认（0x4B, status=0xFF）
- SDK 通过 Stream 发送错误（`controller.addError(AlloopProtocolException)`），包含丢失的 seq 列表
- Stream 自动关闭

---

### Requirement: History Sports Records Sync Stream Interface

**ID**: HISTORY-SYNC-002

**Description**: HistoryDataManager MUST provide `syncHistorySportsRecords()` method that returns a Stream and automatically switches between normal mode and continuous mode for history sports records.

**API**:
```dart
Stream<HistorySport> syncHistorySportsRecords(String deviceId)
```

**Parameters**:
- `deviceId`: 设备 ID

**Return Value**:
- Returns a `Stream<HistorySport>` that emits sport records one by one
- Stream emits data immediately in normal mode (< 50 records)
- Stream emits all data sequentially after batch reception in continuous mode (≥ 50 records)
- Stream closes automatically when sync completes
- Stream emits errors if sync fails

**Behavior**:

The method SHALL:
- Behave identically to `syncHistoryMeasurements()` but use protocol command 0x41 and dataType=0x01
- Use normal mode for < 50 records with ACK (0xC1)
- Use continuous mode for ≥ 50 records with packet loss detection and retransmission

**Exceptions** (emitted through Stream):
- `BleConnectionException`: 设备未连接
- `AlloopProtocolException`: 协议错误或数据解析失败
- `TimeoutException`: 同步超时

#### Scenario: Normal Mode Sports Sync

**Given**: 设备有 20 条历史运动记录

**When**: 监听 `syncHistorySportsRecords(deviceId)` 返回的 Stream

**Then**:
- SDK 使用普通模式同步
- 设备逐条发送记录（0x41）
- SDK 每条记录发送 ACK（0xC1）
- 每条记录立即通过 Stream 发送给调用者
- 同步完成后 Stream 自动关闭

#### Scenario: Continuous Mode Sports Sync

**Given**: 设备有 150 条历史运动记录

**When**: 监听 `syncHistorySportsRecords(deviceId)` 返回的 Stream

**Then**:
- 设备发送连续模式切换指令（0x49, dataType=0x01, recordCnt=150）
- SDK 确认切换（0xC9）
- 设备批量发送 150 条记录（0x41）
- SDK 缓存所有记录到 _ContinuousSyncBuffer
- SDK 检测丢包并重传（如有需要）
- SDK 逐条通过 Stream 发送所有记录（按 seq 排序）
- Stream 自动关闭

---

### Requirement: History Activities Sync Stream Interface (BOR02 Only)

**ID**: HISTORY-SYNC-003

**Description**: HistoryDataManager MUST provide `syncHistoryActivities()` method that returns a Stream and automatically switches between normal mode and continuous mode for history activities V2 (BOR02 only).

**API**:
```dart
Stream<HistoryActivity> syncHistoryActivities(String deviceId)
```

**Parameters**:
- `deviceId`: 设备 ID

**Return Value**:
- Returns a `Stream<HistoryActivity>` that emits activity records one by one
- Stream emits data immediately in normal mode (< 50 records)
- Stream emits all data sequentially after batch reception in continuous mode (≥ 50 records)
- Stream closes automatically when sync completes
- Stream emits errors if sync fails

**Constraints**: ⚠️ Only applicable to models with two temperature sensors (e.g., BOR02)

**Behavior**:

The method SHALL:
- Only work on BOR02 devices (two temperature sensors)
- Behave identically to `syncHistoryMeasurements()` but use protocol command 0x47 and dataType=0x10
- Use normal mode for < 50 records with ACK (0xC7)
- Use continuous mode for ≥ 50 records with packet loss detection and retransmission

**Exceptions** (emitted through Stream):
- `BleConnectionException`: 设备未连接
- `AlloopProtocolException`: 协议错误或数据解析失败
- `TimeoutException`: 同步超时

#### Scenario: Normal Mode Activities Sync (BOR02)

**Given**: BOR02 设备有 10 条历史活动记录

**When**: 监听 `syncHistoryActivities(deviceId)` 返回的 Stream

**Then**:
- SDK 使用普通模式同步
- 设备逐条发送记录（0x47）
- SDK 每条记录发送 ACK（0xC7）
- 每条记录立即通过 Stream 发送给调用者
- 每条记录包含 15 组温度数据（每组 2 个温度值）
- 同步完成后 Stream 自动关闭

#### Scenario: Continuous Mode Activities Sync (BOR02)

**Given**: BOR02 设备有 200 条历史活动记录

**When**: 监听 `syncHistoryActivities(deviceId)` 返回的 Stream

**Then**:
- 设备发送连续模式切换指令（0x49, dataType=0x10, recordCnt=200）
- SDK 确认切换（0xC9）
- 设备批量发送 200 条记录（0x47）
- SDK 缓存所有记录到 _ContinuousSyncBuffer
- SDK 检测丢包并重传（如有需要）
- SDK 逐条通过 Stream 发送所有记录（按 seq 排序）
- Stream 自动关闭

---

### Requirement: Retransmission Wait Mechanism

**ID**: HISTORY-SYNC-004

**Description**: HistoryDataManager MUST implement `_waitForRetransmission()` method using Completer and Timer mechanism to replace the temporary `Future.delayed()` approach. The implementation SHALL use non-blocking periodic checks to avoid blocking the main thread.

**API**:
```dart
Future<bool> _waitForRetransmission(
  _ContinuousSyncBuffer buffer,
  int expectedNewCount,
  Duration timeout,
)
```

**Behavior**:

The method SHALL:
- Use `Timer.periodic` to check buffer.receivedCount changes every 100ms
- Return true immediately if `receivedCount >= startCount + expectedNewCount`
- Return false if timeout (default 5 seconds) is reached

#### Scenario: Retransmission Success

**Given**: Buffer 初始 receivedCount=97，期望接收 3 条重传数据

**When**: 调用 `_waitForRetransmission(buffer, 3, Duration(seconds: 5))`

**Then**:
- Timer 每 100ms 检查 receivedCount
- 设备重传 3 条数据，receivedCount 增加到 100
- Timer 检测到 `100 >= 97 + 3`，立即取消定时器
- 方法返回 `true`
- 总等待时间：< 5 秒

#### Scenario: Retransmission Timeout

**Given**: Buffer 初始 receivedCount=97，期望接收 3 条重传数据，但设备未响应

**When**: 调用 `_waitForRetransmission(buffer, 3, Duration(seconds: 5))`

**Then**:
- Timer 每 100ms 检查 receivedCount
- 5 秒后 receivedCount 仍为 97
- 超时触发，取消定时器
- 方法返回 `false`

---

### Requirement: Continuous Sync Buffer

**ID**: HISTORY-SYNC-005

**Description**: HistoryDataManager MUST use generic _ContinuousSyncBuffer<T> class to manage data packet caching and packet loss detection in continuous mode. The buffer SHALL provide thread-safe operations for adding data, detecting packet loss, and retrieving ordered data.

**API**:
```dart
class _ContinuousSyncBuffer<T> {
  void setExpectedCount(int count);
  void add(int seq, T data);
  bool isComplete();
  List<int> getMissingSeqs();
  List<T> getAllInOrder();
  void clear();
}
```

**Behavior**:

The class SHALL:
- Use Map<int, T> to store data (key=seq, value=data)
- Implement `isComplete()` to check `receivedCount == expectedCount && getMissingSeqs().isEmpty`
- Implement `getMissingSeqs()` using gap detection algorithm to find missing seq numbers
- Implement `getAllInOrder()` to return all data sorted by seq

#### Scenario: Complete Data Reception

**Given**: expectedCount=100

**When**: 依次添加 seq=0~99 的数据

**Then**:
- `receivedCount == 100`
- `isComplete() → true`
- `getMissingSeqs() → []`
- `getAllInOrder()` 返回 100 条记录（按 seq 排序）

#### Scenario: Packet Loss Detection

**Given**: expectedCount=100

**When**: 添加 seq=0,1,3,4（缺少 seq=2）

**Then**:
- `receivedCount == 4`
- `isComplete() → false`
- `getMissingSeqs() → [2]`

#### Scenario: Multiple Packet Loss Detection

**Given**: expectedCount=10

**When**: 添加 seq=0,1,4,5,9（缺少 seq=2,3,6,7,8）

**Then**:
- `receivedCount == 5`
- `isComplete() → false`
- `getMissingSeqs() → [2,3,6,7,8]`

---

### Requirement: Data Type Constants

**ID**: HISTORY-SYNC-006

**Description**: HistoryDataManager MUST define _HistoryDataType constants to unify the three Auto methods and avoid magic numbers. The constants SHALL be used consistently across all sync methods to ensure protocol compliance.

**API**:
```dart
class _HistoryDataType {
  static const int measurement = 0x00;  // 历史测量信息
  static const int sport = 0x01;        // 历史运动记录
  static const int activity = 0x10;     // 历史活动信息V2
}
```

**Behavior**:

The constants SHALL:
- Be used in all three Auto methods instead of magic numbers
- Represent the correct data type values from the Alloop protocol (0x00, 0x01, 0x10)
- Improve code readability and maintainability

#### Scenario: Use Data Type Constants

**Given**: 实现 `syncHistoryMeasurementsAuto()` 方法

**When**: 发送连续模式切换确认（0xC9）

**Then**:
- 使用 `_HistoryDataType.measurement` 代替魔法数字 `0x00`
- 代码可读性提升
- 避免硬编码错误

---

## Performance Requirements

| 指标 | 要求 |
|------|------|
| 普通模式同步速度 | ≤ 100ms/条 |
| 连续模式同步速度 | ≤ 50ms/条 |
| 重传超时时间 | ≤ 5 秒/轮 |
| 最大重传次数 | 3 次 |
| 内存占用 | < 15KB（200-300 条记录） |
| 丢包检测准确率 | 100% |

---

## Testing Requirements

### Unit Tests

- `_ContinuousSyncBuffer` 测试（覆盖率 100%）
- 重传逻辑测试
- 数据解析测试

### Integration Tests

- 普通模式完整流程测试
- 连续模式完整流程测试
- 丢包重传测试

---

## Documentation Requirements

- README.md § 10 历史数据同步 - 使用示例
- CODE_MAP.md - 架构说明
- QUICK_REFERENCE.md - 指令速查表 + FAQ
- 内联代码注释（DartDoc）
