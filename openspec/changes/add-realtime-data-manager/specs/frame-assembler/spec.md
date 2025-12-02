# Spec: Frame Assembler

## Capability ID
`frame-assembler`

## Overview
提供通用的分帧数据重组能力，用于 PPG、ACC、Gyro、Quaternion 等大数据量流的多帧接收与完整性校验。

## Requirements

### REQ-1: 支持多帧数据重组
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望能正确重组设备分多帧发送的数据，确保数据完整性和顺序正确性。

**Acceptance Criteria**:
- 支持按序接收多帧数据（frameSeq: 0, 1, 2, ...）
- 支持乱序接收帧数据（frameSeq: 2, 0, 1）
- 自动检测所有帧是否接收完整
- 重组时按 frameSeq 顺序拼接所有帧数据
- 提供 `isComplete` 属性判断是否接收完整

---

### REQ-2: 支持超时机制
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望当部分帧丢失导致长时间未接收完整时，能自动清理资源并触发重传请求。

**Acceptance Criteria**:
- 创建 FrameAssembler 时启动超时定时器（默认 5 秒）
- 每次接收新帧时重置超时定时器
- 超时触发时调用 `onTimeout` 回调
- 提供 `dispose()` 方法取消定时器
- 超时后 FrameAssembler 应被清理

---

### REQ-3: 支持帧序校验
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望能拒绝无效的帧序号，避免数据混乱。

**Acceptance Criteria**:
- 校验 frameSeq 必须在 [0, frameTotal) 范围内
- frameSeq 超出范围时抛出 `ArgumentError` 异常
- 重复接收同一 frameSeq 时覆盖旧数据（允许重传）

---

### REQ-4: 类型安全的设计
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望 FrameAssembler 是类型安全的类，提供清晰的 API。

**Acceptance Criteria**:
- 提供 `FrameAssembler` 类
- 构造函数明确所需参数（packCount, frameTotal, timeout, onTimeout）
- 提供 `addFrame(frameSeq, frameData)` 方法添加帧数据
- 提供 `reassemble()` 方法重组完整数据
- 提供 `isComplete` getter 判断是否完整
- 提供 `dispose()` 方法清理资源

---

### REQ-5: 通用性设计
**Priority**: P0 (Must Have)

**User Story**: 作为系统架构，我希望 FrameAssembler 是通用组件，可被 PPG、ACC、Gyro、Quaternion 复用。

**Acceptance Criteria**:
- FrameAssembler 不依赖具体的数据类型（PPG、ACC 等）
- 只处理原始字节数据（List<int>）
- 不负责数据解析，只负责帧重组
- 可独立测试，不依赖其他业务组件

---

## API Design

### Public API

```dart
/// 分帧数据重组器
///
/// 用于重组设备分多帧发送的大数据包（如 PPG、ACC、Gyro、Quaternion）。
///
/// 使用方式:
/// ```dart
/// final assembler = FrameAssembler(
///   packCount: 1,
///   frameTotal: 3,
///   timeout: Duration(seconds: 5),
///   onTimeout: () {
///     print('Frame timeout');
///     // 发送 ACK 请求重传
///   },
/// );
///
/// // 接收第 0 帧
/// assembler.addFrame(0, [1, 2, 3]);
///
/// // 接收第 1 帧
/// assembler.addFrame(1, [4, 5, 6]);
///
/// // 接收第 2 帧
/// assembler.addFrame(2, [7, 8, 9]);
///
/// if (assembler.isComplete) {
///   final fullData = assembler.reassemble(); // [1, 2, 3, 4, 5, 6, 7, 8, 9]
///   assembler.dispose();
/// }
/// ```
class FrameAssembler {
  /// 数据包序号（用于标识哪个数据包）
  final int packCount;

  /// 总帧数
  final int frameTotal;

  /// 超时时长
  final Duration timeout;

  /// 超时回调
  final VoidCallback onTimeout;

  /// 已接收的帧数据（frameSeq -> frameData）
  final Map<int, List<int>> _frames = {};

  /// 超时定时器
  Timer? _timeoutTimer;

  FrameAssembler({
    required this.packCount,
    required this.frameTotal,
    required this.timeout,
    required this.onTimeout,
  }) {
    if (frameTotal <= 0) {
      throw ArgumentError('frameTotal must be > 0');
    }
    _startTimeout();
  }

  /// 添加一帧数据
  ///
  /// 参数:
  /// - frameSeq: 帧序号（0 开始）
  /// - frameData: 帧数据
  ///
  /// 抛出:
  /// - ArgumentError: 如果 frameSeq 超出范围
  void addFrame(int frameSeq, List<int> frameData) {
    if (frameSeq < 0 || frameSeq >= frameTotal) {
      throw ArgumentError('Invalid frameSeq: $frameSeq, expected [0, $frameTotal)');
    }

    _frames[frameSeq] = frameData;
    _resetTimeout();
  }

  /// 是否接收完整（所有帧都已接收）
  bool get isComplete => _frames.length == frameTotal;

