# Spec: Realtime ACC Data

## Capability ID
`realtime-acc-data`

## Overview
提供实时加速度（Accelerometer）原始数据监听能力，支持工厂模式下的 ACC 数据分帧接收与重组。

⚠️ **工厂模式限制**: 此功能仅在工厂模式下有效，需要先通过 `DeviceConfigManager.setWorkMode(WorkMode.factory)` 进入工厂模式，然后启动工厂验证测量（0x06 Cmd=0x11/0x12）后，设备才会上报 ACC 原始数据。正常模式下无法监听此数据流。

## Requirements

### REQ-1: 支持分帧 ACC 数据接收与重组
**Priority**: P1 (Should Have)

**User Story**: 作为产线测试人员，我希望在工厂模式下能接收设备上报的加速度原始数据，用于算法验证和运动识别测试。

**前提条件**:
- 设备已进入工厂模式（`setWorkMode(WorkMode.factory)`）
- 已启动工厂验证测量（0x06 Cmd=0x11 心率验证 或 Cmd=0x12 血氧验证）

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getAccDataStream(deviceId)` 监听
- 接收到 0x13 指令时，自动处理分帧逻辑
- 使用 FrameAssembler 重组多帧数据
- 重组完成后解析为 AccData 对象
- 解析字段包括：
  - PackCount（数据包序号）
  - ACC 样本列表（accelX, accelY, accelZ）
  - 时间戳序号（captureTime）
- 接收完整后发送 ACK(0x93, 0x00)
- 接收错误时发送 ACK(0x93, 0x01) 请求重传

---

### REQ-2: 正确解析协议表格中的重复组
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望能正确理解协议文档中的 `[6]:[10]` 标记，避免解析错误。

**Acceptance Criteria**:
- 理解重复组的含义：`[6]:[10]` 表示位置 6-10 是一个完整的 ACC 样本（3个轴，每个2字节）
- 计算重复组数量：`(totalBytes - fixedHeaderBytes - fixedTailBytes) / sampleBytes`
- 循环解析每个 ACC 样本
- 固定尾部元数据（captureTime）只出现一次，不重复

---

### REQ-3: 分帧超时处理
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望在分帧数据超时后能自动清理资源，避免内存泄漏。

**Acceptance Criteria**:
- FrameAssembler 创建时启动 5 秒超时定时器
- 每次接收新帧时重置定时器
- 超时触发时：
  - 记录日志：`ACC frame timeout: packCount=X, received=Y/Z`
  - 发送 ACK(0x93, 0x01) 请求重传
  - 清理未完成的 FrameAssembler

---

### REQ-4: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的 ACC 数据是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `AccData` 类（包含完整数据包）
- 提供 `AccSample` 类（单个 ACC 样本）
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 校验 ACC 样本数量是否完整（dataBytes 必须是 6 的倍数）
- 正确解析有符号 Int16（accelX/Y/Z）

---

### REQ-5: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的 ACC 数据，各设备数据互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 有独立的 Stream
- 每个 deviceId 有独立的 FrameAssembler 缓存（Map<int, FrameAssembler>）
- 使用 StreamManager 管理设备流
- 设备断开时自动清理对应的流、订阅和 FrameAssembler

---

### REQ-6: 懒加载订阅
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望只在首次订阅时才创建流和注册协议处理器，节省资源。

**Acceptance Criteria**:
- 首次调用 `getAccDataStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取实时加速度数据流（工厂模式）
  ///
  /// 返回加速度原始数据流，用于算法验证和运动识别测试。
  /// 仅在工厂模式的算法验证测量启动后（0x06 Cmd=0x11/0x12）设备才会上报此数据。
  ///
  /// **注意**: ACC 数据量大，会分多帧发送，SDK 会自动重组。
  ///
  /// 示例:
  /// ```dart
  /// // 0. 进入工厂模式（前提条件）
  /// await device.deviceConfigManager.setWorkMode(deviceId, WorkMode.factory);
  ///
  /// // 1. 启动心率算法验证测量（工厂模式）
  /// await device.measurementManager.startHeartRateVerification(deviceId);
  ///
  /// // 2. 监听实时 ACC 数据
  /// device.realtimeDataManager.getAccDataStream(deviceId).listen((accData) {
  ///   print('ACC samples: ${accData.samples.length}');
  ///   for (final sample in accData.samples) {
  ///     print('  X: ${sample.accelX}, Y: ${sample.accelY}, Z: ${sample.accelZ}');
  ///   }
  ///   print('Capture Time: ${accData.captureTime}');
  /// });
  /// ```
  Stream<AccData> getAccDataStream(String deviceId);
}
```

### Data Model

```dart
/// ACC 单个样本
class AccSample {
  /// X轴加速度（有符号）
  final int accelX;

  /// Y轴加速度（有符号）
  final int accelY;

  /// Z轴加速度（有符号）
  final int accelZ;

  AccSample({
    required this.accelX,
    required this.accelY,
    required this.accelZ,
  });

  @override
  String toString() => 'AccSample(X=$accelX, Y=$accelY, Z=$accelZ)';
}

