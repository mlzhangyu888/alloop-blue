# Design: RealtimeDataManager

## Architecture Overview

### Class Structure

```
RealtimeDataManager (extends BaseBusinessManager)
├── StreamManager<MeasurementResult> _measurementResultStreamManager
├── StreamManager<SportRecord> _sportRecordStreamManager
├── StreamManager<PpgData> _ppgDataStreamManager
├── StreamManager<AccData> _accDataStreamManager
├── StreamManager<GyroData> _gyroDataStreamManager
├── StreamManager<QuaternionData> _quaternionDataStreamManager
├── StreamManager<VerificationHrData> _verificationHrStreamManager
└── StreamManager<VerificationSpo2Data> _verificationSpo2StreamManager
```

### Core Principles

1. **继承 BaseBusinessManager**
   - 获得统一的命令发送能力（sendCommand, sendCommandNoResponse）
   - 自动响应类型验证
   - 统一日志格式

2. **使用 StreamManager\<T\> 管理流**
   - 懒加载流创建（首次订阅时才创建）
   - 自动订阅追踪，防止泄漏
   - 多设备支持（每个设备独立流）
   - 统一资源清理

3. **Fire-and-forget ACK 机制**
   - 使用 `protocolHandler.sendAck()` 发送确认包
   - 不等待 ACK 响应，避免阻塞数据流
   - 即使解析失败也必须发送 ACK

4. **类型安全的数据模型**
   - 每种数据流有对应的 Dart 类
   - 提供 `fromBytes()` 工厂方法解析协议数据
   - 包含字段验证和边界检查

## Data Flow Architecture

### 1. Simple Stream (无分帧)

```
设备主动上报 (0x15, 0x16, 0x17, 0x42)
    ↓
AlloopProtocolHandler 接收通知
    ↓
listenToCommandType(deviceId, commandType)
    ↓
RealtimeDataManager._handleXxxSync(deviceId, content)
    ↓
├─ 解析数据: XxxData.fromBytes(content)
├─ 添加到流: _streamManager.add(deviceId, data)
└─ 发送 ACK: protocolHandler.sendAck(deviceId, ackCommandType)
```

**代码示例**（实时测量结果流）：
```dart
void _subscribeToMeasurementResult(String deviceId) {
  final subscription = protocolHandler
    .listenToCommandType(deviceId, AlloopCommand.realTimeMeasurementSync)
    .listen((response) => _handleMeasurementResultSync(deviceId, response.content));

  _measurementResultStreamManager.addSubscription(deviceId, subscription);
}

void _handleMeasurementResultSync(String deviceId, List<int> content) {
  try {
    final result = MeasurementResult.fromBytes(content);
    _measurementResultStreamManager.add(deviceId, result);
    log('Measurement result received: type=${result.type}, hr=${result.hr}, spo2=${result.spo2}');
  } catch (e) {
    log('Failed to parse measurement result: $e');
  } finally {
    // Always send ACK, even on parse failure
    protocolHandler.sendAck(deviceId, AlloopCommand.realTimeMeasurementSyncConfirm);
  }
}
```

### 2. Framed Stream (分帧处理)

PPG/ACC/Gyro/Quaternion 数据因数据量大，需要分帧传输：

```
设备上报第1帧 (PackCount=1, FrameTotal=3, FrameSeq=0)
    ↓
_handlePpgFrameSync()
    ↓
└─ 创建 FrameAssembler(PackCount=1, FrameTotal=3)
    └─ 添加第1帧数据

设备上报第2帧 (PackCount=1, FrameSeq=1)
    ↓
_handlePpgFrameSync()
    ↓
└─ 找到已存在的 FrameAssembler
    └─ 添加第2帧数据

设备上报第3帧 (PackCount=1, FrameSeq=2)
    ↓
_handlePpgFrameSync()
    ↓
└─ 找到已存在的 FrameAssembler
    └─ 添加第3帧数据
    └─ 检测到所有帧已接收
        ↓
        ├─ 重组完整数据: assembler.reassemble()
        ├─ 解析数据: PpgData.fromBytes(fullData)
        ├─ 添加到流: _ppgDataStreamManager.add(deviceId, data)
        ├─ 发送 ACK(0x00): protocolHandler.sendAck(deviceId, 0x92, content: [PackCount_MSB, PackCount_LSB, 0x00])
        └─ 清理 assembler
```

