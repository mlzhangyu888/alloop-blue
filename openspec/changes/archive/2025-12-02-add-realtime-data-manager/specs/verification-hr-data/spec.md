# Spec: Verification HR Data

## Capability ID
`verification-hr-data`

## Overview
提供工厂模式下算法验证心率数据监听能力，用于产线测试和算法质量验证。

⚠️ **工厂模式限制**: 此功能仅在工厂模式下有效，需要先通过 `DeviceConfigManager.setWorkMode(WorkMode.factory)` 进入工厂模式，然后启动心率算法验证测量（0x06 Cmd=0x11）后，设备才会上报验证心率数据。正常模式下无法监听此数据流。

## Requirements

### REQ-1: 支持算法验证心率数据接收
**Priority**: P1 (Should Have)

**User Story**: 作为产线测试人员，我希望在工厂模式下能接收心率验证数据，用于算法质量检测和性能评估。

**前提条件**:
- 设备已进入工厂模式（`setWorkMode(WorkMode.factory)`）
- 已启动心率算法验证测量（0x06 Cmd=0x11）

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getVerificationHrStream(deviceId)` 监听
- 接收到 0x16 指令时，自动解析为 VerificationHrData 对象
- 解析字段包括：
  - UTC 时间戳（utc）
  - 心率值（hr）
  - 心率变异性（hrv）
  - 呼吸率（respRate）
  - 加速度当量（actiCount）
  - 活动类型（item2p5）
  - 测量信息（info: 成功/失败、信号源、置信度）
  - 活动类型（movClass）
  - Debug note 信息（可选，仅当 debugInfo=1 时）
- 无论解析成功或失败，都必须发送 ACK 确认包（0x96）

---

### REQ-2: 支持 Debug Note 信息解析
**Priority**: P1 (Should Have)

**User Story**: 作为算法工程师，我希望能获取 debug note 信息，用于算法调试和问题诊断。

**Acceptance Criteria**:
- 当设备配置 debugInfo=1 时，数据包包含 20 字节的 note 信息
- 提供 `note` 字段（List<int>），长度 20 字节
- 提供 `hasDebugNote` 布尔字段，指示是否包含 debug 信息
- 解析时自动检测数据长度：
  - 14 字节 = 无 debug note
  - 34 字节 = 有 debug note

---

### REQ-3: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的验证数据是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `VerificationHrData` 类
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 正确解析 info 字段的位标志（measurementSuccess, isGreenLight, confidence）

---

### REQ-4: 可靠的 ACK 机制
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望无论数据解析成功或失败，都能及时向设备发送 ACK，避免设备阻塞。

**Acceptance Criteria**:
- 使用 fire-and-forget 模式发送 ACK（不等待响应）
- 即使解析失败，也必须在 finally 块中发送 ACK
- ACK 指令码为 0x96
- ACK 内容为 `[0x00]`（正常返回）

---

### REQ-5: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的验证数据，各设备数据互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 有独立的 Stream
- 使用 StreamManager 管理设备流
- 设备断开时自动清理对应的流和订阅

---

### REQ-6: 懒加载订阅
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望只在首次订阅时才创建流和注册协议处理器，节省资源。

**Acceptance Criteria**:
- 首次调用 `getVerificationHrStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取算法验证心率数据流（工厂模式）
  ///
  /// 返回工厂模式下的心率验证数据流，用于算法质量检测和性能评估。
  /// 仅在工厂模式的心率算法验证测量启动后（0x06 Cmd=0x11）设备才会上报此数据。
  ///
  /// **注意**: 此功能仅供产线测试和算法验证使用，普通用户模式下不应使用。
  ///
  /// 示例:
  /// ```dart
  /// // 0. 进入工厂模式（前提条件）
  /// await device.deviceConfigManager.setWorkMode(deviceId, WorkMode.factory);
  ///
  /// // 1. 启动心率算法验证测量（工厂模式）
  /// await device.measurementManager.startHeartRateVerification(deviceId);
  ///
  /// // 2. 监听验证心率数据
  /// device.realtimeDataManager.getVerificationHrStream(deviceId).listen((data) {
  ///   print('验证心率: ${data.hr} bpm');
  ///   print('HRV: ${data.hrv}');
  ///   print('呼吸率: ${data.respRate}');
  ///   print('置信度: ${data.confidence}');
  ///   if (data.hasDebugNote) {
  ///     print('Debug Note: ${data.note}');
  ///   }
  /// });
  /// ```
  Stream<VerificationHrData> getVerificationHrStream(String deviceId);
}
```

### Data Model

```dart
/// 算法验证心率数据
///
/// 对应协议: Alloop蓝牙协议02 § 7.17 算法验证心率测量同步（0x16）
class VerificationHrData {
  /// UTC 时间戳（基于 2020/1/1 0:0:0）
  final int utc;