/// 实时加速度数据
///
/// 对应协议: Alloop蓝牙协议02 § 7.13 实时ACC数据同步（0x13）
class AccData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// ACC 样本列表
  ///
  /// 每个样本包含 3 个轴的原始数据（各 2 字节，16 位有符号整数）
  /// 采样频率通常为 25Hz 或 100Hz（取决于测量模式）
  final List<AccSample> samples;

  /// 时间戳序号
  final int captureTime;

  AccData({
    required this.packCount,
    required this.samples,
    required this.captureTime,
  });

  /// 从重组后的完整数据解析
  ///
  /// 协议格式（重组后）:
  /// ```
  /// [0:1]   PackCount（2字节，大端）
  /// [2]     FrameTotal
  /// [3]     FrameSeq
  /// [4]     Len
  /// [5:...]   重复的 ACC 样本:
  ///           [0:1]   Accel_X（2字节，有符号，大端）
  ///           [2:3]   Accel_Y（2字节，有符号，大端）
  ///           [4:5]   Accel_Z（2字节，有符号，大端）
  ///           ... 重复 N 次
  /// [尾部]  固定元数据（不重复）:
  ///         [0:2]   Capture_Time（3字节）
  /// ```
  factory AccData.fromBytes(List<int> bytes) {
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3;   // Capture_Time(3)
    const sampleBytes = 6;      // 3 axes * 2 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError('Invalid ACC data length: ${bytes.length}');
    }

    final packCount = ByteUtils.bytesToUint16(bytes, 0);
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    // 校验 ACC 样本数量必须完整
    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid ACC data length: $dataBytes bytes is not a multiple of $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <AccSample>[];

    // 解析重复的 ACC 样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;
      samples.add(AccSample(
        accelX: ByteUtils.bytesToInt16(bytes, offset + 0), // 有符号
        accelY: ByteUtils.bytesToInt16(bytes, offset + 2), // 有符号
        accelZ: ByteUtils.bytesToInt16(bytes, offset + 4), // 有符号
      ));
    }

    // 解析固定尾部元数据
    final tailOffset = fixedHeaderBytes + dataBytes;
    return AccData(
      packCount: packCount,
      samples: samples,
      captureTime: ByteUtils.bytesToUint24(bytes, tailOffset),
    );
  }

  @override
  String toString() {
    return 'AccData(packCount=$packCount, samples=${samples.length}, time=$captureTime)';
  }
}
```

## Protocol Reference

### Uplink: Realtime ACC Data Sync (0x13) - Framed

**每一帧的格式**:

| 位置    | 字节数 | 字段         | 说明                                   |
|---------|--------|--------------|----------------------------------------|
| 0-1     | 2      | PackCount    | 数据包序号（持续递增）                 |
| 2       | 1      | FrameTotal   | 本数据包总帧数                         |
| 3       | 1      | FrameSeq     | 当前帧序号（0 开始）                   |
| 4       | 1      | Len          | 当前帧数据长度                         |
| 5-...   | Len    | Data         | ACC 数据（重复的样本 + 固定尾部）      |

**重组后的完整数据格式**（见 Data Model 注释）

### Downlink: ACK Confirm (0x93)

| 位置  | 字节数 | 字段       | 说明                                         |
|-------|--------|------------|----------------------------------------------|
| 0     | 1      | ID         | 0x93                                         |
| 1-2   | 2      | PackCount  | 确认的数据包序号（大端）                     |
| 3     | 1      | Status     | 0x00=接收完整, 0x01=接收有误，请求重传       |
| 4-... | N      | FrameState | 可选，指示哪些帧接收失败（位标志）           |

## Frame Reassembly

ACC 数据使用与 PPG 数据相同的 **FrameAssembler** 进行分帧重组。详细设计见：
- `specs/frame-assembler/spec.md`

## Testing Strategy

### Unit Tests
- `AccData.fromBytes()` 正确解析单样本数据
- `AccData.fromBytes()` 正确解析多样本数据
- `AccData.fromBytes()` 对无效长度抛异常
- `AccData.fromBytes()` 对不完整样本抛异常（dataBytes % 6 != 0）
- 有符号 Int16 解析正确（负值、0、正值）
- captureTime 解析正确

### Unit Tests (FrameAssembler)
- 参考 `specs/frame-assembler/spec.md`

### Integration Tests
- 启动心率算法验证 → 接收 0x13 数据 → AccData 正确
- 分 3 帧发送 → 重组成功
- 接收完整后自动发送 ACK(0x93, 0x00)
- 分帧超时 → 发送 ACK(0x93, 0x01)
- 设备断开 → 未完成的 FrameAssembler 被清理

### Edge Cases
- 空字节数组
- 单帧数据（frameTotal=1）
- 超大数据包（100+ 帧）
- 帧序超出范围（frameSeq >= frameTotal）
- 有符号整数边界值（-32768, 32767）

## Constraints

### Protocol Constraints
- ⚠️ **工厂模式限制**:
  - ACC 数据流（0x13）**仅在工厂模式下有效**
  - 必须先通过 `setWorkMode(WorkMode.factory)` 进入工厂模式
  - 然后启动工厂验证测量（0x06 Cmd=0x11 心率验证 或 Cmd=0x12 血氧验证）
  - 正常模式下发送工厂指令会被设备拒绝或无响应
  - 正常模式下只能监听 0x15（实时测量结果）和 0x42（实时运动记录）
- ACC 数据频率通常为 25Hz 或 100Hz
- 每个数据包（PackCount）可能包含多帧
- PackCount 持续递增，用于区分不同的数据包

### Performance
- 分帧超时时间：5 秒
- 最大缓存 PackCount 数量：建议不超过 10 个
- 内存占用：每个 AccSample 约 12 字节，每秒约 25-100 个样本

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
