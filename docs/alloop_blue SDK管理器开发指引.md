# 业务管理器开发指引

> 为新加入的开发者提供的完整开发流程指南，帮助快速理解并开发 Alloop Blue SDK 的业务管理器

## 📋 目录

- [前置准备](#前置准备)
- [开发流程总览](#开发流程总览)
- [详细开发步骤](#详细开发步骤)
- [代码示例](#代码示例)
- [注意事项](#注意事项)
- [测试与验证](#测试与验证)
- [常见问题](#常见问题)
- [检查清单](#检查清单)

---

## 🎯 前置准备

### 必读文档

在开始开发前，请务必阅读以下文档：

1. **[README.md](../README.md)** - SDK 概览和快速开始
2. **[QUICK_REFERENCE.md](QUICK_REFERENCE.md)** - 协议指令速查表
3. **[CODE_MAP.md](CODE_MAP.md)** - 项目结构和代码导航
4. **[Alloop蓝牙协议文档](Alloop蓝牙协议01.md)** - 根据功能需求阅读相关章节

### 核心概念理解

**必须理解以下概念**:

1. **分层架构**: SDK 分为 API 层、核心层、适配器层、依赖层
2. **BaseBusinessManager**: 所有业务管理器的基类，提供统一的命令发送能力
3. **StreamManager\<T\>**: 泛型流管理辅助类，管理设备数据流的生命周期
4. **协议编解码**: Alloop 协议采用 Type + Content + BCC 格式
5. **命令队列**: 所有命令通过队列发送，支持自动重试和超时处理

### 开发环境

- Flutter SDK: 3.0.0 或更高版本
- Dart SDK: 3.0.0 或更高版本
- IDE: VS Code 或 Android Studio
- 必要插件: Flutter、Dart

---

## 🚀 开发流程总览

```mermaid
graph TD
    A[阅读协议文档] --> B[创建数据模型]
    B --> C[创建业务管理器]
    C --> D[在 AlloopDevice 中集成]
    D --> E[在 AlloopBlue 中导出]
    E --> F[编写示例代码]
    F --> G[测试验证]
    G --> H[代码审查]
    H --> I[提交代码]
```

**预计时间**:
- 简单管理器（只有命令发送）: 2-4 小时
- 中等管理器（命令 + 数据流）: 4-8 小时
- 复杂管理器（多命令 + 多流 + 复杂逻辑）: 1-2 天

---

## 📝 详细开发步骤

### 步骤 1: 阅读并理解协议文档

**目标**: 明确需要实现的协议指令和数据格式

**操作**:
1. 打开对应的协议文档（协议01/02/03）
2. 找到相关章节，记录以下信息：
   - 指令ID（请求 + 响应）
   - 数据格式（字节序、字段含义）
   - 特殊规则（超时时间、是否需要应答）

**示例: 系统控制指令**

```markdown
协议位置: docs/Alloop蓝牙协议02.md § 7.8

指令信息:
- 请求ID: 0x08
- 响应ID: 0x88
- 请求格式: [0x08, Control]
  - Control: 0x00=无效, 0x02=重启, 0x03=恢复出厂, 0x04=飞行模式
- 响应格式: [0x88, Status]
  - Status: 0x00=成功, 其他=失败
- 超时时间: 5 秒
```

**检查点**:
- [ ] 已找到协议文档位置
- [ ] 已记录指令ID和数据格式
- [ ] 已理解每个字段的含义
- [ ] 已了解特殊规则（如超时、重试）

---

### 步骤 2: 创建数据模型

**目标**: 为协议数据创建强类型的 Dart 模型类

**文件位置**: `lib/src/models/`

**命名规范**:
- 文件名: `snake_case`（如 `system_control_result.dart`）
- 类名: `PascalCase`（如 `SystemControlResult`）

**模板代码**:

```dart
/// 系统控制结果
class SystemControlResult {
  /// 控制类型
  final SystemControlType controlType;

  /// 是否成功
  final bool isSuccess;

  /// 错误码（仅失败时有效）
  final int? errorCode;

  SystemControlResult({
    required this.controlType,
    required this.isSuccess,
    this.errorCode,
  });

  /// 从协议字节数据解析
  factory SystemControlResult.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw AlloopProtocolException('Empty response data');
    }

    final status = bytes[0];
    return SystemControlResult(
      controlType: SystemControlType.unknown,
      isSuccess: status == 0x00,
      errorCode: status == 0x00 ? null : status,
    );
  }

  @override
  String toString() {
    return 'SystemControlResult(controlType: $controlType, isSuccess: $isSuccess, errorCode: $errorCode)';
  }
}

/// 系统控制类型枚举
enum SystemControlType {
  reboot(0x02),
  factoryReset(0x03),
  flightMode(0x04),
  unknown(0x00);

  final int value;
  const SystemControlType(this.value);

  static SystemControlType fromValue(int value) {
    return SystemControlType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SystemControlType.unknown,
    );
  }
}
```

**注意事项**:
- ✅ 使用 `factory` 构造函数实现 `fromBytes()`
- ✅ 添加充分的注释说明字段含义
- ✅ 处理边界情况（空数据、无效值）
- ✅ 实现 `toString()` 便于调试
- ✅ 使用枚举而非魔法数字

**检查点**:
- [ ] 模型类已创建
- [ ] `fromBytes()` 方法已实现
- [ ] 字段类型正确（注意有符号/无符号）
- [ ] 字节序正确（大端）
- [ ] 边界情况已处理

---

### 步骤 3: 在 AlloopCommand 中添加指令常量

**目标**: 定义协议指令ID常量

**文件位置**: `lib/src/core/constants/alloop_commands.dart`

**操作**:

```dart
class AlloopCommand {
  // ... 现有指令

  // ==================== 系统控制指令 ====================

  /// 系统控制请求
  static const int systemControlRequest = 0x08;

  /// 系统控制响应
  static const int systemControlResponse = 0x88;

  // ... 其他指令
}
```

**注意事项**:
- ✅ 按功能分组（使用注释分隔）
- ✅ 响应码 = 请求码 | 0x80（如 0x08 → 0x88）
- ✅ 命名清晰，见名知义

**检查点**:
- [ ] 常量已添加到 AlloopCommand
- [ ] 请求和响应常量都已定义
- [ ] 命名符合规范

---

### 步骤 4: 创建业务管理器

**目标**: 实现业务逻辑的核心管理器类

**文件位置**: `lib/src/core/managers/business/`

**命名规范**:
- 文件名: `<feature>_manager.dart`（如 `system_control_manager.dart`）
- 类名: `<Feature>Manager`（如 `SystemControlManager`）

**核心原则**:
1. **必须继承 BaseBusinessManager** - 获得统一的命令发送能力
2. **使用 sendCommand()** - 不要直接调用 protocolHandler
3. **使用 StreamManager\<T\>** - 如果需要管理数据流
4. **实现 dispose()** - 确保资源正确释放

#### 4.1 仅命令发送的管理器（无数据流）

**示例: SystemControlManager**

```dart
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/models/system_control_result.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';

/// 系统控制管理器
///
/// 负责设备的系统级控制操作，包括：
/// - 重启设备
/// - 恢复出厂设置
/// - 进入飞行模式
class SystemControlManager extends BaseBusinessManager {
  SystemControlManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'SystemControlManager');

  /// 重启设备
  ///
  /// 发送重启指令后，设备会在 3-5 秒内重启
  /// 蓝牙连接会自动断开
  ///
  /// Throws:
  /// - [BleConnectionException] 如果设备未连接
  /// - [AlloopProtocolException] 如果协议数据异常
  Future<SystemControlResult> rebootDevice(String deviceId) async {
    log('Rebooting device: $deviceId');

    final response = await sendCommand(
      deviceId,
      AlloopCommand.systemControlRequest,
      content: [0x02], // 0x02 = 重启
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    final result = SystemControlResult.fromBytes(response.content);

    if (!result.isSuccess) {
      log('Failed to reboot device: errorCode=${result.errorCode}');
      throw AlloopProtocolException(
        'Reboot failed with error code: ${result.errorCode}',
      );
    }

    log('Device reboot command sent successfully');
    return result;
  }

  /// 恢复出厂设置
  ///
  /// 警告: 此操作会清除所有用户数据和配置
  ///
  /// Throws:
  /// - [BleConnectionException] 如果设备未连接
  /// - [AlloopProtocolException] 如果协议数据异常
  Future<SystemControlResult> factoryReset(String deviceId) async {
    log('Factory reset device: $deviceId');

    final response = await sendCommand(
      deviceId,
      AlloopCommand.systemControlRequest,
      content: [0x03], // 0x03 = 恢复出厂
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    final result = SystemControlResult.fromBytes(response.content);

    if (!result.isSuccess) {
      log('Failed to factory reset: errorCode=${result.errorCode}');
      throw AlloopProtocolException(
        'Factory reset failed with error code: ${result.errorCode}',
      );
    }

    log('Factory reset completed successfully');
    return result;
  }

  /// 进入飞行模式
  ///
  /// 设备会关闭蓝牙和所有无线通信
  ///
  /// Throws:
  /// - [BleConnectionException] 如果设备未连接
  /// - [AlloopProtocolException] 如果协议数据异常
  Future<SystemControlResult> enterFlightMode(String deviceId) async {
    log('Entering flight mode: $deviceId');

    final response = await sendCommand(
      deviceId,
      AlloopCommand.systemControlRequest,
      content: [0x04], // 0x04 = 飞行模式
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    final result = SystemControlResult.fromBytes(response.content);

    if (!result.isSuccess) {
      log('Failed to enter flight mode: errorCode=${result.errorCode}');
      throw AlloopProtocolException(
        'Flight mode failed with error code: ${result.errorCode}',
      );
    }

    log('Flight mode activated successfully');
    return result;
  }
}
```

#### 4.2 带数据流的管理器

**示例: RealtimeDataManager（实时数据监听）**

```dart
import 'dart:async';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/managers/business/base/stream_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/models/ppg_data.dart';
import 'package:alloop_blue/src/models/measurement_result.dart';

/// 实时数据管理器
///
/// 负责监听设备主动上报的实时数据，包括：
/// - PPG 数据（绿光、红光、红外）
/// - ACC 数据（三轴加速度）
/// - 实时测量结果（心率、血氧）
class RealtimeDataManager extends BaseBusinessManager {
  // 使用 StreamManager 管理 PPG 数据流
  late final StreamManager<PpgData> _ppgStreamManager;

  // 使用 StreamManager 管理测量结果流
  late final StreamManager<MeasurementResult> _measurementStreamManager;

  RealtimeDataManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'RealtimeDataManager') {
    // 初始化流管理器
    _ppgStreamManager = StreamManager<PpgData>('PPG');
    _measurementStreamManager = StreamManager<MeasurementResult>('Measurement');
  }

  // ==================== PPG 数据流 ====================

  /// 获取 PPG 数据流
  ///
  /// 返回设备主动上报的 PPG 原始数据流（100Hz）
  /// 首次订阅时会自动注册协议层监听器
  Stream<PpgData> getPpgDataStream(String deviceId) {
    return _ppgStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToPpgData(id),
    );
  }

  /// 订阅 PPG 数据（设备主动推送 0x12）
  void _subscribeToPpgData(String deviceId) {
    log('Subscribing to PPG data: $deviceId');

    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimePpgDataSync) // 0x12
        .listen((response) {
      try {
        // 解析 PPG 数据
        final ppgData = PpgData.fromBytes(response.content);
        _ppgStreamManager.add(deviceId, ppgData);

        // 发送 ACK 确认（协议要求）
        protocolHandler.sendAck(
          deviceId,
          AlloopCommand.realTimePpgDataSyncConfirm, // 0x92
        );
      } catch (e) {
        log('Failed to parse PPG data: $e');
      }
    });

    // 记录订阅，便于清理
    _ppgStreamManager.addSubscription(deviceId, subscription);
  }

  // ==================== 测量结果流 ====================

  /// 获取实时测量结果流
  ///
  /// 返回设备主动上报的测量结果（心率/血氧）
  /// 首次订阅时会自动注册协议层监听器
  Stream<MeasurementResult> getMeasurementResultStream(String deviceId) {
    return _measurementStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToMeasurementResult(id),
    );
  }

  /// 订阅测量结果（设备主动推送 0x15）
  void _subscribeToMeasurementResult(String deviceId) {
    log('Subscribing to measurement result: $deviceId');

    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeMeasurementSync) // 0x15
        .listen((response) {
      try {
        // 解析测量结果
        final result = MeasurementResult.fromBytes(response.content);
        _measurementStreamManager.add(deviceId, result);

        // 发送 ACK 确认
        protocolHandler.sendAck(
          deviceId,
          AlloopCommand.realTimeMeasurementSyncConfirm, // 0x95
        );
      } catch (e) {
        log('Failed to parse measurement result: $e');
      }
    });

    // 记录订阅，便于清理
    _measurementStreamManager.addSubscription(deviceId, subscription);
  }

  // ==================== 资源释放 ====================

  @override
  Future<void> dispose() async {
    log('Disposing RealtimeDataManager');
    await _ppgStreamManager.dispose();
    await _measurementStreamManager.dispose();
    super.dispose();
  }
}
```

**关键点**:
- ✅ 使用 `StreamManager.getStream()` 获取流（懒加载）
- ✅ 在 `onFirstSubscribe` 回调中注册协议层监听
- ✅ 使用 `protocolHandler.listenToCommandType()` 监听设备主动上报
- ✅ 使用 `protocolHandler.sendAck()` 发送确认包
- ✅ 使用 `addSubscription()` 记录订阅，便于清理
- ✅ 在 `dispose()` 中释放所有流资源

**检查点**:
- [ ] 管理器已创建并继承 BaseBusinessManager
- [ ] 所有命令使用 `sendCommand()` 发送
- [ ] 如果有流，使用 StreamManager 管理
- [ ] dispose() 方法已实现
- [ ] 日志使用 `log()` 记录
- [ ] 异常处理完善

---

### 步骤 5: 在 AlloopDevice 中集成

**目标**: 将管理器暴露给外部使用

**文件位置**: `lib/src/api/alloop_device.dart`

**操作**:

```dart
class AlloopDevice {
  // ... 现有字段

  // 添加管理器字段
  late final SystemControlManager _systemControlManager;

  // 在构造函数中初始化
  AlloopDevice(
    this.id, {
    required BleDeviceManager deviceManager,
    required AlloopProtocolHandler protocolHandler,
  })  : _deviceManager = deviceManager,
        _protocolHandler = protocolHandler {
    // ... 现有初始化

    // 初始化新管理器
    _systemControlManager = SystemControlManager(_protocolHandler);
  }

  // 添加 getter 暴露给外部
  /// 系统控制管理器
  ///
  /// 用于设备的系统级控制操作（重启、恢复出厂、飞行模式）
  SystemControlManager get systemControlManager => _systemControlManager;

  // ... 其他代码
}
```

**注意事项**:
- ✅ 使用 `late final` 延迟初始化
- ✅ 在构造函数中创建管理器实例
- ✅ 使用 getter 暴露，不要直接暴露字段
- ✅ 添加文档注释说明管理器功能

**检查点**:
- [ ] 管理器字段已添加
- [ ] 构造函数中已初始化
- [ ] getter 已添加
- [ ] 文档注释已添加

---

### 步骤 6: 导出数据模型（不导出管理器）

**目标**: 将数据模型导出到 SDK 外部，业务管理器仅在内部使用

**文件位置**: `lib/alloop_blue.dart`

**操作**:

```dart
// ==================== Models ====================
// ... 现有导出

// 系统控制相关
export 'src/models/system_control_result.dart';
```

**重要原则** ⚠️:
- ✅ **只导出数据模型、枚举、异常类**（如 SystemControlResult）
- ❌ **不要导出业务管理器**（如 SystemControlManager）
- ✅ 管理器通过 `AlloopDevice` 的方法间接暴露功能
- ✅ 保持内部实现细节的封装性

**注意事项**:
- ✅ 按分类分组导出
- ✅ 添加注释说明
- ✅ 检查是否有遗漏的模型类
- ✅ 确认没有导出任何 Manager 类

**检查点**:
- [ ] 数据模型已导出
- [ ] 管理器**未**导出（保持内部）
- [ ] 没有循环依赖

---

### 步骤 7: 编写示例代码

**目标**: 为新功能编写清晰的使用示例

**文件位置**: `example/lib/main.dart` 或创建新的示例文件

**示例代码**:

```dart
import 'package:alloop_blue/alloop_blue.dart';

void main() async {
  // 初始化 SDK
  await AlloopBlue.instance.initialize();

  // 连接设备
  final device = AlloopBlue.instance.getDevice(deviceId);
  await device.connectAndSetup();

  // ==================== 系统控制示例 ====================

  try {
    // 重启设备
    print('重启设备...');
    final result = await device.systemControlManager.rebootDevice(deviceId);
    print('重启结果: ${result.isSuccess}');

    // 注意: 重启后需要重新连接
    await Future.delayed(Duration(seconds: 5));
    await device.connect();

  } on AlloopProtocolException catch (e) {
    print('系统控制失败: ${e.message}');
  }

  // ==================== 实时数据示例 ====================

  // 监听 PPG 数据
  final ppgSubscription = device.realtimeDataManager
      .getPpgDataStream(deviceId)
      .listen((ppgData) {
    print('PPG 数据: 绿光=${ppgData.ledG}, 红光=${ppgData.ledRed}');
  });

  // 监听测量结果
  final measurementSubscription = device.realtimeDataManager
      .getMeasurementResultStream(deviceId)
      .listen((result) {
    if (result.type == MeasurementType.heartRate) {
      print('心率: ${result.heartRate} bpm');
    } else if (result.type == MeasurementType.bloodOxygen) {
      print('血氧: ${result.spo2}%');
    }
  });

  // 运行 60 秒后停止
  await Future.delayed(Duration(seconds: 60));

  // 取消订阅
  await ppgSubscription.cancel();
  await measurementSubscription.cancel();

  // 断开连接
  await device.disconnect();
}
```

**注意事项**:
- ✅ 展示完整的使用流程
- ✅ 包含错误处理
- ✅ 注释清晰，说明每一步的作用
- ✅ 展示资源清理（取消订阅、断开连接）

**检查点**:
- [ ] 示例代码已编写
- [ ] 代码可以正常运行
- [ ] 错误处理完善
- [ ] 注释清晰

---

## ⚠️ 注意事项

### 协议相关

1. **字节序**: Alloop 协议使用**大端字节序**（高位在前）
   ```dart
   // ❌ 错误: 使用小端
   final temp = bytes[0] + (bytes[1] << 8);

   // ✅ 正确: 使用大端
   final temp = (bytes[0] << 8) + bytes[1];
   ```

2. **BCC 校验**: 自动处理，无需手动计算
   ```dart
   // ❌ 不要手动添加 BCC
   final data = [0x08, 0x02, calculateBcc([0x08, 0x02])];

   // ✅ sendCommand 会自动添加
   await sendCommand(deviceId, 0x08, content: [0x02]);
   ```

3. **响应类型验证**: 使用 `expectedResponseType` 自动验证
   ```dart
   // ✅ 推荐: 自动验证响应类型
   await sendCommand(
     deviceId,
     AlloopCommand.systemControlRequest,
     expectedResponseType: AlloopCommand.systemControlResponse,
   );
   ```

### 流管理相关

1. **懒加载**: 首次订阅时才创建流
   ```dart
   // ✅ 正确: 使用 onFirstSubscribe
   _streamManager.getStream(
     deviceId,
     onFirstSubscribe: (id) => _subscribeToData(id),
   );
   ```

2. **订阅追踪**: 必须记录订阅，否则无法清理
   ```dart
   // ✅ 正确: 记录订阅
   final subscription = protocolHandler
       .listenToCommandType(deviceId, commandType)
       .listen((response) { ... });
   _streamManager.addSubscription(deviceId, subscription);
   ```

3. **资源清理**: dispose() 中必须释放所有流
   ```dart
   @override
   Future<void> dispose() async {
     await _streamManager.dispose(); // ← 必须调用
     super.dispose();
   }
   ```

### 命令发送相关

1. **使用基类方法**: 不要直接调用 protocolHandler
   ```dart
   // ❌ 错误: 直接调用
   await _protocolHandler.sendCommand(...);

   // ✅ 正确: 使用基类方法
   await sendCommand(...);
   ```

2. **异常处理**: 基类已处理连接异常，只需处理业务异常
   ```dart
   final result = SystemControlResult.fromBytes(response.content);
   if (!result.isSuccess) {
     throw AlloopProtocolException('Operation failed: ${result.errorCode}');
   }
   ```

3. **日志记录**: 使用 `log()` 而非 `print()`
   ```dart
   // ❌ 错误
   print('Rebooting device');

   // ✅ 正确
   log('Rebooting device');
   ```

### 性能优化

1. **避免重复订阅**: StreamManager 已处理，无需担心
2. **及时清理**: 设备断开时自动清理，但建议主动取消订阅
3. **批量确认**: 如果协议支持，使用批量确认减少通信次数

---

## 🧪 测试与验证

### 单元测试（计划中）

```dart
// test/unit/managers/system_control_manager_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:alloop_blue/alloop_blue.dart';

void main() {
  group('SystemControlManager', () {
    test('should reboot device successfully', () async {
      // TODO: 实现测试
    });

    test('should handle factory reset', () async {
      // TODO: 实现测试
    });
  });
}
```

### 集成测试（需要真实设备）

```dart
// test/integration/system_control_test.dart

void main() {
  test('should reboot device and reconnect', () async {
    // 1. 连接设备
    final device = await connectTestDevice();

    // 2. 重启设备
    await device.systemControlManager.rebootDevice(testDeviceId);

    // 3. 等待设备重启
    await Future.delayed(Duration(seconds: 5));

    // 4. 重新连接
    await device.connect();

    // 5. 验证连接成功
    expect(device.isConnected, true);
  });
}
```

### 手动测试清单

- [ ] 功能正常工作（命令成功执行）
- [ ] 错误处理正确（连接断开、超时、协议错误）
- [ ] 流数据正常（如果有）
- [ ] 资源正确释放（无内存泄漏）
- [ ] 日志输出清晰
- [ ] 示例代码可运行

---

## ❓ 常见问题

### Q1: BaseBusinessManager 和 StreamManager 的区别？

**A**:
- **BaseBusinessManager**: 业务管理器基类，提供统一的命令发送能力（必须继承）
- **StreamManager\<T\>**: 泛型流管理辅助类，管理数据流的生命周期（可选使用，用于管理流）

### Q2: 什么时候需要使用 StreamManager？

**A**: 当需要监听设备主动上报的数据时（如实时 PPG、测量结果、历史数据同步）

### Q3: 如何调试协议数据？

**A**:
1. 使用 `log()` 记录关键步骤
2. 在 `fromBytes()` 中添加断点查看原始字节
3. 使用 `ByteUtils.bytesToHexString()` 转换为十六进制字符串查看

### Q4: 如何处理多设备场景？

**A**:
- AlloopDevice 本身支持多设备，每个设备有独立的 deviceId
- StreamManager 自动为每个设备维护独立的流
- 不需要特殊处理

### Q5: 如何确保资源不泄漏？

**A**:
1. 继承 BaseBusinessManager（基类处理基础资源）
2. 使用 StreamManager 管理流（自动清理）
3. 实现 dispose() 并调用所有 StreamManager 的 dispose()
4. 外部使用者取消订阅（StreamSubscription.cancel()）

---

## ✅ 检查清单

### 开发前

- [ ] 已阅读必读文档
- [ ] 已理解核心概念
- [ ] 已找到对应的协议文档
- [ ] 已记录协议指令格式

### 开发中

- [ ] 数据模型已创建并实现 `fromBytes()`
- [ ] 指令常量已添加到 AlloopCommand
- [ ] 管理器已创建并继承 BaseBusinessManager
- [ ] 所有命令使用 `sendCommand()` 发送
- [ ] 如果有流，使用 StreamManager 管理
- [ ] dispose() 方法已实现
- [ ] 在 AlloopDevice 中集成
- [ ] 在 AlloopBlue 中导出
- [ ] 示例代码已编写

### 测试与提交

- [ ] 功能测试通过
- [ ] 错误处理测试通过
- [ ] 流数据测试通过（如果有）
- [ ] 资源清理测试通过
- [ ] 代码已审查
- [ ] 文档已更新（README/CHANGELOG）
- [ ] 代码已提交

---

## 📚 参考资源

### 内部文档

- [README.md](../README.md) - SDK 概览
- [QUICK_REFERENCE.md](QUICK_REFERENCE.md) - 快速参考
- [CODE_MAP.md](CODE_MAP.md) - 代码导航
- [Alloop蓝牙协议01.md](Alloop蓝牙协议01.md) - 基础协议
- [Alloop蓝牙协议02.md](Alloop蓝牙协议02.md) - 数据同步
- [Alloop蓝牙协议03.md](Alloop蓝牙协议03.md) - 工厂模式

### 成功示例

- **SessionManager** (`lib/src/core/managers/business/session_manager.dart`) - 命令发送示例
- **DeviceStatusManager** (`lib/src/core/managers/business/device_status_manager.dart`) - 命令 + 流管理示例

### 基础组件

- **BaseBusinessManager** (`lib/src/core/managers/business/base/base_business_manager.dart`)
- **StreamManager** (`lib/src/core/managers/business/base/stream_manager.dart`)

---

## 🎓 学习路径建议

### 新手（第一次开发管理器）

1. 阅读 README 和 QUICK_REFERENCE
2. 学习 SessionManager（简单命令发送）
3. 开发一个简单的管理器（仅命令发送，如 SystemControlManager）
4. 复习和总结

### 进阶（熟悉基础后）

1. 学习 DeviceStatusManager（命令 + 流管理）
2. 开发一个带流的管理器（如 RealtimeDataManager）
3. 学习性能优化技巧

### 高级（精通后）

1. 开发复杂管理器（多命令 + 多流 + 复杂逻辑）
2. 优化现有管理器
3. 参与架构设计讨论

---

## 📝 反馈与改进

如果你在使用本指南时遇到问题，或有改进建议，请：

1. 提出 Issue
2. 联系团队负责人
3. 更新本文档（欢迎贡献）

---

**祝开发顺利！** 🚀