**代码示例**（PPG 分帧处理）：
```dart
// 分帧重组器缓存（每个设备独立）
final Map<String, Map<int, FrameAssembler>> _frameAssemblers = {};

void _handlePpgFrameSync(String deviceId, List<int> content) {
  try {
    // 1. 解析帧头
    final packCount = ByteUtils.bytesToUint16(content, 0);
    final frameTotal = content[2];
    final frameSeq = content[3];
    final len = content[4];
    final frameData = content.sublist(5, 5 + len);

    // 2. 获取或创建 FrameAssembler
    final deviceAssemblers = _frameAssemblers.putIfAbsent(deviceId, () => {});
    final assembler = deviceAssemblers.putIfAbsent(
      packCount,
      () => FrameAssembler(
        packCount: packCount,
        frameTotal: frameTotal,
        timeout: Duration(seconds: 5),
        onTimeout: () {
          log('PPG frame timeout: packCount=$packCount');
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

      // 发送 ACK (0x00 = 接收完整)
      protocolHandler.sendAck(
        deviceId,
        AlloopCommand.realTimePpgDataSyncConfirm,
        content: [packCount >> 8, packCount & 0xFF, 0x00],
      );

      // 清理 assembler
      deviceAssemblers.remove(packCount);
      log('PPG data complete: packCount=$packCount, samples=${ppgData.samples.length}');
    } else {
      log('PPG frame received: packCount=$packCount, seq=$frameSeq/$frameTotal');
    }
  } catch (e) {
    log('Failed to process PPG frame: $e');
    // 注意：分帧数据错误时，发送 ACK(0x01) 请求重传
    final packCount = ByteUtils.bytesToUint16(content, 0);
    protocolHandler.sendAck(
      deviceId,
      AlloopCommand.realTimePpgDataSyncConfirm,
      content: [packCount >> 8, packCount & 0xFF, 0x01],
    );
  }
}
```

## Frame Reassembly Design

### FrameAssembler Class

```dart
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

  void addFrame(int frameSeq, List<int> frameData) {
    if (frameSeq >= frameTotal) {
      throw ArgumentError('Invalid frameSeq: $frameSeq >= $frameTotal');
    }
    _frames[frameSeq] = frameData;
    _resetTimeout();
  }

  bool get isComplete => _frames.length == frameTotal;

  List<int> reassemble() {
    if (!isComplete) {
      throw StateError('Not all frames received: ${_frames.length}/$frameTotal');
    }

    _cancelTimeout();

    // 按序拼接所有帧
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
  }

  void dispose() {
    _cancelTimeout();
  }
}
```

## Data Model Design

### 1. MeasurementResult (0x15)

