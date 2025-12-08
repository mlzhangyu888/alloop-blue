# Design: 完善历史数据同步机制

## Architecture Overview

当前 HistoryDataManager 采用双模式架构：

```
┌─────────────────────────────────────────────────────────────┐
│              历史数据同步（双模式架构）                            │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
                  ┌─────────────────┐
                  │ 数据量判断         │
                  │ (设备决定)        │
                  └─────────────────┘
                            │
                ┌───────────┴───────────┐
                ↓                       ↓
        ┌─────────────┐         ┌─────────────┐
        │  普通模式      │         │  连续模式      │
        │ (< 50 条)    │         │ (≥ 50 条)    │
        └─────────────┘         └─────────────┘
                │                       │
                ↓                       ↓
        逐条确认 (ACK)           批量传输 + 丢包检测
```

## Key Components

### 1. Stream 接口架构

三个同步方法（Measurement、Sport、Activity）都提供统一的 Stream 接口：

```dart
// 公开的 API - 返回 Stream
Stream<T> syncHistoryXxx(String deviceId) {
  final controller = StreamController<T>();

  // 调用内部实现方法
  _syncHistoryXxxInternal(
    deviceId,
    controller: controller,
  ).catchError((error) {
    if (!controller.isClosed) {
      controller.addError(error);
      controller.close();
    }
  });

  return controller.stream;
}

// 内部实现 - 处理双模式逻辑
Future<void> _syncHistoryXxxInternal(
  String deviceId, {
  required StreamController<T> controller,
}) async {
  // 1. 初始化
  final completer = Completer<void>();
  final buffer = _ContinuousSyncBuffer<T>();
  bool isContinuousMode = false;
  int dataType = 0xXX;  // 根据类型设置

  // 2. 监听连续模式切换（0x49）
  switchSubscription = protocolHandler
      .listenToCommandType(deviceId, AlloopCommand.historyContinuousModeSwitch)
      .listen((response) async {
        // 解析切换指令
        isContinuousMode = true;
        buffer.setExpectedCount(recordCnt);
        // 发送切换确认（0xC9）
      });

  // 3. 监听数据（0x40/0x41/0x47）
  dataSubscription = protocolHandler
      .listenToCommandType(deviceId, AlloopCommand.historyXxxSync)
      .listen((response) async {
        if (isContinuousMode) {
          // 连续模式：缓存数据
          buffer.add(seq, data);

          if (buffer.receivedCount == buffer.expectedCount) {
            await _handleContinuousSyncComplete(deviceId, dataType, buffer, completer);
          }
        } else {
          // 普通模式：立即添加到 Stream
          controller.add(data);
          // 发送 ACK
        }
      });

  // 4. 等待同步完成
  await completer.future;

  // 5. 连续模式：逐条添加到 Stream
  if (isContinuousMode) {
    for (final data in buffer.getAllInOrder()) {
      controller.add(data);
    }
  }

  // 6. 关闭 Stream
  controller.close();
}
```

### 2. 重传机制设计

#### 2.1 重传流程

```
┌────────────────────────────────────────────────────────────┐
│                      重传流程                                 │
└────────────────────────────────────────────────────────────┘

1. 检测丢包
   ↓
   buffer.getMissingSeqs() → [2, 5, 7]
   ↓

2. 发送重传请求（0x4B, status=0x01）
   ↓
   Content: [dataType, 0x01, 3, 0x00,0x02, 0x00,0x05, 0x00,0x07]
   ↓

3. 设备重传丢失的数据包
   ↓
   设备发送 seq=2 的数据（0x40/0x41/0x47）
   设备发送 seq=5 的数据
   设备发送 seq=7 的数据
   ↓

4. APP 接收重传数据
   ↓
   - 使用相同的数据监听器（0x40/0x41/0x47）
   - seq 由 buffer.receivedCount 分配
   - 添加到 buffer 中
   ↓

5. 重新检查丢包
   ↓
   if (buffer.isComplete()) {
     // 发送完成确认（0x4B, status=0x00）
   } else {
     // 再次发送重传请求（最多 3 次）
   }
```

#### 2.2 序列号管理

**关键决策**：重传数据不携带显式的 seq，APP 端根据接收顺序自动分配 seq。

**原因**：
1. 协议文档未定义重传数据的 seq 字段
2. 连续模式下数据格式与普通模式一致（只是不发送 ACK）
3. 使用接收计数作为 seq 简化实现

**实现**：

```dart
// 数据监听器（普通模式 + 连续模式 + 重传）
dataSubscription = protocolHandler
    .listenToCommandType(deviceId, AlloopCommand.historyXxxSync)
    .listen((response) async {
      if (isContinuousMode) {
        // 连续模式和重传都使用这个逻辑
        final data = HistoryXxx.fromBytes(
          response.content,
          seq: buffer.receivedCount,  // 自动分配 seq
        );
        buffer.add(buffer.receivedCount, data);

        // 检查是否需要处理完成/重传
        if (buffer.receivedCount == buffer.expectedCount) {
          await _handleContinuousSyncComplete(...);
        }
      } else {
        // 普通模式逻辑
      }
    });
```