  /// 重组所有帧数据
  ///
  /// 返回:
  /// - 按 frameSeq 顺序拼接的完整数据
  ///
  /// 抛出:
  /// - StateError: 如果未接收完整
  List<int> reassemble() {
    if (!isComplete) {
      throw StateError('Not all frames received: ${_frames.length}/$frameTotal');
    }

    _cancelTimeout();

    final buffer = <int>[];
    for (int i = 0; i < frameTotal; i++) {
      final frameData = _frames[i];
      if (frameData == null) {
        throw StateError('Missing frame: $i');
      }
      buffer.addAll(frameData);
    }
    return buffer;
  }

  /// 清理资源（取消超时定时器）
  void dispose() {
    _cancelTimeout();
  }

  // ========== 私有方法 ==========

  void _startTimeout() {
    _timeoutTimer = Timer(timeout, () {
      onTimeout();
    });
  }

  void _resetTimeout() {
    _timeoutTimer?.cancel();
    _startTimeout();
  }

  void _cancelTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
  }
}
```

## Design Principles

### 1. 单一职责
FrameAssembler 只负责分帧重组，不负责：
- ❌ 协议解析（由 PpgData.fromBytes() 等负责）
- ❌ ACK 发送（由 RealtimeDataManager 负责）
- ❌ 流管理（由 StreamManager 负责）

### 2. 无状态设计
每个数据包（PackCount）有独立的 FrameAssembler 实例，实例间互不影响。

### 3. 资源管理
- 创建时启动超时定时器
- 重组完成后调用 `dispose()` 取消定时器
- 超时触发后外部应清理 FrameAssembler 实例

### 4. 防御性编程
- 校验 frameSeq 范围
- 重组前校验完整性
- 超时自动触发回调

## Usage Patterns

### Pattern 1: PPG 数据重组（完整示例）

```dart
// 分帧重组器缓存（每个设备独立）
final Map<String, Map<int, FrameAssembler>> _ppgFrameAssemblers = {};

void _handlePpgFrameSync(String deviceId, List<int> content) {
  try {
    // 1. 解析帧头
    final packCount = ByteUtils.bytesToUint16(content, 0);
    final frameTotal = content[2];
    final frameSeq = content[3];
    final len = content[4];
    final frameData = content.sublist(5, 5 + len);

    // 2. 获取或创建 FrameAssembler
    final deviceAssemblers = _ppgFrameAssemblers.putIfAbsent(deviceId, () => {});
    final assembler = deviceAssemblers.putIfAbsent(
      packCount,
      () => FrameAssembler(
        packCount: packCount,
        frameTotal: frameTotal,
        timeout: Duration(seconds: 5),
        onTimeout: () {
          log('PPG frame timeout: packCount=$packCount');
          // 发送 ACK(0x01) 请求重传
          protocolHandler.sendAck(
            deviceId,
            AlloopCommand.realTimePpgDataSyncConfirm,
            content: [packCount >> 8, packCount & 0xFF, 0x01],
          );
          deviceAssemblers.remove(packCount);
        },
      ),
    );

    // 3. 添加帧数据
    assembler.addFrame(frameSeq, frameData);

    // 4. 检查是否接收完整
    if (assembler.isComplete) {
      final fullData = assembler.reassemble();
      final ppgData = PpgData.fromBytes(fullData);
      _ppgDataStreamManager.add(deviceId, ppgData);

      // 发送 ACK(0x00) = 接收完整
      protocolHandler.sendAck(
        deviceId,
        AlloopCommand.realTimePpgDataSyncConfirm,
        content: [packCount >> 8, packCount & 0xFF, 0x00],
      );

      // 清理 assembler
      assembler.dispose();
      deviceAssemblers.remove(packCount);

      log('PPG data complete: packCount=$packCount, samples=${ppgData.samples.length}');
    } else {
      log('PPG frame received: packCount=$packCount, seq=$frameSeq/$frameTotal');
    }
  } catch (e) {
    log('Failed to process PPG frame: $e');
    final packCount = ByteUtils.bytesToUint16(content, 0);
    protocolHandler.sendAck(
      deviceId,
      AlloopCommand.realTimePpgDataSyncConfirm,
      content: [packCount >> 8, packCount & 0xFF, 0x01],
    );
  }
}
```

### Pattern 2: ACC 数据重组（简化版）

```dart
// ACC 使用相同的 FrameAssembler 设计
final Map<String, Map<int, FrameAssembler>> _accFrameAssemblers = {};

