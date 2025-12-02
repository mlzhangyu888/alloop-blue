# Spec: Verification SpO2 Data

## Capability ID
`verification-spo2-data`

## Overview
提供工厂模式下算法验证血氧数据监听能力，用于产线测试和算法质量验证。

⚠️ **工厂模式限制**: 此功能仅在工厂模式下有效，需要先通过 `DeviceConfigManager.setWorkMode(WorkMode.factory)` 进入工厂模式，然后启动血氧算法验证测量（0x06 Cmd=0x12）后，设备才会上报验证血氧数据。正常模式下无法监听此数据流。

## Requirements

### REQ-1: 支持算法验证血氧数据接收
**Priority**: P1 (Should Have)

**User Story**: 作为产线测试人员，我希望在工厂模式下能接收血氧验证数据，用于算法质量检测和性能评估。

**前提条件**:
- 设备已进入工厂模式（`setWorkMode(WorkMode.factory)`）
- 已启动血氧算法验证测量（0x06 Cmd=0x12）

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getVerificationSpo2Stream(deviceId)` 监听
- 接收到 0x17 指令时，自动解析为 VerificationSpo2Data 对象
- 解析字段包括：
  - UTC 时间戳（utc）
  - 血氧饱和度（spo2）
  - 测量结果（measurementSuccess）
  - 时间同步标志（timeSync）
- 无论解析成功或失败，都必须发送 ACK 确认包（0x97）

---

### REQ-2: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的验证数据是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `VerificationSpo2Data` 类
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 正确解析 info 字段的位标志（measurementSuccess, timeSync）

---

### REQ-3: 可靠的 ACK 机制
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望无论数据解析成功或失败，都能及时向设备发送 ACK，避免设备阻塞。

**Acceptance Criteria**:
- 使用 fire-and-forget 模式发送 ACK（不等待响应）
- 即使解析失败，也必须在 finally 块中发送 ACK
- ACK 指令码为 0x97
- ACK 内容为 `[0x00]`（正常返回）

---

### REQ-4: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的验证数据，各设备数据互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 有独立的 Stream
- 使用 StreamManager 管理设备流
- 设备断开时自动清理对应的流和订阅

---

### REQ-5: 懒加载订阅
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望只在首次订阅时才创建流和注册协议处理器，节省资源。

**Acceptance Criteria**:
- 首次调用 `getVerificationSpo2Stream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取算法验证血氧数据流（工厂模式）
  ///
  /// 返回工厂模式下的血氧验证数据流，用于算法质量检测和性能评估。
  /// 仅在工厂模式的血氧算法验证测量启动后（0x06 Cmd=0x12）设备才会上报此数据。
  ///
  /// **注意**: 此功能仅供产线测试和算法验证使用，普通用户模式下不应使用。
  ///
  /// 示例:
  /// ```dart
  /// // 0. 进入工厂模式（前提条件）
  /// await device.deviceConfigManager.setWorkMode(deviceId, WorkMode.factory);
  ///
  /// // 1. 启动血氧算法验证测量（工厂模式）
  /// await device.measurementManager.startBloodOxygenVerification(deviceId);
  ///
  /// // 2. 监听验证血氧数据
  /// device.realtimeDataManager.getVerificationSpo2Stream(deviceId).listen((data) {
  ///   print('验证血氧: ${data.spo2}%');
  ///   print('测量结果: ${data.measurementSuccess ? "成功" : "失败"}');
  ///   print('时间同步: ${data.timeSync ? "已同步" : "未同步"}');
  /// });
  /// ```
  Stream<VerificationSpo2Data> getVerificationSpo2Stream(String deviceId);
}
```

### Data Model

```dart
/// 算法验证血氧数据
///
/// 对应协议: Alloop蓝牙协议02 § 7.18 算法验证血氧测量同步（0x17）
class VerificationSpo2Data {
  /// UTC 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 血氧饱和度（0-100%）
  final int spo2;

  /// 测量结果（true=成功, false=失败）
  final bool measurementSuccess;

  /// 时间同步标志（true=已同步, false=未同步）
  final bool timeSync;

  VerificationSpo2Data({
    required this.utc,
    required this.spo2,
    required this.measurementSuccess,
    required this.timeSync,
  });

  /// 从协议数据解析
  ///
  /// 协议格式:
  /// ```
  /// [0]     ID (0x17)
  /// [1:4]   UTC 时间戳（4字节，大端）
  /// [5]     血氧值
  /// [6]     info（位标志）
  /// ```
  factory VerificationSpo2Data.fromBytes(List<int> bytes) {
    if (bytes.length < 7) {
      throw ArgumentError('Invalid VerificationSpo2Data length: ${bytes.length}, expected >= 7');
    }

    final info = bytes[6];
    return VerificationSpo2Data(
      utc: ByteUtils.bytesToInt32(bytes, 1),
      spo2: bytes[5],
      measurementSuccess: (info & 0x01) == 0,
      timeSync: (info & 0x08) == 0,
    );
  }