  /// 心率值（bpm）
  final int hr;

  /// 心率变异性
  final int hrv;

  /// 呼吸率
  final int respRate;

  /// 加速度当量
  final int actiCount;

  /// 每2.5分钟活动类型
  final int item2p5;

  /// 测量结果（true=成功, false=失败）
  final bool measurementSuccess;

  /// 信号来源（true=绿光, false=红光红外）
  final bool isGreenLight;

  /// 置信度（0-15）
  final int confidence;

  /// 活动类型
  final int movClass;

  /// Debug note 信息（20 字节）
  ///
  /// 仅当设备配置 debugInfo=1 时有值
  final List<int>? note;

  VerificationHrData({
    required this.utc,
    required this.hr,
    required this.hrv,
    required this.respRate,
    required this.actiCount,
    required this.item2p5,
    required this.measurementSuccess,
    required this.isGreenLight,
    required this.confidence,
    required this.movClass,
    this.note,
  });

  /// 是否包含 debug note 信息
  bool get hasDebugNote => note != null;

  /// 从协议数据解析
  ///
  /// 协议格式:
  /// ```
  /// [0]     ID (0x16)
  /// [1:4]   UTC 时间戳（4字节，大端）
  /// [5]     心率值
  /// [6:7]   心率变异性（2字节，大端）
  /// [8]     呼吸率
  /// [9:10]  加速度当量（2字节，大端）
  /// [11]    每2.5分钟活动类型
  /// [12]    info（位标志）
  /// [13]    活动类型
  /// [14:33] note 信息（20字节，可选）
  /// ```
  factory VerificationHrData.fromBytes(List<int> bytes) {
    // 最小长度：14 字节（无 debug note）
    // 完整长度：34 字节（有 debug note）
    if (bytes.length < 14) {
      throw ArgumentError('Invalid VerificationHrData length: ${bytes.length}, expected >= 14');
    }

    final info = bytes[12];
    final hasNote = bytes.length >= 34;

    return VerificationHrData(
      utc: ByteUtils.bytesToInt32(bytes, 1),
      hr: bytes[5],
      hrv: ByteUtils.bytesToUint16(bytes, 6),
      respRate: bytes[8],
      actiCount: ByteUtils.bytesToUint16(bytes, 9),
      item2p5: bytes[11],
      measurementSuccess: (info & 0x01) == 0,
      isGreenLight: (info & 0x02) == 0,
      confidence: (info >> 4) & 0x0F,
      movClass: bytes[13],
      note: hasNote ? bytes.sublist(14, 34) : null,
    );
  }

  /// 转换为可读的时间
  DateTime get timestamp {
    const baseTimestamp = 1577836800; // 2020/1/1 0:0:0 UTC
    return DateTime.fromMillisecondsSinceEpoch((baseTimestamp + utc) * 1000, isUtc: true);
  }

