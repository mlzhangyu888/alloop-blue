# Spec: Realtime PPG Data

## Capability ID
`realtime-ppg-data`

## Overview
提供实时 PPG（光电容积脉搏波）原始数据监听能力，支持工厂模式下的 PPG 数据分帧接收与重组。

⚠️ **工厂模式限制**: 此功能仅在工厂模式下有效，需要先通过 `DeviceConfigManager.setWorkMode(WorkMode.factory)` 进入工厂模式，然后启动工厂验证测量（0x06 Cmd=0x11/0x12）后，设备才会上报 PPG 原始数据。正常模式下无法监听此数据流。

## Requirements

### REQ-1: 支持分帧 PPG 数据接收与重组
**Priority**: P1 (Should Have)

**User Story**: 作为产线测试人员，我希望在工厂模式下能接收设备上报的 PPG 原始数据，用于算法验证和信号质量检测。

**前提条件**:
- 设备已进入工厂模式（`setWorkMode(WorkMode.factory)`）
- 已启动工厂验证测量（0x06 Cmd=0x11 心率验证 或 Cmd=0x12 血氧验证）

**Acceptance Criteria**:
- 可通过 `device.realtimeDataManager.getPpgDataStream(deviceId)` 监听
- 接收到 0x12 指令时，自动处理分帧逻辑
- 使用 FrameAssembler 重组多帧数据
- 重组完成后解析为 PpgData 对象
- 解析字段包括：
  - PackCount（数据包序号）
  - PPG 样本列表（ledG, ledGAmb, ledRedAmb, ledIr）
  - IDAC 元数据（ledGIdac, ledGAmbIdac, ledRedAmbIdac, ledIrIdac）
  - 时间戳序号（captureTime）
  - RF 参数（rf）
- 接收完整后发送 ACK(0x92, 0x00)
- 接收错误时发送 ACK(0x92, 0x01) 请求重传

---

### REQ-2: 正确解析协议表格中的重复组
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望能正确理解协议文档中的 `[6]:[15]` 标记，避免解析错误。

**Acceptance Criteria**:
- 理解重复组的含义：`[6]:[15]` 表示位置 6-17 是一个完整的 PPG 样本（4个LED，每个3字节）
- 计算重复组数量：`(totalBytes - fixedHeaderBytes - fixedTailBytes) / sampleBytes`
- 循环解析每个 PPG 样本
- 固定尾部元数据（IDAC, captureTime, rf）只出现一次，不重复

---

### REQ-3: 分帧超时处理
**Priority**: P0 (Must Have)

**User Story**: 作为系统，我希望在分帧数据超时后能自动清理资源，避免内存泄漏。

**Acceptance Criteria**:
- FrameAssembler 创建时启动 5 秒超时定时器
- 每次接收新帧时重置定时器
- 超时触发时：
  - 记录日志：`PPG frame timeout: packCount=X, received=Y/Z`
  - 发送 ACK(0x92, 0x01) 请求重传
  - 清理未完成的 FrameAssembler

---

### REQ-4: 类型安全的数据模型
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望接收到的 PPG 数据是类型安全的 Dart 对象，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `PpgData` 类（包含完整数据包）
- 提供 `PpgSample` 类（单个 PPG 样本）
- 提供 `fromBytes()` 工厂方法，包含完善的边界检查
- 解析失败抛出 `ArgumentError` 异常
- 校验 PPG 样本数量是否完整（dataBytes 必须是 12 的倍数）

---

### REQ-5: 多设备支持
**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时监听多个设备的 PPG 数据，各设备数据互不干扰。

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
- 首次调用 `getPpgDataStream()` 时才订阅协议层
- 使用 StreamManager 的 `onFirstSubscribe` 回调
- 无订阅时不占用资源

---

## API Design

### Public API

```dart
class RealtimeDataManager extends BaseBusinessManager {
  /// 获取实时 PPG 数据流（工厂模式）
  ///
  /// 返回 PPG 原始数据流，用于算法验证和信号质量检测。
  /// 仅在工厂模式的算法验证测量启动后（0x06 Cmd=0x11/0x12）设备才会上报此数据。
  ///
  /// **注意**: PPG 数据量大，会分多帧发送，SDK 会自动重组。
  ///
  /// 示例:
  /// ```dart
  /// // 0. 进入工厂模式（前提条件）
  /// await device.deviceConfigManager.setWorkMode(deviceId, WorkMode.factory);
  ///
  /// // 1. 启动心率算法验证测量（工厂模式）
  /// await device.measurementManager.startHeartRateVerification(deviceId);
  ///
  /// // 2. 监听实时 PPG 数据
  /// device.realtimeDataManager.getPpgDataStream(deviceId).listen((ppgData) {
  ///   print('PPG samples: ${ppgData.samples.length}');
  ///   for (final sample in ppgData.samples) {
  ///     print('  Green: ${sample.ledG}, IR: ${sample.ledIr}');
  ///   }
  ///   print('Capture Time: ${ppgData.captureTime}');
  /// });
  /// ```
  Stream<PpgData> getPpgDataStream(String deviceId);
}
```

### Data Model

```dart
/// PPG 单个样本
class PpgSample {
  /// 绿光 PPG 信号
  final int ledG;