```dart
class MeasurementResult {
  final int type; // 0x00=HR, 0x01=SpO2, 0x10=HR验证, 0x11=SpO2验证

  // Heart Rate fields (type=0x00 or 0x10)
  final int? hr;
  final int? item2p5;
  final bool? measurementSuccess;
  final bool? isGreenLight;
  final bool? timeSync;
  final int? confidence;
  final double? hrvVlf;
  final double? hrvLf;
  final double? hrvHf;
  final double? hrvRr1;
  final double? hrvRr2;
  final int? hz8HrConf;
  final int? hz8Hr;
  final int? hz8AccHr;

  // SpO2 fields (type=0x01 or 0x11)
  final int? acIr;
  final int? piIr;
  final int? acRl;
  final int? piRl;
  final int? spo2;
  final bool? spo2MeasurementSuccess;

  MeasurementResult({...});

  factory MeasurementResult.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Empty bytes for MeasurementResult');
    }

    final type = bytes[0];

    if (type == 0x00 || type == 0x10) {
      // Heart Rate
      return MeasurementResult(
        type: type,
        hr: bytes[1],
        item2p5: bytes[2],
        // ... 解析其他字段
      );
    } else if (type == 0x01 || type == 0x11) {
      // SpO2
      return MeasurementResult(
        type: type,
        acIr: ByteUtils.bytesToInt32(bytes, 1),
        piIr: ByteUtils.bytesToUint16(bytes, 5),
        // ... 解析其他字段
      );
    } else {
      throw ArgumentError('Unknown measurement type: 0x${type.toRadixString(16)}');
    }
  }
}
```

### 2. SportRecord (0x42)

```dart
class SportRecord {
  final int utc;           // 时间戳
  final int hr;            // 心率
  final int steps;         // 步数
  final int actiCount;     // 活动当量
  final int confidence;    // 心率置信度
  final bool isPpgHr;      // true=PPG心率, false=ACC心率

  SportRecord({...});

  factory SportRecord.fromBytes(List<int> bytes) {
    if (bytes.length < 11) {
      throw ArgumentError('Invalid SportRecord length: ${bytes.length}');
    }

    return SportRecord(
      utc: ByteUtils.bytesToInt32(bytes, 0),
      hr: bytes[4],
      steps: bytes[5],
      actiCount: ByteUtils.bytesToUint16(bytes, 6),
      confidence: bytes[8],
      isPpgHr: (bytes[9] & 0x01) == 0,
    );
  }
}
```

### 3. PpgData (0x12) - 分帧数据

```dart
class PpgSample {
  final int ledG;       // 绿光
  final int ledGAmb;    // 绿光环境光
  final int ledRedAmb;  // 红光环境光
  final int ledIr;      // 红外光

  PpgSample({...});
}

class PpgData {
  final int packCount;          // 数据包序号
  final List<PpgSample> samples; // PPG样本列表
  final int ledGIdac;           // 绿光 IDAC
  final int ledGAmbIdac;        // 绿光环境光 IDAC
  final int ledRedAmbIdac;      // 红光环境光 IDAC
  final int ledIrIdac;          // 红外光 IDAC
  final int captureTime;        // 时间戳序号
  final int rf;                 // RF 参数

  PpgData({...});

  factory PpgData.fromBytes(List<int> bytes) {
    // 协议格式（重组后的完整数据）:
    // [PackCount(2) | FrameTotal(1) | FrameSeq(1) | Len(1) |
    //  (led_G(3) | led_G_Amb(3) | led_Red_Amb(3) | led_IR(3))... |
    //  led_G_IDAC(1) | led_G_Amb_IDAC(1) | led_Red_Amb_IDAC(1) | led_IR_IDAC(1) |
    //  Capture_Time(3) | rF(1)]

    const fixedHeaderBytes = 5; // PackCount(2) + FrameTotal(1) + FrameSeq(1) + Len(1)
    const fixedTailBytes = 8;   // IDAC(4) + Capture_Time(3) + rF(1)
    const sampleBytes = 12;     // 4 LEDs * 3 bytes

    final packCount = ByteUtils.bytesToUint16(bytes, 0);
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError('Invalid PPG data length: ${bytes.length}');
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
}
```

### 4. AccData (0x13) - 分帧数据

