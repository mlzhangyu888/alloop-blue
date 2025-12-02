# Spec: Realtime Sport Records

## Capability ID
`realtime-sport-records`

## Overview
提供实时运动记录监听能力，支持运动模式下的心率、步数、活动当量等数据的实时接收与解析。

## Requirements

### REQ-1: 支持实时运动记录接收
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能监听设备在运动模式下上报的实时运动数据，以便在 UI 上实时显示运动进度。

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getSportRecordStream(deviceId)` 监听
- 接收到 0x42 指令时，自动解析为 SportRecord 对象
- 解析字段包括：
  - UTC 时间戳（utc）
  - 心率值（hr）
  - 步数（steps）
  - 活动当量（actiCount）
  - 心率置信度（confidence）
  - 心率类型（isPpgHr: PPG 心率或 ACC 心率）
- 无论解析成功或失败，都必须发送 ACK 确认包（0xC2）

---

### REQ-2: 区分 PPG 心率和 ACC 心率
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能区分心率是来自 PPG 传感器还是加速度计算法，以便在 UI 上标注数据质量。

**Acceptance Criteria**:
- 提供 `isPpgHr` 布尔字段
  - true = PPG 传感器心率（更准确）
  - false = 加速度计算法心率（精度较低）
- 解析 info 字段的 bit0

---

### REQ-3: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的运动记录是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `SportRecord` 类
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 最小字节长度校验（至少 11 字节）

---

### REQ-4: 可靠的 ACK 机制
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望无论数据解析成功或失败，都能及时向设备发送 ACK，避免设备阻塞。

**Acceptance Criteria**:
- 使用 fire-and-forget 模式发送 ACK（不等待响应）
- 即使解析失败，也必须在 finally 块中发送 ACK
- ACK 指令码为 0xC2
- ACK 内容为 `[0x00]`（正常返回）

---

### REQ-5: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的运动记录，各设备数据互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 有独立的 Stream
- 使用 StreamManager 管理设备流
- 设备断开时自动清理对应的流和订阅

---

### REQ-6: 懒加载订阅
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望只在首次订阅时才创建流和注册协议处理器，节省资源。

**Acceptance Criteria**:
- 首次调用 `getSportRecordStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取实时运动记录流
  ///
  /// 返回运动模式下设备主动上报的实时数据，包括心率、步数、活动当量等。
  /// 仅在运动模式启动后（0x06 Cmd=0x03）设备才会上报此数据。
  ///
  /// 示例:
  /// ```dart
  /// // 1. 启动运动模式
  /// await device.measurementManager.startSportMode(
  ///   deviceId,
  ///   SportType.outdoorRunning,
  ///   timeoutHours: 4.0,
  /// );
  ///
  /// // 2. 监听实时运动数据
  /// device.realtimeDataManager.getSportRecordStream(deviceId).listen((record) {
  ///   print('心率: ${record.hr} bpm');
  ///   print('步数: ${record.steps}');
  ///   print('活动当量: ${record.actiCount}');
  ///   print('心率类型: ${record.isPpgHr ? "PPG" : "ACC"}');
  /// });
  /// ```
  Stream<SportRecord> getSportRecordStream(String deviceId);
}
```

### Data Model

```dart
/// 实时运动记录
///
/// 对应协议: Alloop蓝牙协议02 § 7.21 实时运动记录同步（0x42）
class SportRecord {
  /// UTC 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 心率值（bpm）
  final int hr;

  /// 步数
  final int steps;

  /// 活动当量
  final int actiCount;

  /// 心率置信度（0-100）
  final int confidence;

  /// 心率类型
  /// - true: PPG 传感器心率（更准确）
  /// - false: 加速度计算法心率（精度较低）
  final bool isPpgHr;

  SportRecord({
    required this.utc,
    required this.hr,
    required this.steps,
    required this.actiCount,
    required this.confidence,
    required this.isPpgHr,
  });

  /// 从协议数据解析
  ///
  /// 协议格式:
  /// ```
  /// [0:3]   UTC 时间戳（4字节，大端）
  /// [4]     心率值
  /// [5]     步数
  /// [6:7]   活动当量（2字节，大端）
  /// [8]     心率置信度
  /// [9]     info（bit0: 0=PPG心率, 1=ACC心率）
  /// ```
  factory SportRecord.fromBytes(List<int> bytes) {
    if (bytes.length < 10) {
      throw ArgumentError('Invalid SportRecord length: ${bytes.length}, expected >= 10');
    }

    final info = bytes[9];
    return SportRecord(
      utc: ByteUtils.bytesToInt32(bytes, 0),
      hr: bytes[4],
      steps: bytes[5],
      actiCount: ByteUtils.bytesToUint16(bytes, 6),
      confidence: bytes[8],
      isPpgHr: (info & 0x01) == 0, // bit0=0 表示 PPG
    );
  }