  /// 转换为可读的时间
  DateTime get timestamp {
    const baseTimestamp = 1577836800; // 2020/1/1 0:0:0 UTC
    return DateTime.fromMillisecondsSinceEpoch((baseTimestamp + utc) * 1000, isUtc: true);
  }

  @override
  String toString() {
    return 'VerificationSpo2Data(time=${timestamp.toIso8601String()}, spo2=$spo2%, '
        'success=$measurementSuccess, timeSync=$timeSync)';
  }
}
```

## Protocol Reference

### Uplink: Verification SpO2 Data Sync (0x17)

| 位置  | 字节数 | 字段   | 说明                                                         |
|-------|--------|--------|--------------------------------------------------------------|
| 0     | 1      | ID     | 0x17                                                         |
| 1-4   | 4      | utc    | 时间戳（大端）                                               |
| 5     | 1      | spo2   | 血氧值                                                       |
| 6     | 1      | info   | bit0: 测量结果, bit3: 时间同步标志                           |

### Downlink: ACK Confirm (0x97)

| 位置 | 字节数 | 字段   | 说明                          |
|------|--------|--------|-------------------------------|
| 0    | 1      | ID     | 0x97                          |
| 1    | 1      | Status | 0x00=正常返回, 其他=接收失败  |

## Usage Scenarios

### Scenario 1: 产线血氧算法验证

```dart
// 1. 启动血氧算法验证（工厂模式）
await device.measurementManager.startBloodOxygenVerification(deviceId);

// 2. 监听验证数据
final subscription = device.realtimeDataManager
  .getVerificationSpo2Stream(deviceId)
  .listen((data) {
    // 验证血氧准确性
    if (data.measurementSuccess) {
      print('血氧: ${data.spo2}%');

      // 检查时间同步状态
      if (!data.timeSync) {
        print('警告: 设备时间未同步');
      }

      // 记录数据用于质量分析
      recordSpo2Sample(data);
    } else {
      print('测量失败');
    }
  });

// 3. 测试完成后停止
await device.measurementManager.stopMeasurement(deviceId);
await subscription.cancel();
```

### Scenario 2: 血氧算法质量评估

```dart
// 收集验证数据用于质量评估
final List<VerificationSpo2Data> samples = [];

device.realtimeDataManager.getVerificationSpo2Stream(deviceId).listen((data) {
  if (data.measurementSuccess) {
    samples.add(data);

    // 每 50 个样本分析一次
    if (samples.length >= 50) {
      final avgSpo2 = samples.map((s) => s.spo2).reduce((a, b) => a + b) / samples.length;
      final successRate = samples.where((s) => s.measurementSuccess).length / samples.length;

      print('平均血氧: ${avgSpo2.toStringAsFixed(2)}%');
      print('成功率: ${(successRate * 100).toStringAsFixed(2)}%');

      samples.clear();
    }
  }
});
```

### Scenario 3: 多设备并行测试

```dart
// 同时测试多个设备的血氧算法
final devices = [deviceId1, deviceId2, deviceId3];

for (final deviceId in devices) {
  // 启动测量
  await device.measurementManager.startBloodOxygenVerification(deviceId);

  // 监听数据
  device.realtimeDataManager.getVerificationSpo2Stream(deviceId).listen((data) {
    print('Device $deviceId: SpO2=${data.spo2}%, Success=${data.measurementSuccess}');
  });
}
```

## Testing Strategy

### Unit Tests
- `VerificationSpo2Data.fromBytes()` 正确解析完整数据（7 字节）
- `VerificationSpo2Data.fromBytes()` 对字节长度不足抛异常
- Info 字段的位标志解析正确（measurementSuccess, timeSync）
- `timestamp` getter 返回正确的 DateTime
- 边界值测试（spo2=0, spo2=100）

### Integration Tests
- 启动血氧算法验证 → 接收 0x17 数据 → VerificationSpo2Data 正确
- 接收数据后自动发送 ACK(0x97)
- 解析失败仍发送 ACK
- 设备断开后不再接收数据

### Edge Cases
- 空字节数组
- 字节长度不足（< 7）
- UTC 时间戳为 0
- 血氧值为 0
- 血氧值为 100

## Constraints

### Protocol Constraints
- ⚠️ **工厂模式限制**:
  - 验证血氧数据流（0x17）**仅在工厂模式下有效**
  - 必须先通过 `setWorkMode(WorkMode.factory)` 进入工厂模式
  - 然后启动血氧算法验证测量（0x06 Cmd=0x12）
  - 正常模式下发送工厂指令会被设备拒绝或无响应
  - 正常模式下只能监听 0x15（实时测量结果）和 0x42（实时运动记录）
- 数据上报频率：约 1-2 秒一次（具体取决于设备固件）

### Performance
- 数据上报频率较低（相比 PPG/ACC 原始数据）
- 内存占用：每条记录约 32 字节（Dart 对象）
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