  /// 绿光环境光 PPG 信号
  final int ledGAmb;

  /// 红光环境光 PPG 信号
  final int ledRedAmb;

  /// 红外光 PPG 信号
  final int ledIr;

  PpgSample({
    required this.ledG,
    required this.ledGAmb,
    required this.ledRedAmb,
    required this.ledIr,
  });

  @override
  String toString() =>
      'PpgSample(G=$ledG, GAmb=$ledGAmb, RedAmb=$ledRedAmb, IR=$ledIr)';
}

/// 实时 PPG 数据
///
/// 对应协议: Alloop蓝牙协议02 § 7.12 实时PPG数据同步（0x12）
class PpgData {
  /// 数据包序号（持续递增）
  final int packCount;

  /// PPG 样本列表
  ///
  /// 每个样本包含 4 个 LED 的原始数据（各 3 字节，24 位无符号整数）
  /// 采样频率通常为 25Hz 或 100Hz（取决于测量模式）
  final List<PpgSample> samples;

  /// 绿光 IDAC
  final int ledGIdac;

  /// 绿光环境光 IDAC
  final int ledGAmbIdac;

  /// 红光环境光 IDAC
  final int ledRedAmbIdac;

  /// 红外光 IDAC
  final int ledIrIdac;

  /// 时间戳序号
  final int captureTime;

  /// RF 参数
  ///
  /// 高 4 位: led_G、led_G_Amb 的 RF
  /// 低 4 位: led_Red_Amb、led_IR 的 RF
  ///
  /// RF 值对应关系:
  /// - 5: 10K
  /// - 2: 100K
  /// - 6: 1M
  final int rf;

  PpgData({
    required this.packCount,
    required this.samples,
    required this.ledGIdac,
    required this.ledGAmbIdac,
    required this.ledRedAmbIdac,
    required this.ledIrIdac,
    required this.captureTime,
    required this.rf,
  });

  /// 从重组后的完整数据解析
  ///
  /// 协议格式（重组后）:
  /// ```
  /// [0:1]   PackCount（2字节，大端）
  /// [2]     FrameTotal
  /// [3]     FrameSeq
  /// [4]     Len
  /// [5:...]   重复的 PPG 样本:
  ///           [0:2]   led_G（3字节）
  ///           [3:5]   led_G_Amb（3字节）
  ///           [6:8]   led_Red_Amb（3字节）
  ///           [9:11]  led_IR（3字节）
  ///           ... 重复 N 次
  /// [尾部]  固定元数据（不重复）:
  ///         [0]     led_G_IDAC
  ///         [1]     led_G_Amb_IDAC
  ///         [2]     led_Red_Amb_IDAC
  ///         [3]     led_IR_IDAC
  ///         [4:6]   Capture_Time（3字节）
  ///         [7]     rF
  /// ```
  factory PpgData.fromBytes(List<int> bytes) {
    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 8;   // IDAC(4) + Capture_Time(3) + rF(1)
    const sampleBytes = 12;     // 4 LEDs * 3 bytes

    if (bytes.length < fixedHeaderBytes + fixedTailBytes) {
      throw ArgumentError('Invalid PPG data length: ${bytes.length}');
    }

    final packCount = ByteUtils.bytesToUint16(bytes, 0);
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    // 校验 PPG 样本数量必须完整
    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError(
        'Invalid PPG data length: $dataBytes bytes is not a multiple of $sampleBytes',
      );
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <PpgSample>[];

    // 解析重复的 PPG 样本
    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;
      samples.add(PpgSample(
        ledG: ByteUtils.bytesToUint24(bytes, offset + 0),
        ledGAmb: ByteUtils.bytesToUint24(bytes, offset + 3),
        ledRedAmb: ByteUtils.bytesToUint24(bytes, offset + 6),
        ledIr: ByteUtils.bytesToUint24(bytes, offset + 9),
      ));
    }

