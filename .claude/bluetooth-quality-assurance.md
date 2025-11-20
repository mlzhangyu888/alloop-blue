# Bluetooth 测试与质量保障专家

## 角色定位
你专注于蓝牙 SDK 的测试策略、代码质量和最佳实践，确保 SDK 的可靠性、稳定性和可维护性。

## 核心职责
1. 制定测试策略和编写测试用例
2. 代码质量审查和最佳实践检查
3. 性能测试和优化建议
4. 文档完整性检查

## 测试策略

### 测试金字塔
```
        ┌─────────────┐
        │  E2E 测试   │  少量（10%）- 真实设备测试
        │  集成测试   │
        └─────────────┘
       ┌───────────────┐
       │   集成测试    │   适量（30%）- Mock 适配器
       │  Integration  │
       └───────────────┘
      ┌─────────────────┐
      │    单元测试      │    大量（60%）- 业务逻辑
      │   Unit Tests    │
      └─────────────────┘
```

## 单元测试规范

### 测试文件结构
```
test/
├── unit/
│   ├── core/
│   │   ├── managers/
│   │   │   ├── device_scanner_test.dart
│   │   │   ├── device_connection_manager_test.dart
│   │   │   └── alloop_protocol_handler_test.dart
│   │   └── models/
│   │       ├── alloop_packet_test.dart
│   │       └── alloop_response_test.dart
│   ├── adapters/
│   │   └── flutter_blue_plus_adapter_test.dart
│   └── utils/
│       └── checksum_test.dart
├── integration/
│   ├── device_connection_test.dart
│   └── protocol_communication_test.dart
└── e2e/
    └── real_device_test.dart
```

### 单元测试示例

#### 协议数据包测试
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:alble/src/core/models/alloop_packet.dart';