```dart
class AccSample {
  final int accelX;
  final int accelY;
  final int accelZ;

  AccSample({...});
}

class AccData {
  final int packCount;
  final List<AccSample> samples;
  final int captureTime;

  AccData({...});

  factory AccData.fromBytes(List<int> bytes) {
    // 协议格式（重组后）:
    // [PackCount(2) | FrameTotal(1) | FrameSeq(1) | Len(1) |
    //  (Accel_X(2) | Accel_Y(2) | Accel_Z(2))... |
    //  Capture_Time(3)]

    const fixedHeaderBytes = 5;
    const fixedTailBytes = 3;
    const sampleBytes = 6; // 3 axes * 2 bytes

    final packCount = ByteUtils.bytesToUint16(bytes, 0);
    final dataBytes = bytes.length - fixedHeaderBytes - fixedTailBytes;

    if (dataBytes % sampleBytes != 0) {
      throw ArgumentError('Invalid ACC data length: ${bytes.length}');
    }

    final sampleCount = dataBytes ~/ sampleBytes;
    final samples = <AccSample>[];

    for (int i = 0; i < sampleCount; i++) {
      final offset = fixedHeaderBytes + i * sampleBytes;
      samples.add(AccSample(
        accelX: ByteUtils.bytesToInt16(bytes, offset + 0), // 有符号
        accelY: ByteUtils.bytesToInt16(bytes, offset + 2),
        accelZ: ByteUtils.bytesToInt16(bytes, offset + 4),
      ));
    }

    final tailOffset = fixedHeaderBytes + dataBytes;
    return AccData(
      packCount: packCount,
      samples: samples,
      captureTime: ByteUtils.bytesToUint24(bytes, tailOffset),
    );
  }
}
```

## Error Handling Strategy

### 1. 解析错误处理

```dart
void _handleMeasurementResultSync(String deviceId, List<int> content) {
  try {
    final result = MeasurementResult.fromBytes(content);
    _measurementResultStreamManager.add(deviceId, result);
  } catch (e, stackTrace) {
    log('Failed to parse measurement result: $e');
    log('StackTrace: $stackTrace');
    log('Raw bytes: ${ByteUtils.bytesToHexString(content)}');
    // 不抛异常，避免阻塞其他数据流
  } finally {
    // 无论解析成功或失败，都必须发送 ACK
    protocolHandler.sendAck(deviceId, AlloopCommand.realTimeMeasurementSyncConfirm);
  }
}
```

### 2. 分帧超时处理

```dart
final assembler = FrameAssembler(
  packCount: packCount,
  frameTotal: frameTotal,
  timeout: Duration(seconds: 5),
  onTimeout: () {
    log('PPG frame timeout: packCount=$packCount, received=${assembler.frames.length}/$frameTotal');
    // 超时时发送 ACK(0x01) 请求重传
    protocolHandler.sendAck(
      deviceId,
      AlloopCommand.realTimePpgDataSyncConfirm,
      content: [packCount >> 8, packCount & 0xFF, 0x01],
    );
    // 清理未完成的 assembler
    _frameAssemblers[deviceId]?.remove(packCount);
  },
);
```

### 3. 设备断开清理

```dart
@override
Future<void> dispose() async {
  log('Disposing RealtimeDataManager');

  // 清理所有流管理器
  await _measurementResultStreamManager.dispose();
  await _sportRecordStreamManager.dispose();
  await _ppgDataStreamManager.dispose();
  await _accDataStreamManager.dispose();
  await _gyroDataStreamManager.dispose();
  await _quaternionDataStreamManager.dispose();
  await _verificationHrStreamManager.dispose();
  await _verificationSpo2StreamManager.dispose();

  // 清理所有分帧重组器
  for (final deviceAssemblers in _frameAssemblers.values) {
    for (final assembler in deviceAssemblers.values) {
      assembler.dispose();
    }
  }
  _frameAssemblers.clear();

  super.dispose();
}

Future<void> clearDevice(String deviceId) async {
  log('Clearing device: $deviceId');

  // 清理流
  await _measurementResultStreamManager.clearDevice(deviceId);
  await _sportRecordStreamManager.clearDevice(deviceId);
  // ... 清理其他流

  // 清理分帧重组器
  final deviceAssemblers = _frameAssemblers.remove(deviceId);
  if (deviceAssemblers != null) {
    for (final assembler in deviceAssemblers.values) {
      assembler.dispose();
    }
  }
}
```