  /// 转换为可读的时间
  DateTime get timestamp {
    const baseTimestamp = 1577836800; // 2020/1/1 0:0:0 UTC
    return DateTime.fromMillisecondsSinceEpoch((baseTimestamp + utc) * 1000, isUtc: true);
  }

  @override
  String toString() {
    return 'SportRecord(time=${timestamp.toIso8601String()}, hr=$hr, steps=$steps, '
        'acti=$actiCount, conf=$confidence, type=${isPpgHr ? "PPG" : "ACC"})';
  }
}
```

## Protocol Reference

### Uplink: Realtime Sport Record Sync (0x42)

| 位置  | 字节数 | 字段       | 说明                          |
|-------|--------|------------|-------------------------------|
| 0     | 1      | ID         | 0x42                          |
| 1-4   | 4      | utc        | 时间戳（大端）                |
| 5     | 1      | hr         | 心率值                        |
| 6     | 1      | steps      | 步数                          |
| 7-8   | 2      | actiCount  | 活动当量（大端）              |
| 9     | 1      | confidence | 心率置信度                    |
| 10    | 1      | info       | bit0: 0=PPG心率, 1=ACC心率    |

### Downlink: ACK Confirm (0xC2)

| 位置 | 字节数 | 字段   | 说明                          |
|------|--------|--------|-------------------------------|
| 0    | 1      | ID     | 0xC2                          |
| 1    | 1      | Status | 0x00=正常返回, 其他=接收失败  |

## Usage Scenarios

### Scenario 1: 户外跑步实时监测

```dart
// 1. 启动户外跑步模式
await device.measurementManager.startSportMode(
  deviceId,
  SportType.outdoorRunning,
  timeoutHours: 2.0,
);

// 2. 监听实时运动数据
final subscription = device.realtimeDataManager.getSportRecordStream(deviceId).listen((record) {
  // 更新 UI
  heartRateWidget.update(record.hr, record.confidence);
  stepsWidget.update(record.steps);
  activityWidget.update(record.actiCount);

  // 区分数据源
  if (!record.isPpgHr) {
    // ACC 心率精度较低，显示警告
    showLowAccuracyWarning();
  }
});

// 3. 停止运动模式时取消订阅
await device.measurementManager.stopMeasurement(deviceId);
await subscription.cancel();
```

### Scenario 2: 多设备运动监测

```dart
// 同时监测两个设备
device1.realtimeDataManager.getSportRecordStream(deviceId1).listen((record) {
  print('Device 1: HR=${record.hr}, Steps=${record.steps}');
});

device2.realtimeDataManager.getSportRecordStream(deviceId2).listen((record) {
  print('Device 2: HR=${record.hr}, Steps=${record.steps}');
});
```

## Testing Strategy

### Unit Tests
- `SportRecord.fromBytes()` 正确解析完整数据
- `SportRecord.fromBytes()` 对字节长度不足抛异常
- `isPpgHr` 字段正确解析 info bit0
- `actiCount` 大端字节序解析正确
- `timestamp` getter 返回正确的 DateTime

### Integration Tests
- 启动运动模式 → 接收 0x42 数据 → SportRecord 正确
- 接收数据后自动发送 ACK(0xC2)
- 解析失败仍发送 ACK
- 停止运动模式后不再接收数据

### Edge Cases
- 空字节数组
- 字节长度不足（< 10）
- UTC 时间戳为 0
- 心率值为 0（设备未检测到心率）

## Constraints

### Protocol Constraints
- 仅在运动模式启动后（0x06 Cmd=0x03）设备才会上报实时运动记录
- 停止测量（0x06 Cmd=0x00）会退出运动模式，停止数据上报
- 蓝牙断开后自动停止运动模式

### Performance
- 数据上报频率：约 10-15 秒一次（具体取决于设备固件）
- 内存占用：每条记录约 40 字节（Dart 对象）
- 流订阅开销：懒加载，无订阅时无开销

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