  @override
  String toString() {
    return 'VerificationHrData(time=${timestamp.toIso8601String()}, hr=$hr, hrv=$hrv, '
        'respRate=$respRate, acti=$actiCount, conf=$confidence, '
        'success=$measurementSuccess, hasNote=$hasDebugNote)';
  }
}
```

## Protocol Reference

### Uplink: Verification HR Data Sync (0x16)

| 位置  | 字节数 | 字段       | 说明                                                      |
|-------|--------|------------|-----------------------------------------------------------|
| 0     | 1      | ID         | 0x16                                                      |
| 1-4   | 4      | utc        | 时间戳（大端）                                            |
| 5     | 1      | hr         | 心率值                                                    |
| 6-7   | 2      | hrv        | 心率变异性（大端）                                        |
| 8     | 1      | respRate   | 呼吸率                                                    |
| 9-10  | 2      | actiCount  | 加速度当量（大端）                                        |
| 11    | 1      | item2p5    | 每2.5分钟活动类型                                         |
| 12    | 1      | info       | bit0: 测量结果, bit1: 信号源, bit4-7: 置信度              |
| 13    | 1      | movClass   | 活动类型                                                  |
| 14-33 | 20     | note       | Debug note 信息（可选，仅当 debugInfo=1）                 |

### Downlink: ACK Confirm (0x96)

| 位置 | 字节数 | 字段   | 说明                          |
|------|--------|--------|-------------------------------|
| 0    | 1      | ID     | 0x96                          |
| 1    | 1      | Status | 0x00=正常返回, 其他=接收失败  |

## Usage Scenarios

### Scenario 1: 产线心率算法验证

```dart
// 1. 启动心率算法验证（工厂模式）
await device.measurementManager.startHeartRateVerification(deviceId);

// 2. 监听验证数据
final subscription = device.realtimeDataManager
  .getVerificationHrStream(deviceId)
  .listen((data) {
    // 验证心率准确性
    if (data.measurementSuccess) {
      print('心率: ${data.hr} bpm, 置信度: ${data.confidence}');

      // 分析 HRV
      print('HRV: ${data.hrv}');

      // 分析信号源
      print('信号源: ${data.isGreenLight ? "绿光" : "红外"}');

      // Debug 信息（如果有）
      if (data.hasDebugNote) {
        analyzeDebugNote(data.note!);
      }
    } else {
      print('测量失败');
    }
  });

// 3. 测试完成后停止
await device.measurementManager.stopMeasurement(deviceId);
await subscription.cancel();
```

### Scenario 2: 算法质量评估

```dart
// 收集验证数据用于质量评估
final List<VerificationHrData> samples = [];

device.realtimeDataManager.getVerificationHrStream(deviceId).listen((data) {
  samples.add(data);

  // 每 100 个样本分析一次
  if (samples.length >= 100) {
    final avgHr = samples.map((s) => s.hr).reduce((a, b) => a + b) / samples.length;
    final avgConf = samples.map((s) => s.confidence).reduce((a, b) => a + b) / samples.length;

    print('平均心率: $avgHr bpm');
    print('平均置信度: $avgConf');

    samples.clear();
  }
});
```

## Testing Strategy

### Unit Tests
- `VerificationHrData.fromBytes()` 正确解析无 note 数据（14 字节）
- `VerificationHrData.fromBytes()` 正确解析有 note 数据（34 字节）
- `VerificationHrData.fromBytes()` 对字节长度不足抛异常
- Info 字段的位标志解析正确（measurementSuccess, isGreenLight, confidence）
- `hasDebugNote` getter 正确返回
- `timestamp` getter 返回正确的 DateTime

### Integration Tests
- 启动心率算法验证 → 接收 0x16 数据 → VerificationHrData 正确
- 接收数据后自动发送 ACK(0x96)
- 解析失败仍发送 ACK
- 设备断开后不再接收数据

### Edge Cases
- 空字节数组
- 字节长度不足（< 14）
- 字节长度介于 14-34 之间（不完整 note）
- UTC 时间戳为 0
- 心率值为 0

## Constraints

### Protocol Constraints
- ⚠️ **工厂模式限制**:
  - 验证心率数据流（0x16）**仅在工厂模式下有效**
  - 必须先通过 `setWorkMode(WorkMode.factory)` 进入工厂模式
  - 然后启动心率算法验证测量（0x06 Cmd=0x11）
  - 正常模式下发送工厂指令会被设备拒绝或无响应
  - 正常模式下只能监听 0x15（实时测量结果）和 0x42（实时运动记录）
- Debug note 信息仅在设备配置 debugInfo=1 时包含
- 数据上报频率：约 1-2 秒一次（具体取决于设备固件）

### Performance
- 数据上报频率较低（相比 PPG/ACC 原始数据）
- 内存占用：每条记录约 60 字节（Dart 对象）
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