#### 2.3 重传等待机制

**问题**：当前实现使用 `Future.delayed()` 等待重传数据，这是临时方案。

**改进方案**：

使用 `Completer` 和超时机制：

```dart
Future<bool> _waitForRetransmission(
  _ContinuousSyncBuffer buffer,
  int expectedNewCount,
  Duration timeout,
) async {
  final completer = Completer<bool>();
  final startCount = buffer.receivedCount;

  // 定时检查是否接收到新数据
  final timer = Timer.periodic(Duration(milliseconds: 100), (timer) {
    if (buffer.receivedCount >= startCount + expectedNewCount) {
      timer.cancel();
      completer.complete(true);
    }
  });

  // 超时处理
  Future.delayed(timeout).then((_) {
    if (!completer.isCompleted) {
      timer.cancel();
      completer.complete(false);
    }
  });

  return completer.future;
}
```

**使用**：

```dart
// 发送重传请求
await _sendContinuousSyncComplete(..., status: 0x01, missingSeqs: missing);

// 等待重传数据（超时 5 秒）
final received = await _waitForRetransmission(
  buffer,
  missing.length,
  Duration(seconds: 5),
);

if (!received) {
  log('重传超时，部分数据未接收');
}
```

### 3. 数据类型常量

为了统一三个 Auto 方法，定义数据类型常量：

```dart
class _HistoryDataType {
  static const int measurement = 0x00;  // 历史测量信息
  static const int sport = 0x01;        // 历史运动记录
  static const int activity = 0x10;     // 历史活动信息V2
}
```

## Component Interactions

### 1. 连续模式完整流程

```
User calls syncHistoryMeasurementsAuto()
    ↓
1. 注册两个监听器
   - 连续模式切换（0x49）
   - 数据同步（0x40）
    ↓
2. 设备发送切换指令（0x49）
   - recordCnt = 100
    ↓
3. APP 确认切换（0xC9）
   - buffer.setExpectedCount(100)
    ↓
4. 设备批量发送数据（0x40）
   - 不等待 ACK
   - APP 缓存到 buffer
    ↓
5. 接收完成检查
   - buffer.receivedCount == buffer.expectedCount
    ↓
6. 丢包检测
   - buffer.getMissingSeqs() → [2, 5]
    ↓
7. 发送重传请求（0x4B, status=0x01）
   - missingSeqs = [2, 5]
    ↓
8. 设备重传丢失数据（0x40）
   - 重传 seq=2
   - 重传 seq=5
    ↓
9. 重新检查完整性
   - buffer.isComplete() → true
    ↓
10. 发送完成确认（0x4B, status=0x00）
    ↓
11. 逐条添加到 Stream
    - for (data in buffer.getAllInOrder()) controller.add(data)
    ↓
12. 关闭 Stream
    - controller.close()
```

### 2. 错误处理流程

```
任何环节出错
    ↓
捕获异常
    ↓
检查 completer.isCompleted
    ↓
if (!completer.isCompleted) {
  completer.completeError(
    AlloopProtocolException('详细错误信息')
  );
}
    ↓
取消所有订阅
    ↓
清理缓存
```

## Data Flow

### 1. 普通模式数据流

```
设备 ────0x40 数据────→ APP
设备 ←────0xC0 ACK───── APP
                           → controller.add(data)  // 立即添加到 Stream
设备 ────0x40 数据────→ APP
设备 ←────0xC0 ACK───── APP
                           → controller.add(data)
...
设备 ────0x40 数据────→ APP (restAmount=0, 完成)
                           → controller.add(data)
                           → controller.close()    // 关闭 Stream
```

### 2. 连续模式数据流（无丢包）

```
设备 ────0x49 切换────→ APP (recordCnt=100)
设备 ←────0xC9 确认───── APP
设备 ────0x40 数据────→ APP (seq=0, 缓存到 buffer)
设备 ────0x40 数据────→ APP (seq=1, 缓存到 buffer)
...
设备 ────0x40 数据────→ APP (seq=99, 缓存到 buffer)
设备 ←────0x4B status=0x00─── APP (完成确认)
                           → 逐条添加到 Stream:
                           → for (data in buffer.getAllInOrder())
                           →   controller.add(data)
                           → controller.close()
```

### 3. 连续模式数据流（有丢包）

```
设备 ────0x49 切换────→ APP (recordCnt=100)
设备 ←────0xC9 确认───── APP
设备 ────0x40 seq=0──→ APP (缓存到 buffer)
设备 ────0x40 seq=1──→ APP (缓存到 buffer)
设备 ──✗─0x40 seq=2──→ APP (丢失)
设备 ────0x40 seq=3──→ APP (缓存到 buffer)
...
设备 ←────0x4B status=0x01, missing=[2]─── APP (请求重传)
设备 ────0x40 seq=2──→ APP (重传, 缓存到 buffer)
设备 ←────0x4B status=0x00─── APP (完成确认)
                           → 逐条添加到 Stream:
                           → for (data in buffer.getAllInOrder())
                           →   controller.add(data)
                           → controller.close()
```