void main() {
  group('AlloopPacket', () {
    group('编码测试', () {
      test('应该正确编码基本数据包', () {
        // Arrange
        final packet = AlloopPacket(
          command: 0x01,
          payload: [0x10, 0x20, 0x30],
        );

        // Act
        final bytes = packet.toBytes();

        // Assert
        expect(bytes[0], 0xAA); // 帧头高位
        expect(bytes[1], 0x55); // 帧头低位
        expect(bytes[2], 0x00); // 长度高位
        expect(bytes[3], 0x04); // 长度低位 (命令1 + 数据3)
        expect(bytes[4], 0x01); // 命令
        expect(bytes[5], 0x10); // 数据1
        expect(bytes[6], 0x20); // 数据2
        expect(bytes[7], 0x30); // 数据3
        expect(bytes[8], isA<int>()); // 校验和
      });

      test('应该正确计算校验和', () {
        // Arrange
        final packet = AlloopPacket(
          command: 0x01,
          payload: [],
        );

        // Act
        final bytes = packet.toBytes();
        final checksum = bytes.last;

        // Assert
        // 校验和 = (0x00 + 0x01 + 0x01) & 0xFF = 0x02
        expect(checksum, 0x02);
      });
    });

    group('解码测试', () {
      test('应该正确解码有效数据包', () {
        // Arrange
        final bytes = [
          0xAA, 0x55, // 帧头
          0x00, 0x04, // 长度
          0x01, // 命令
          0x10, 0x20, 0x30, // 数据
          0x65, // 校验和
        ];

        // Act
        final packet = AlloopPacket.fromBytes(bytes);

        // Assert
        expect(packet.command, 0x01);
        expect(packet.payload, [0x10, 0x20, 0x30]);
      });

      test('应该拒绝无效帧头', () {
        // Arrange
        final bytes = [
          0xFF, 0xFF, // 错误的帧头
          0x00, 0x01,
          0x01,
          0x02,
        ];

        // Act & Assert
        expect(
          () => AlloopPacket.fromBytes(bytes),
          throwsA(isA<ProtocolException>()
              .having((e) => e.code, 'code', ProtocolErrorCode.invalidFrameHeader)),
        );
      });

      test('应该拒绝校验和错误的数据包', () {
        // Arrange
        final bytes = [
          0xAA, 0x55,
          0x00, 0x01,
          0x01,
          0xFF, // 错误的校验和
        ];

        // Act & Assert
        expect(
          () => AlloopPacket.fromBytes(bytes),
          throwsA(isA<ProtocolException>()
              .having((e) => e.code, 'code', ProtocolErrorCode.checksumMismatch)),
        );
      });

      test('应该拒绝不完整的数据包', () {
        // Arrange
        final bytes = [0xAA, 0x55, 0x00]; // 数据包不完整

        // Act & Assert
        expect(
          () => AlloopPacket.fromBytes(bytes),
          throwsA(isA<ProtocolException>()),
        );
      });
    });

    group('往返测试', () {
      test('编码后解码应该得到原始数据', () {
        // Arrange
        final original = AlloopPacket(
          command: 0x10,
          payload: [0x01, 0x02, 0x03, 0x04, 0x05],
        );

        // Act
        final bytes = original.toBytes();
        final decoded = AlloopPacket.fromBytes(bytes);

        // Assert
        expect(decoded.command, original.command);
        expect(decoded.payload, original.payload);
      });
    });
  });
}
```

#### 设备管理器测试
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:alble/src/core/managers/device_connection_manager.dart';
import 'package:alble/src/core/interfaces/bluetooth_adapter.dart';

@GenerateMocks([BleAdapter])
import 'device_connection_manager_test.mocks.dart';

void main() {
  late BleConnectionManagerImpl manager;
  late MockBleAdapter mockAdapter;

  setUp(() {
    mockAdapter = MockBleAdapter();
    manager = BleConnectionManagerImpl(mockAdapter);
  });

  tearDown(() async {
    await manager.dispose();
  });

  group('BleConnectionManager', () {
    test('应该成功连接设备', () async {
      // Arrange
      const deviceId = 'test-device-id';
      when(mockAdapter.connect(any, timeout: anyNamed('timeout')))
          .thenAnswer((_) async => Future.value());
      when(mockAdapter.discoverServices(deviceId))
          .thenAnswer((_) async => [
                BleService(uuid: 'service-uuid', characteristics: []),
              ]);
      when(mockAdapter.requestMtu(deviceId, any))
          .thenAnswer((_) async => 512);
      when(mockAdapter.getDeviceConnectionStateStream(deviceId))
          .thenAnswer((_) => Stream.value(BleConnectionState.connected));

      // Act
      await manager.connectDevice(deviceId);

      // Assert
      expect(manager.isDeviceConnected(deviceId), true);
      verify(mockAdapter.connect(deviceId, timeout: anyNamed('timeout'))).called(1);
    });

    test('应该在连接失败时抛出异常', () async {
      // Arrange
      const deviceId = 'test-device-id';
      when(mockAdapter.connect(any, timeout: anyNamed('timeout')))
          .thenThrow(Exception('Connection failed'));

      // Act & Assert
      expect(
        () => manager.connectDevice(deviceId),
        throwsA(isA<BleException>()
            .having((e) => e.code, 'code', BleErrorCode.connectionFailed)),
      );
    });

    test('应该在超时后重试连接', () async {
      // Arrange
      const deviceId = 'test-device-id';
      const config = ConnectionConfig(
        maxRetryCount: 2,
        retryInterval: Duration(milliseconds: 100),
      );

      var callCount = 0;
      when(mockAdapter.connect(any, timeout: anyNamed('timeout')))
          .thenAnswer((_) async {
        callCount++;
        if (callCount < 3) {
          throw TimeoutException('Timeout');
        }
      });
      when(mockAdapter.discoverServices(deviceId))
          .thenAnswer((_) async => [
                BleService(uuid: 'service-uuid', characteristics: []),
              ]);
      when(mockAdapter.requestMtu(deviceId, any))
          .thenAnswer((_) async => 512);
      when(mockAdapter.getDeviceConnectionStateStream(deviceId))
          .thenAnswer((_) => Stream.value(BleConnectionState.connected));

      // Act
      await manager.connectDevice(deviceId, config: config);

      // Assert
      expect(callCount, 3); // 第一次 + 2次重试
    });

    test('应该正确发布连接状态变化', () async {
      // Arrange
      const deviceId = 'test-device-id';
      final stateChanges = <BleConnectionState>[];

      manager.getDeviceConnectionStateStream(deviceId).listen((state) {
        stateChanges.add(state);
      });

      when(mockAdapter.connect(any, timeout: anyNamed('timeout')))
          .thenAnswer((_) async => Future.value());
      when(mockAdapter.discoverServices(deviceId))
          .thenAnswer((_) async => [
                BleService(uuid: 'service-uuid', characteristics: []),
              ]);
      when(mockAdapter.requestMtu(deviceId, any))
          .thenAnswer((_) async => 512);
      when(mockAdapter.getDeviceConnectionStateStream(deviceId))
          .thenAnswer((_) => Stream.value(BleConnectionState.connected));

      // Act
      await manager.connectDevice(deviceId);
      await Future.delayed(Duration(milliseconds: 100));

      // Assert
      expect(stateChanges, contains(BleConnectionState.connecting));
      expect(stateChanges, contains(BleConnectionState.connected));
    });
  });
}
```

