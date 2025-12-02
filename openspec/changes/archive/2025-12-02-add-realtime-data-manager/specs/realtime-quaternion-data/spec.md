# Spec: Realtime Quaternion Data

## Capability ID
`realtime-quaternion-data`

## Overview
提供实时四元数（Quaternion/SFLP）数据监听能力，支持工厂模式下的四元数数据分帧接收与重组，用于姿态融合和运动追踪。

⚠️ **工厂模式限制**: 此功能仅在工厂模式下有效，需要先通过 `DeviceConfigManager.setWorkMode(WorkMode.factory)` 进入工厂模式，然后启动工厂验证测量（0x06 Cmd=0x11/0x12/0x13/0x14）或工厂四元数测试（0x2D Cmd=0x01/0x02）后，设备才会上报四元数原始数据。正常模式下无法监听此数据流。

## Requirements

### REQ-1: 支持分帧四元数数据接收与重组
**Priority**: P3 (Optional)

**User Story**: 作为产线测试人员，我希望在工厂模式下能接收设备上报的四元数融合数据，用于姿态检测和运动追踪验证。

**前提条件**:
- 设备已进入工厂模式（`setWorkMode(WorkMode.factory)`）
- 已启动工厂验证测量（0x06 Cmd=0x11/0x12/0x13/0x14）或工厂四元数测试（0x2D Cmd=0x01/0x02）

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getQuaternionDataStream(deviceId)` 监听
- 接收到 0x18 指令时，自动处理分帧逻辑
- 使用 FrameAssembler 重组多帧数据
- 重组完成后解析为 QuaternionData 对象
- 解析字段包括：
  - PackCount（数据包序号）
  - 四元数样本列表（sflpX, sflpY, sflpZ, sflpW）
  - 时间戳序号（captureTime）
- 接收完整后发送 ACK(0x98, 0x00)
- 接收错误时发送 ACK(0x98, 0x01) 请求重传

---

### REQ-2: 正确解析协议表格中的重复组
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望能正确理解协议文档中的 `[6]:[18]` 标记，避免解析错误。

**Acceptance Criteria**:
- 理解重复组的含义：`[6]:[18]` 表示位置 6-21 是一个完整的四元数样本（4个分量，每个4字节）
- 计算重复组数量：`(totalBytes - fixedHeaderBytes - fixedTailBytes) / sampleBytes`
- 循环解析每个四元数样本
- 固定尾部元数据（captureTime）只出现一次，不重复

---

### REQ-3: 分帧超时处理
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望在分帧数据超时后能自动清理资源，避免内存泄漏。

**Acceptance Criteria**:
- FrameAssembler 创建时启动 5 秒超时定时器
- 每次接收新帧时重置定时器
- 超时触发时：
  - 记录日志：`Quaternion frame timeout: packCount=X, received=Y/Z`
  - 发送 ACK(0x98, 0x01) 请求重传
  - 清理未完成的 FrameAssembler

---

### REQ-4: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的四元数数据是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `QuaternionData` 类（包含完整数据包）
- 提供 `QuaternionSample` 类（单个四元数样本）
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 校验四元数样本数量是否完整（dataBytes 必须是 16 的倍数）
- 正确解析有符号 Int32（sflpX/Y/Z/W）

---

### REQ-5: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的四元数数据，各设备数据互不干扰。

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
- 首次调用 `getQuaternionDataStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取实时四元数数据流（工厂模式）
  ///
  /// 返回四元数融合数据流，用于姿态检测和运动追踪验证。
  /// 仅在工厂模式的四元数测试启动后（0x2D Cmd=0x01/0x02）设备才会上报此数据。
  ///
  /// **注意**: 四元数数据量大，会分多帧发送，SDK 会自动重组。
  ///
  /// 示例:
  /// ```dart
  /// // 0. 进入工厂模式（前提条件）
  /// await device.deviceConfigManager.setWorkMode(deviceId, WorkMode.factory);
  ///
  /// // 1. 启动四元数测试（工厂模式）
  /// await device.factoryTestManager.startQuaternionTest(deviceId);
  ///
  /// // 2. 监听实时四元数数据
  /// device.realtimeDataManager.getQuaternionDataStream(deviceId).listen((quaternionData) {
  ///   print('Quaternion samples: ${quaternionData.samples.length}');
  ///   for (final sample in quaternionData.samples) {
  ///     print('  X: ${sample.sflpX}, Y: ${sample.sflpY}, Z: ${sample.sflpZ}, W: ${sample.sflpW}');
  ///   }
  ///   print('Capture Time: ${quaternionData.captureTime}');
  /// });
  /// ```
  Stream<QuaternionData> getQuaternionDataStream(String deviceId);
}
```

### Data Model

```dart
/// 四元数单个样本
class QuaternionSample {
  /// X分量（有符号）
  final int sflpX;

  /// Y分量（有符号）
  final int sflpY;

  /// Z分量（有符号）
  final int sflpZ;

  /// W分量（有符号）
  final int sflpW;

  QuaternionSample({
    required this.sflpX,
    required this.sflpY,
    required this.sflpZ,
    required this.sflpW,
  });

  @override
  String toString() => 'QuaternionSample(X=$sflpX, Y=$sflpY, Z=$sflpZ, W=$sflpW)';
}