## State Management

### Buffer 状态机

```
┌─────────────┐
│   INITIAL   │  (创建时)
└─────────────┘
       ↓ setExpectedCount(n)
┌─────────────┐
│  RECEIVING  │  (接收数据中)
└─────────────┘
       ↓ receivedCount == expectedCount
┌─────────────┐
│  CHECKING   │  (检查丢包)
└─────────────┘
       ↓ getMissingSeqs()
┌─────────────┐          ┌─────────────┐
│  COMPLETE   │  (完整)   │ RETRANSMIT  │  (需要重传)
└─────────────┘          └─────────────┘
                                ↓ 重传数据
                         ┌─────────────┐
                         │  CHECKING   │  (重新检查)
                         └─────────────┘
```

## Trade-offs and Decisions

### Decision 1: 重传数据使用原监听器 vs 新监听器

**选择**：使用原监听器

**原因**：
- ✅ 简化代码，无需管理额外监听器
- ✅ 协议未定义特殊的重传指令
- ✅ 重传数据格式与原数据一致

**缺点**：
- ⚠️ 需要在监听器中区分初次接收和重传

**缓解**：通过 `isContinuousMode` 和 `buffer.receivedCount` 自动处理

### Decision 2: seq 分配方式

**选择**：APP 端根据接收顺序分配 seq

**原因**：
- ✅ 协议数据不包含 seq 字段
- ✅ 简化设备端实现
- ✅ 灵活处理重传数据

**缺点**：
- ⚠️ 无法通过 seq 验证数据顺序

**缓解**：通过 `restAmount` 和 `buffer.expectedCount` 验证完整性

### Decision 3: 重传等待机制

**选择**：使用定时检查 + 超时机制

**原因**：
- ✅ 避免阻塞
- ✅ 支持超时处理
- ✅ 可扩展（未来可添加进度回调）

**缺点**：
- ⚠️ 定时器增加 CPU 开销

**缓解**：检查间隔设置为 100ms，影响可忽略

## Testing Strategy

### Unit Tests

1. **_ContinuousSyncBuffer 测试**：
   - 测试 `setExpectedCount()`, `add()`, `isComplete()`
   - 测试 `getMissingSeqs()` 边界情况
   - 测试 `getAllInOrder()` 排序

2. **重传逻辑测试**：
   - Mock 设备发送丢包数据
   - 验证重传请求内容
   - 验证重传后数据完整性

### Integration Tests

1. **普通模式测试**：
   - 模拟设备发送少量数据（< 50 条）
   - 验证逐条 ACK
   - 验证 Stream 逐条接收数据
   - 验证 Stream 正确关闭

2. **连续模式测试**：
   - 模拟设备发送大量数据（≥ 50 条）
   - 验证连续模式切换
   - 验证 Stream 批量接收数据
   - 验证数据顺序正确（按 seq 排序）
   - 验证 Stream 正确关闭

3. **重传测试**：
   - 模拟丢包场景（随机丢弃数据包）
   - 验证丢包检测
   - 验证重传请求
   - 验证重传数据接收
   - 验证 Stream 最终接收完整数据

## Performance Considerations

1. **内存占用**：
   - 连续模式缓存最多 200-300 条记录
   - 每条记录约 20-50 字节
   - 总内存占用 < 15KB（可接受）

2. **同步时间**：
   - 普通模式：约 100ms/条 × 50 条 = 5 秒
   - 连续模式：约 50ms/条 × 200 条 = 10 秒
   - 重传：约 2-5 秒/轮 × 3 轮 = 6-15 秒（最坏情况）

3. **重传开销**：
   - 最多重传 3 次
   - 每次最多重传 127 个数据包
   - 对于 95%+ 的丢包率场景，会放弃重传（status=0xFF）

## Security Considerations

无特殊安全考虑：
- 数据传输已由 BLE 加密保护
- 协议层已验证 BCC 校验
- 无需额外加密或签名

## Migration and Rollout

### Phase 1: 完成重传逻辑

1. 实现 `_waitForRetransmission()` 方法
2. 替换 TODO 占位符
3. 测试重传流程

### Phase 2: 实现缺失的 Auto 方法

1. 实现 `syncHistorySportsRecordsAuto()`
2. 实现 `syncHistoryActivitiesAuto()`
3. 测试三种数据类型的同步

### Phase 3: 文档和示例

1. 更新 README.md 使用示例
2. 更新 CODE_MAP.md 架构说明
3. 添加单元测试和集成测试

### Rollout Plan

- 无需版本兼容性考虑（新 API）
- 用户可选择使用普通模式或 Auto 模式
- 建议在 v1.1.0 发布此功能