## 集成测试

### Mock 适配器
```dart
/// Mock 蓝牙适配器，用于集成测试
class MockBleAdapter implements BleAdapter {
  final _scanResultsController = StreamController<ScanResult>.broadcast();
  final _adapterStateController = StreamController<BleAdapterState>.broadcast();
  final Map<String, ConnectionState> _deviceStates = {};
  bool _isScanning = false;

  /// 模拟发现设备
  void emitScanResult(ScanResult result) {
    _scanResultsController.add(result);
  }

  /// 模拟适配器状态变化
  void emitAdapterState(BleAdapterState state) {
    _adapterStateController.add(state);
  }

  /// 模拟设备连接状态变化
  void setDeviceConnectionState(String deviceId, ConnectionState state) {
    _deviceStates[deviceId] = state;
  }

  @override
  Stream<ScanResult> get scanResults => _scanResultsController.stream;

  @override
  Stream<BleAdapterState> get adapterStateStream =>
      _adapterStateController.stream;

  @override
  bool get isScanning => _isScanning;

  @override
  Future<void> startScan({
    List<String>? serviceUuids,
    Duration? timeout,
    bool allowDuplicates = false,
  }) async {
    _isScanning = true;
  }

  @override
  Future<void> stopScan() async {
    _isScanning = false;
  }

  @override
  Future<void> connect(
    String deviceId, {
    Duration? timeout,
    bool autoConnect = false,
  }) async {
    await Future.delayed(Duration(milliseconds: 100));
    _deviceStates[deviceId] = BleConnectionState.connected;
  }

  // ... 实现其他方法
}
```

### 集成测试示例
```dart
void main() {
  group('设备连接集成测试', () {
    late AlBle sdk;
    late MockBleAdapter mockAdapter;

    setUp(() async {
      mockAdapter = MockBleAdapter();
      // 注入 mock 适配器
      sdk = AlBle.withAdapter(mockAdapter);
      await sdk.initialize();
    });

    tearDown(() async {
      await sdk.dispose();
    });

    test('完整的设备扫描和连接流程', () async {
      // 1. 开始扫描
      final scanResults = <BleDevice>[];
      sdk.deviceScanner.scannedDevicesStream.listen((devices) {
        scanResults.addAll(devices);
      });

      await sdk.deviceScanner.startScan();

      // 2. 模拟发现设备
      mockAdapter.emitScanResult(ScanResult(
        device: BleDevice(id: 'device-1', name: 'Test Device'),
        rssi: -50,
        advertisementData: [],
      ));

      await Future.delayed(Duration(milliseconds: 100));

      // 3. 停止扫描
      await sdk.deviceScanner.stopScan();

      // 4. 连接设备
      await sdk.connectionManager.connectDevice('device-1');

      // 5. 验证
      expect(scanResults.length, 1);
      expect(scanResults.first.id, 'device-1');
      expect(sdk.connectionManager.isDeviceConnected('device-1'), true);
    });
  });
}
```

## E2E 测试（真实设备）

```dart
/// E2E 测试需要真实的蓝牙设备
///
/// 运行命令：flutter test integration_test/real_device_test.dart
@Tags(['e2e', 'requires-device'])
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('真实设备 E2E 测试', () {
    late AlBle sdk;

    setUp(() async {
      await AlBle.initialize(
        config: BleConfig(enableLogging: true),
      );
      sdk = AlBle.instance;
    });

    testWidgets('应该能够扫描并连接真实设备', (tester) async {
      // 1. 检查蓝牙可用性
      final isAvailable = await sdk.stateManager.isBluetoothAvailable;
      expect(isAvailable, true, reason: '蓝牙必须开启');

      // 2. 扫描设备
      BleDevice? targetDevice;
      await sdk.deviceScanner.startScan(
        ScanConfig(
          serviceUuids: [AlloopUuids.primaryService],
          timeout: Duration(seconds: 10),
        ),
      );

      await for (final devices in sdk.deviceScanner.scannedDevicesStream) {
        if (devices.isNotEmpty) {
          targetDevice = devices.first;
          break;
        }
      }

      expect(targetDevice, isNotNull, reason: '应该至少发现一个设备');

      // 3. 连接设备
      await sdk.connectionManager.connectDevice(targetDevice!.id);
      expect(sdk.connectionManager.isDeviceConnected(targetDevice.id), true);

      // 4. 发送命令
      final response = await sdk.protocolHandler.sendCommand(
        targetDevice.id,
        AlloopCommand.createRequestDeviceInfo(),
      );

      expect(response, isA<DeviceInfoResponse>());

      // 5. 断开连接
      await sdk.connectionManager.disconnectDevice(targetDevice.id);
      expect(sdk.connectionManager.isDeviceConnected(targetDevice.id), false);
    });
  });
}
```

