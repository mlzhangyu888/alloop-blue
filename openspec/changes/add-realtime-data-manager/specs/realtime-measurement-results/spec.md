# Spec: Realtime Measurement Results

## Capability ID
`realtime-measurement-results`

## Overview
提供实时测量结果监听能力，支持心率和血氧点测结果的实时接收与解析。

## Requirements

### REQ-1: 支持心率测量结果接收
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能监听设备上报的实时心率测量结果，以便在 UI 上实时显示心率值和相关指标。

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getMeasurementResultStream(deviceId)` 监听
- 接收到 0x15 指令（type=0x00）时，自动解析为 MeasurementResult 对象
- 解析字段包括：
  - 心率值（hr）
  - 活动类型（item2p5）
  - 测量结果状态（measurementSuccess）
  - 信号来源（isGreenLight: 绿光/红外）
  - 时间同步标志（timeSync）
  - 置信度（confidence）
  - HRV 相关指标（hrvVlf, hrvLf, hrvHf, hrvRr1, hrvRr2）
  - 8Hz 心率数据（hz8Hr, hz8HrConf, hz8AccHr）
- 无论解析成功或失败，都必须发送 ACK 确认包（0x95）

---

### REQ-2: 支持血氧测量结果接收
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能监听设备上报的实时血氧测量结果，以便在 UI 上实时显示血氧饱和度和相关指标。

**Acceptance Criteria**:
- 同样通过 `getMeasurementResultStream()` 监听
- 接收到 0x15 指令（type=0x01）时，自动解析为 MeasurementResult 对象
- 解析字段包括：
  - 红外交流分量（acIr）
  - 红外 AC/DC 比值（piIr）
  - 红光交流分量（acRl）
  - 红光 AC/DC 比值（piRl）
  - 血氧饱和度（spo2）
  - 测量结果状态（spo2MeasurementSuccess）
- 发送 ACK 确认包（0x95）

---

### REQ-3: 支持工厂验证测量结果
**Priority**: P1 (Should Have)

**User Story**: 作为产线测试人员，我希望能接收工厂模式下的测量结果，用于算法验证和质量检测。

**Acceptance Criteria**:
- 支持工厂模式心率结果（type=0x10）
- 支持工厂模式血氧结果（type=0x11）
- 数据格式与普通测量相同
- 发送 ACK 确认包（0x95）

---

### REQ-4: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的测量结果是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `MeasurementResult` 类
- 根据 type 字段区分心率和血氧
- 心率特有字段（hr, hrvVlf 等）仅在 type=0x00/0x10 时有值
- 血氧特有字段（spo2, acIr 等）仅在 type=0x01/0x11 时有值
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常

---

### REQ-5: 可靠的 ACK 机制
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望无论数据解析成功或失败，都能及时向设备发送 ACK，避免设备阻塞。

**Acceptance Criteria**:
- 使用 fire-and-forget 模式发送 ACK（不等待响应）
- 即使解析失败，也必须在 finally 块中发送 ACK
- ACK 指令码为 0x95
- ACK 内容为 `[0x00]`（正常返回）

---

### REQ-6: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的测量结果，各设备数据互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 有独立的 Stream
- 使用 StreamManager 管理设备流
- 设备断开时自动清理对应的流和订阅

---

### REQ-7: 懒加载订阅
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望只在首次订阅时才创建流和注册协议处理器，节省资源。

**Acceptance Criteria**:
- 首次调用 `getMeasurementResultStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取实时测量结果流（心率/血氧）
  ///
  /// 返回包含心率或血氧测量结果的流。设备会根据当前测量模式主动上报数据：
  /// - 心率点测模式（0x06 Cmd=0x01）→ type=0x00
  /// - 血氧点测模式（0x06 Cmd=0x02）→ type=0x01
  /// - 工厂验证模式（0x06 Cmd=0x11/0x12）→ type=0x10/0x11
  ///
  /// 示例:
  /// ```dart
  /// device.realtimeDataManager.getMeasurementResultStream(deviceId).listen((result) {
  ///   if (result.type == 0x00) {
  ///     print('心率: ${result.hr} bpm, 置信度: ${result.confidence}');
  ///   } else if (result.type == 0x01) {
  ///     print('血氧: ${result.spo2}%');
  ///   }
  /// });
  /// ```
  Stream<MeasurementResult> getMeasurementResultStream(String deviceId);
}
```

### Data Model

```dart
/// 实时测量结果
///
/// 对应协议: Alloop蓝牙协议02 § 7.16 实时测量结果同步（0x15）
class MeasurementResult {
  /// 测量结果类型
  /// - 0x00: 心率测量
  /// - 0x01: 血氧测量
  /// - 0x10: 心率算法验证（工厂模式）
  /// - 0x11: 血氧算法验证（工厂模式）
  final int type;

  // ========== 心率字段（type=0x00 or 0x10）==========
  /// 心率值（30-199 bpm）
  final int? hr;

  /// 每2.5分钟活动类型
  final int? item2p5;

  /// 测量结果（true=成功, false=失败）
  final bool? measurementSuccess;

  /// 信号来源（true=绿光, false=红光红外）
  final bool? isGreenLight;

  /// 时间同步标志（true=已同步, false=未同步）
  final bool? timeSync;

  /// 心率置信度（0-15）
  final int? confidence;

  /// HRV 极低频分量（float32）
  final double? hrvVlf;

  /// HRV 低频分量（float32）
  final double? hrvLf;

  /// HRV 高频分量（float32）
  final double? hrvHf;

  /// HRV RR间期1（float32）
  final double? hrvRr1;