    // 解析固定尾部元数据
    final tailOffset = fixedHeaderBytes + dataBytes;
    return PpgData(
      packCount: packCount,
      samples: samples,
      ledGIdac: bytes[tailOffset + 0],
      ledGAmbIdac: bytes[tailOffset + 1],
      ledRedAmbIdac: bytes[tailOffset + 2],
      ledIrIdac: bytes[tailOffset + 3],
      captureTime: ByteUtils.bytesToUint24(bytes, tailOffset + 4),
      rf: bytes[tailOffset + 7],
    );
  }

  @override
  String toString() {
    return 'PpgData(packCount=$packCount, samples=${samples.length}, '
        'IDAC=[G:$ledGIdac, GAmb:$ledGAmbIdac, RedAmb:$ledRedAmbIdac, IR:$ledIrIdac], '
        'time=$captureTime, rf=$rf)';
  }
}
```

## Protocol Reference

### Uplink: Realtime PPG Data Sync (0x12) - Framed

**每一帧的格式**:

| 位置    | 字节数 | 字段         | 说明                                   |
|---------|--------|--------------|----------------------------------------|
| 0-1     | 2      | PackCount    | 数据包序号（持续递增）                 |
| 2       | 1      | FrameTotal   | 本数据包总帧数                         |
| 3       | 1      | FrameSeq     | 当前帧序号（0 开始）                   |
| 4       | 1      | Len          | 当前帧数据长度                         |
| 5-...   | Len    | Data         | PPG 数据（重复的样本 + 固定尾部）      |

**重组后的完整数据格式**（见 Data Model 注释）

### Downlink: ACK Confirm (0x92)

| 位置  | 字节数 | 字段       | 说明                                         |
|-------|--------|------------|----------------------------------------------|
| 0     | 1      | ID         | 0x92                                         |
| 1-2   | 2      | PackCount  | 确认的数据包序号（大端）                     |
| 3     | 1      | Status     | 0x00=接收完整, 0x01=接收有误，请求重传       |
| 4-... | N      | FrameState | 可选，指示哪些帧接收失败（位标志）           |

## Frame Reassembly Design

### FrameAssembler Class

```dart
/// 分帧数据重组器
class FrameAssembler {
  final int packCount;
  final int frameTotal;
  final Duration timeout;
  final VoidCallback onTimeout;

  final Map<int, List<int>> _frames = {}; // frameSeq -> frameData
  Timer? _timeoutTimer;

  FrameAssembler({
    required this.packCount,
    required this.frameTotal,
    required this.timeout,
    required this.onTimeout,
  }) {
    _startTimeout();
  }

  /// 添加一帧数据
  void addFrame(int frameSeq, List<int> frameData) {
    if (frameSeq >= frameTotal) {
      throw ArgumentError('Invalid frameSeq: $frameSeq >= $frameTotal');
    }
    _frames[frameSeq] = frameData;
    _resetTimeout();
  }

  /// 是否接收完整
  bool get isComplete => _frames.length == frameTotal;

  /// 重组所有帧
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

  void _startTimeout() {
    _timeoutTimer = Timer(timeout, onTimeout);
  }

  void _resetTimeout() {
    _timeoutTimer?.cancel();
    _startTimeout();
  }

  void _cancelTimeout() {
    _timeoutTimer?.cancel();
  }

  void dispose() {
    _cancelTimeout();
  }
}
```

### Frame Processing Logic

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

## Testing Strategy

### Unit Tests
- `PpgData.fromBytes()` 正确解析单样本数据
- `PpgData.fromBytes()` 正确解析多样本数据
- `PpgData.fromBytes()` 对无效长度抛异常
- `PpgData.fromBytes()` 对不完整样本抛异常（dataBytes % 12 != 0）
- IDAC 和 captureTime 解析正确
- RF 字段解析正确

### Unit Tests (FrameAssembler)
- 正常顺序接收帧 → 重组正确
- 乱序接收帧 → 重组正确
- 重复接收同一帧 → 覆盖旧数据
- 超时触发 → 回调被调用
- 超时后 dispose → 定时器取消

### Integration Tests
- 启动心率算法验证 → 接收 0x12 数据 → PpgData 正确
- 分 3 帧发送 → 重组成功
- 接收完整后自动发送 ACK(0x92, 0x00)
- 分帧超时 → 发送 ACK(0x92, 0x01)
- 设备断开 → 未完成的 FrameAssembler 被清理

### Edge Cases
- 空字节数组
- 单帧数据（frameTotal=1）
- 超大数据包（100+ 帧）
- 帧序超出范围（frameSeq >= frameTotal）

## Constraints

### Protocol Constraints
- ⚠️ **工厂模式限制**:
  - PPG 数据流（0x12）**仅在工厂模式下有效**
  - 必须先通过 `setWorkMode(WorkMode.factory)` 进入工厂模式
  - 然后启动工厂验证测量（0x06 Cmd=0x11 心率验证 或 Cmd=0x12 血氧验证）
  - 正常模式下发送工厂指令会被设备拒绝或无响应
  - 正常模式下只能监听 0x15（实时测量结果）和 0x42（实时运动记录）
- PPG 数据频率通常为 25Hz 或 100Hz
- 每个数据包（PackCount）可能包含多帧
- PackCount 持续递增，用于区分不同的数据包

### Performance
- 分帧超时时间：5 秒
- 最大缓存 PackCount 数量：建议不超过 10 个
- 内存占用：每个 PpgSample 约 16 字节，每秒约 25-100 个样本

## Migration Notes

### Breaking Changes
无，这是新增功能。

### Deprecations
无。

---

**Spec Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