/// 实时四元数数据
///
/// 对应协议: Alloop蓝牙协议02 § 7.15 实时四元数数据同步（0x18）
class QuaternionData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// 四元数样本列表
  ///
  /// 每个样本包含 4 个分量的融合数据（各 4 字节，32 位有符号整数）
  /// 采样频率通常为 25Hz 或 100Hz（取决于测量模式）
  final List<QuaternionSample> samples;

  /// 时间戳序号
  final int captureTime;

  QuaternionData({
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
  /// [5:...]   重复的四元数样本:
  ///           [0:3]   SFLP_X（4字节，有符号，大端）
  ///           [4:7]   SFLP_Y（4字节，有符号，大端）
  ///           [8:11]  SFLP_Z（4字节，有符号，大端）
  ///           [12:15] SFLP_W（4字节，有符号，大端）
  ///           ... 重复 N 次
  /// [尾部]  固定元数据（不重复）:
  ///         [0:2]   Capture_Time（3字节）
  /// ```
  factory QuaternionData.fromBytes(List<int> bytes) {
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 3;   // Capture_Time(3)
    const sampleBytes = 16;     // 4 components * 4 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError('Invalid Quaternion data length: ${bytes.length}');
    }

    final packCount = ByteUtils.bytesToUint16(bytes, 0);
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    // 校验四元数样本数量必须完整
    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid Quaternion data length: $dataBytes bytes is not a multiple of $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <QuaternionSample>[];

    // 解析重复的四元数样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;
      samples.add(QuaternionSample(
        sflpX: ByteUtils.bytesToInt32(bytes, offset + 0),  // 有符号
        sflpY: ByteUtils.bytesToInt32(bytes, offset + 4),  // 有符号
        sflpZ: ByteUtils.bytesToInt32(bytes, offset + 8),  // 有符号
        sflpW: ByteUtils.bytesToInt32(bytes, offset + 12), // 有符号
      ));
    }

    // 解析固定尾部元数据
    final tailOffset = fixedHeaderBytes + dataBytes;
    return QuaternionData(
      packCount: packCount,
      samples: samples,
      captureTime: ByteUtils.bytesToUint24(bytes, tailOffset),
    );
  }

  @override
  String toString() {
    return 'QuaternionData(packCount=$packCount, samples=${samples.length}, time=$captureTime)';
  }
}
```

## Protocol Reference

### Uplink: Realtime Quaternion Data Sync (0x18) - Framed

**每一帧的格式**:

| 位置    | 字节数 | 字段         | 说明                                   |
|---------|--------|--------------|----------------------------------------|
| 0-1     | 2      | PackCount    | 数据包序号（持续递增）                 |
| 2       | 1      | FrameTotal   | 本数据包总帧数                         |
| 3       | 1      | FrameSeq     | 当前帧序号（0 开始）                   |
| 4       | 1      | Len          | 当前帧数据长度                         |
| 5-...   | Len    | Data         | 四元数数据（重复的样本 + 固定尾部）     |

**重组后的完整数据格式**（见 Data Model 注释）

### Downlink: ACK Confirm (0x98)

| 位置  | 字节数 | 字段       | 说明                                         |
|-------|--------|------------|----------------------------------------------|
| 0     | 1      | ID         | 0x98                                         |
| 1-2   | 2      | PackCount  | 确认的数据包序号（大端）                     |
| 3     | 1      | Status     | 0x00=接收完整, 0x01=接收有误，请求重传       |
| 4-... | N      | FrameState | 可选，指示哪些帧接收失败（位标志）           |

## Frame Reassembly

四元数数据使用与 PPG、ACC、Gyro 数据相同的 **FrameAssembler** 进行分帧重组。详细设计见：
- `specs/frame-assembler/spec.md`

## Testing Strategy

### Unit Tests
- `QuaternionData.fromBytes()` 正确解析单样本数据
- `QuaternionData.fromBytes()` 正确解析多样本数据
- `QuaternionData.fromBytes()` 对无效长度抛异常
- `QuaternionData.fromBytes()` 对不完整样本抛异常（dataBytes % 16 != 0）
- 有符号 Int32 解析正确（负值、0、正值）
- captureTime 解析正确

### Unit Tests (FrameAssembler)
- 参考 `specs/frame-assembler/spec.md`

### Integration Tests
- 启动四元数测试 → 接收 0x18 数据 → QuaternionData 正确
- 分 3 帧发送 → 重组成功
- 接收完整后自动发送 ACK(0x98, 0x00)
- 分帧超时 → 发送 ACK(0x98, 0x01)
- 设备断开 → 未完成的 FrameAssembler 被清理

### Edge Cases
- 空字节数组
- 单帧数据（frameTotal=1）
- 超大数据包（100+ 帧）
- 帧序超出范围（frameSeq >= frameTotal）
- 有符号整数边界值（-2147483648, 2147483647）

## Constraints

### Protocol Constraints
- ⚠️ **工厂模式限制**:
  - 四元数数据流（0x18）**仅在工厂模式下有效**
  - 必须先通过 `setWorkMode(WorkMode.factory)` 进入工厂模式
  - 然后启动工厂验证测量（0x06 Cmd=0x11/0x12/0x13/0x14）或工厂四元数测试（0x2D Cmd=0x01/0x02）
  - 正常模式下发送工厂指令会被设备拒绝或无响应
  - 正常模式下只能监听 0x15（实时测量结果）和 0x42（实时运动记录）
- 四元数数据频率通常为 25Hz 或 100Hz
- 每个数据包（PackCount）可能包含多帧
- PackCount 持续递增，用于区分不同的数据包

### Performance
- 分帧超时时间：5 秒
- 最大缓存 PackCount 数量：建议不超过 10 个
- 内存占用：每个 QuaternionSample 约 16 字节，每秒约 25-100 个样本

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-02
**Last Updated**: 2025-12-02