  /// HRV RR间期2（float32）
  final double? hrvRr2;

  /// 8Hz 心率置信度
  final int? hz8HrConf;

  /// 8Hz 心率值
  final int? hz8Hr;

  /// 8Hz 加速度辅助心率
  final int? hz8AccHr;

  // ========== 血氧字段（type=0x01 or 0x11）==========
  /// 红外交流分量
  final int? acIr;

  /// 红外 AC/DC
  final int? piIr;

  /// 红光交流分量
  final int? acRl;

  /// 红光 AC/DC
  final int? piRl;

  /// 血氧饱和度（0-100%）
  final int? spo2;

  /// 血氧测量结果（true=成功, false=失败）
  final bool? spo2MeasurementSuccess;

  MeasurementResult({
    required this.type,
    // Heart rate fields
    this.hr,
    this.item2p5,
    this.measurementSuccess,
    this.isGreenLight,
    this.timeSync,
    this.confidence,
    this.hrvVlf,
    this.hrvLf,
    this.hrvHf,
    this.hrvRr1,
    this.hrvRr2,
    this.hz8HrConf,
    this.hz8Hr,
    this.hz8AccHr,
    // SpO2 fields
    this.acIr,
    this.piIr,
    this.acRl,
    this.piRl,
    this.spo2,
    this.spo2MeasurementSuccess,
  });

  /// 从协议数据解析
  ///
  /// 协议格式见: Alloop蓝牙协议02 § 7.16
  factory MeasurementResult.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Empty bytes for MeasurementResult');
    }

    final type = bytes[0];

    if (type == 0x00 || type == 0x10) {
      // Heart Rate
      if (bytes.length < 28) {
        throw ArgumentError('Invalid heart rate data length: ${bytes.length}');
      }

      final info = bytes[3];
      return MeasurementResult(
        type: type,
        hr: bytes[1],
        item2p5: bytes[2],
        measurementSuccess: (info & 0x01) == 0,
        isGreenLight: (info & 0x02) == 0,
        timeSync: (info & 0x08) == 0,
        confidence: (info >> 4) & 0x0F,
        hrvVlf: ByteUtils.bytesToFloat32(bytes, 4),
        hrvLf: ByteUtils.bytesToFloat32(bytes, 8),
        hrvHf: ByteUtils.bytesToFloat32(bytes, 12),
        hrvRr1: ByteUtils.bytesToFloat32(bytes, 16),
        hrvRr2: ByteUtils.bytesToFloat32(bytes, 20),
        hz8HrConf: bytes[24],
        hz8Hr: bytes[25],
        hz8AccHr: bytes[26],
      );
    } else if (type == 0x01 || type == 0x11) {
      // SpO2
      if (bytes.length < 16) {
        throw ArgumentError('Invalid SpO2 data length: ${bytes.length}');
      }

      final info = bytes[14];
      return MeasurementResult(
        type: type,
        acIr: ByteUtils.bytesToInt32(bytes, 1),
        piIr: ByteUtils.bytesToUint16(bytes, 5),
        acRl: ByteUtils.bytesToInt32(bytes, 7),
        piRl: ByteUtils.bytesToUint16(bytes, 11),
        spo2: bytes[13],
        spo2MeasurementSuccess: (info & 0x01) == 0,
      );
    } else {
      throw ArgumentError('Unknown measurement type: 0x${type.toRadixString(16)}');
    }
  }

  /// 是否为心率测量
  bool get isHeartRate => type == 0x00 || type == 0x10;

  /// 是否为血氧测量
  bool get isSpO2 => type == 0x01 || type == 0x11;

  /// 是否为工厂验证模式
  bool get isFactoryMode => type == 0x10 || type == 0x11;

  @override
  String toString() {
    if (isHeartRate) {
      return 'MeasurementResult(type=HR, hr=$hr, conf=$confidence, success=$measurementSuccess)';
    } else {
      return 'MeasurementResult(type=SpO2, spo2=$spo2, success=$spo2MeasurementSuccess)';
    }
  }
}
```

## Protocol Reference

### Uplink: Realtime Measurement Result Sync (0x15)

| 位置 | 字节数 | 字段 | 说明 |
|------|--------|------|------|
| 0    | 1      | ID   | 0x15 |
| 1    | 1      | type | 0x00=HR, 0x01=SpO2, 0x10=HR验证, 0x11=SpO2验证 |
| ...  | ...    | data | 根据 type 不同，数据格式不同（见协议02 § 7.16） |

### Downlink: ACK Confirm (0x95)

| 位置 | 字节数 | 字段   | 说明 |
|------|--------|--------|------|
| 0    | 1      | ID     | 0x95 |
| 1    | 1      | Status | 0x00=正常返回, 其他=接收失败 |

## Testing Strategy

### Unit Tests
- `MeasurementResult.fromBytes()` 正确解析心率数据
- `MeasurementResult.fromBytes()` 正确解析血氧数据
- `MeasurementResult.fromBytes()` 正确解析工厂验证数据
- `MeasurementResult.fromBytes()` 对无效数据抛异常
- Info 字段的位标志解析正确（measurementSuccess, isGreenLight, timeSync, confidence）
- HRV 浮点数解析正确（小端字节序）

### Integration Tests
- 启动心率测量 → 接收 0x15(type=0x00) → 数据正确
- 启动血氧测量 → 接收 0x15(type=0x01) → 数据正确
- 接收数据后自动发送 ACK(0x95)
- 解析失败仍发送 ACK

### Edge Cases
- 空字节数组
- 字节长度不足
- 未知 type 值
- 浮点数特殊值（NaN, Infinity）

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