## Performance Considerations

### 1. 内存管理
- **懒加载流**: StreamManager 只在首次订阅时创建流，节省内存
- **超时清理**: 分帧数据超时 5 秒自动清理，避免内存泄漏
- **设备隔离**: 每个设备独立的流和 assembler，互不影响

### 2. 线程安全
- **单线程模型**: Dart 使用单线程 + Event Loop，无需加锁
- **异步 ACK**: 使用 fire-and-forget 模式，避免阻塞数据流

### 3. 数据吞吐优化
- **批量确认**: 分帧数据接收完整后才发送一次 ACK
- **无延时 ACK**: 不等待 ACK 响应，立即处理下一个数据包
- **异常隔离**: 单个数据流解析失败不影响其他流

## Testing Strategy

### 1. Unit Tests

```dart
group('MeasurementResult', () {
  test('should parse heart rate result correctly', () {
    final bytes = [
      0x00, // type=HR
      0x4B, // hr=75
      0x01, // item2p5
      0x00, // info: success, green light, time synced, conf=0
      // ... HRV 数据
    ];

    final result = MeasurementResult.fromBytes(bytes);
    expect(result.type, 0x00);
    expect(result.hr, 75);
    expect(result.measurementSuccess, true);
    expect(result.isGreenLight, true);
  });

  test('should throw on invalid type', () {
    final bytes = [0xFF]; // invalid type
    expect(() => MeasurementResult.fromBytes(bytes), throwsArgumentError);
  });
});

group('FrameAssembler', () {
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

  test('should handle out-of-order frames', () {
    final assembler = FrameAssembler(packCount: 1, frameTotal: 3, timeout: Duration(seconds: 5), onTimeout: () {});

    assembler.addFrame(2, [7, 8, 9]); // 最后一帧先到
    assembler.addFrame(0, [1, 2, 3]); // 第一帧
    assembler.addFrame(1, [4, 5, 6]); // 中间帧

    expect(assembler.reassemble(), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
  });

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
});
```

### 2. Integration Tests

```dart
testWidgets('should receive measurement result after starting measurement', (tester) async {
  final device = await setupTestDevice();

  // 启动心率测量
  await device.measurementManager.startHeartRateMeasurement(device.id);

  // 监听实时测量结果
  final results = <MeasurementResult>[];
  device.realtimeDataManager.getMeasurementResultStream(device.id).listen(results.add);

  // 模拟设备上报数据
  await simulateDeviceResponse(device.id, [
    0x15, // Type
    0x00, // type=HR
    0x4B, // hr=75
    // ...
  ]);

  await tester.pumpAndSettle();

  expect(results.length, 1);
  expect(results[0].hr, 75);
});
```

## Migration Path

### Phase 1: Core Streams (MVP)
- 实现 RealtimeDataManager 基础框架
- 实现 0x15, 0x42 流（无分帧）
- 在 AlloopDevice 中暴露 API

### Phase 2: Factory Streams
- 实现 FrameAssembler
- 实现 0x12, 0x13 流（分帧）
- 实现 0x16, 0x17 流（工厂验证）

### Phase 3: Extension Streams (Optional)
- 实现 0x14, 0x18 流（Gyro, Quaternion）

## Open Design Questions

1. **分帧数据的内存上限**
   - 当前设计：无限制，依赖超时清理
   - 改进方向：设置最大缓存 PackCount 数量（如最多缓存 5 个未完成的分帧数据）

2. **ACK 失败重试策略**
   - 当前设计：fire-and-forget，不重试
   - 改进方向：记录失败次数，超过阈值告警

3. **数据流暂停/恢复机制**
   - 当前设计：无暂停机制
   - 改进方向：提供 `pauseStream()` / `resumeStream()` API（较低优先级）

---

**Design Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