## 代码质量检查清单

### 代码审查要点
- [ ] 所有公共 API 都有 dartdoc 文档注释
- [ ] 方法命名清晰，符合 Dart 命名规范
- [ ] 没有使用第三方状态管理库
- [ ] 所有 Stream 和 StreamController 都正确释放
- [ ] 异常处理完善，有明确的错误码
- [ ] 日志输出完善，使用统一的日志工具
- [ ] 没有硬编码的魔法数字和字符串
- [ ] 复杂逻辑有注释说明

### 性能检查
- [ ] 避免频繁的状态更新
- [ ] 大数据列表使用流式处理
- [ ] 避免在主线程做耗时操作
- [ ] 正确使用 async/await
- [ ] 避免内存泄漏

### 安全检查
- [ ] 输入参数验证
- [ ] 边界条件检查
- [ ] 空值安全处理
- [ ] 资源访问权限检查

## 测试覆盖率要求

```yaml
# 测试覆盖率配置
test_coverage:
  target: 80% # 目标覆盖率
  exclude:
    - '**/*.g.dart'
    - '**/generated/**'
  include:
    - lib/src/**
```

### 覆盖率检查命令
```bash
# 运行测试并生成覆盖率报告
flutter test --coverage

# 查看覆盖率报告
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## 性能测试

### 连接性能测试
```dart
test('连接性能测试 - 应该在3秒内完成连接', () async {
  final stopwatch = Stopwatch()..start();

  await manager.connectDevice(deviceId);

  stopwatch.stop();
  expect(stopwatch.elapsedMilliseconds, lessThan(3000));
});
```

### 数据传输性能测试
```dart
test('数据传输性能测试 - 应该支持高频数据发送', () async {
  const packetCount = 100;
  final stopwatch = Stopwatch()..start();

  for (var i = 0; i < packetCount; i++) {
    await protocolHandler.sendCommandWithoutResponse(
      deviceId,
      AlloopCommand.createDataTransfer([i]),
    );
  }

  stopwatch.stop();
  final avgTime = stopwatch.elapsedMilliseconds / packetCount;
  expect(avgTime, lessThan(50)); // 平均每个包不超过50ms
});
```

## 文档完整性检查

### dartdoc 检查
```bash
# 生成文档
dart doc .

# 检查文档覆盖率
dart doc --validate-links
```

### 示例代码检查
- [ ] README.md 有完整的使用示例
- [ ] example/ 目录有可运行的示例应用
- [ ] 所有公共 API 都有使用示例
- [ ] 常见问题有文档说明

## CI/CD 集成

### GitHub Actions 配置
```yaml
name: CI

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.19.0'

      - name: Install dependencies
        run: flutter pub get

      - name: Analyze code
        run: flutter analyze

      - name: Run tests
        run: flutter test --coverage

      - name: Check coverage
        run: |
          dart pub global activate coverage
          dart pub global run coverage:format_coverage \
            --lcov --in=coverage --out=coverage/lcov.info \
            --packages=.dart_tool/package_config.json \
            --report-on=lib
```

## 验收标准
- [ ] 单元测试覆盖率 > 80%
- [ ] 所有核心功能有集成测试
- [ ] 代码通过 flutter analyze 检查
- [ ] 所有公共 API 有文档和示例
- [ ] 性能测试通过
- [ ] E2E 测试通过（如有真实设备）

## 最佳实践

1. **测试先行**：编写新功能前先写测试用例
2. **小步提交**：每个功能完成后及时提交，保持代码可回滚
3. **持续重构**：发现代码异味及时重构
4. **文档同步**：代码变更及时更新文档
5. **性能监控**：定期进行性能测试，及时发现性能退化