void _handleAccFrameSync(String deviceId, List<int> content) {
  // 逻辑与 PPG 相同，只是数据模型不同
  // 1. 解析帧头
  // 2. 获取或创建 FrameAssembler
  // 3. 添加帧数据
  // 4. 检查完整性 → 重组 → 解析为 AccData
}
```

### Pattern 3: 设备断开清理

```dart
Future<void> clearDevice(String deviceId) async {
  // 清理 PPG assemblers
  final ppgAssemblers = _ppgFrameAssemblers.remove(deviceId);
  if (ppgAssemblers != null) {
    for (final assembler in ppgAssemblers.values) {
      assembler.dispose(); // 取消超时定时器
    }
  }

  // 清理 ACC assemblers
  final accAssemblers = _accFrameAssemblers.remove(deviceId);
  if (accAssemblers != null) {
    for (final assembler in accAssemblers.values) {
      assembler.dispose();
    }
  }

  // 清理其他 assemblers...
}
```

## Testing Strategy

### Unit Tests

#### Test 1: 正常顺序接收帧
```dart
test('should reassemble frames in order', () {
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(seconds: 5),
    onTimeout: () {},
  );

  assembler.addFrame(0, [1, 2, 3]);
  assembler.addFrame(1, [4, 5, 6]);
  assembler.addFrame(2, [7, 8, 9]);

  expect(assembler.isComplete, true);
  expect(assembler.reassemble(), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
});
```

#### Test 2: 乱序接收帧
```dart
test('should handle out-of-order frames', () {
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(seconds: 5),
    onTimeout: () {},
  );

  assembler.addFrame(2, [7, 8, 9]); // 最后一帧先到
  assembler.addFrame(0, [1, 2, 3]); // 第一帧
  assembler.addFrame(1, [4, 5, 6]); // 中间帧

  expect(assembler.isComplete, true);
  expect(assembler.reassemble(), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
});
```

#### Test 3: 重复接收同一帧（覆盖）
```dart
test('should overwrite duplicate frames', () {
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 2,
    timeout: Duration(seconds: 5),
    onTimeout: () {},
  );

  assembler.addFrame(0, [1, 2, 3]);
  assembler.addFrame(0, [4, 5, 6]); // 重复接收第 0 帧
  assembler.addFrame(1, [7, 8, 9]);

  expect(assembler.reassemble(), [4, 5, 6, 7, 8, 9]); // 第 0 帧被覆盖
});
```

#### Test 4: frameSeq 超出范围
```dart
test('should throw on invalid frameSeq', () {
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(seconds: 5),
    onTimeout: () {},
  );

  expect(() => assembler.addFrame(-1, [1, 2, 3]), throwsArgumentError);
  expect(() => assembler.addFrame(3, [1, 2, 3]), throwsArgumentError);
  expect(() => assembler.addFrame(10, [1, 2, 3]), throwsArgumentError);
});
```

#### Test 5: 重组未完成时抛异常
```dart
test('should throw when reassembling incomplete frames', () {
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(seconds: 5),
    onTimeout: () {},
  );

  assembler.addFrame(0, [1, 2, 3]);
  assembler.addFrame(1, [4, 5, 6]);
  // 缺少第 2 帧

  expect(assembler.isComplete, false);
  expect(() => assembler.reassemble(), throwsStateError);
});
```

#### Test 6: 超时触发
```dart
test('should timeout on incomplete frames', () async {
  bool timeoutCalled = false;
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(milliseconds: 100),
    onTimeout: () => timeoutCalled = true,
  );

  assembler.addFrame(0, [1, 2, 3]);
  // 只添加 1 帧，等待超时

  await Future.delayed(Duration(milliseconds: 150));
  expect(timeoutCalled, true);
});
```

#### Test 7: 超时重置
```dart
test('should reset timeout on each frame', () async {
  bool timeoutCalled = false;
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(milliseconds: 100),
    onTimeout: () => timeoutCalled = true,
  );

  assembler.addFrame(0, [1, 2, 3]);
  await Future.delayed(Duration(milliseconds: 60)); // 未超时

  assembler.addFrame(1, [4, 5, 6]); // 重置超时
  await Future.delayed(Duration(milliseconds: 60)); // 未超时

  assembler.addFrame(2, [7, 8, 9]); // 重置超时
  await Future.delayed(Duration(milliseconds: 60)); // 未超时

  expect(timeoutCalled, false); // 不应超时
  expect(assembler.isComplete, true);
});
```

#### Test 8: dispose 取消超时
```dart
test('should cancel timeout on dispose', () async {
  bool timeoutCalled = false;
  final assembler = FrameAssembler(
    packCount: 1,
    frameTotal: 3,
    timeout: Duration(milliseconds: 100),
    onTimeout: () => timeoutCalled = true,
  );

  assembler.addFrame(0, [1, 2, 3]);
  assembler.dispose(); // 立即取消超时

  await Future.delayed(Duration(milliseconds: 150));
  expect(timeoutCalled, false); // 不应触发超时
});
```

### Edge Cases
- 单帧数据（frameTotal=1）
- 空帧数据（frameData=[]）
- 超大帧数（frameTotal=100）
- frameTotal=0（应抛异常）
- 负数 frameTotal（应抛异常）

## Performance Considerations

### Memory
- 每个 FrameAssembler 实例约 100 字节（不含帧数据）
- 帧数据按需存储，只存储已接收的帧
- 超时或重组后应立即 dispose() 释放资源

### CPU
- 帧添加操作：O(1)
- 重组操作：O(n)，n 为总帧数
- 超时检查：由 Timer 异步触发，无性能开销

### Best Practices
- ✅ 重组完成后立即 dispose()
- ✅ 超时触发后立即清理 FrameAssembler 实例
- ✅ 设备断开时清理所有未完成的 assemblers
- ✅ 限制最大缓存 PackCount 数量（如最多 10 个）

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
