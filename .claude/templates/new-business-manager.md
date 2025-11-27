# 添加新业务管理器模板

> 使用此模板添加新的业务管理器类

## 📋 任务清单

### 阶段 1: 架构设计

- [ ] **确定业务领域**
  - 管理器名称: _______________Manager
  - 职责范围: _______________
  - 依赖的协议指令: _______________

- [ ] **设计 API 接口**
  ```dart
  // 主要公开方法
  - Future<void> methodName()
  - Stream<DataType> dataStream

  // 依赖注入
  - AlloopProtocolHandler _protocolHandler
  - BleDeviceManager _deviceManager (如需要)
  ```

- [ ] **评审架构影响**
  - 是否符合分层架构？
  - 是否遵循单一职责原则？
  - 是否需要与其他管理器交互？

### 阶段 2: 代码实现

- [ ] **创建管理器文件**
  - 文件位置: `lib/src/core/managers/business/xxx_manager.dart`
  - 使用模板代码（见下方）

- [ ] **实现核心功能**
  ```dart
  /// 业务管理器类
  ///
  /// 负责: [描述职责]
  class XxxManager {
    final AlloopProtocolHandler _protocolHandler;

    // Stream 控制器
    final _dataController = StreamController<DataType>.broadcast();

    // 公开 Stream
    Stream<DataType> get dataStream => _dataController.stream;

    XxxManager(this._protocolHandler);

    // 主要方法
    Future<void> mainMethod() async {
      // 实现业务逻辑
    }

    // 清理资源
    Future<void> dispose() async {
      await _dataController.close();
    }
  }
  ```

- [ ] **集成到 AlloopDevice**
  - 文件: `lib/src/api/alloop_device.dart`
  - 添加私有成员: `late final XxxManager _xxxManager;`
  - 添加 getter: `XxxManager get xxxManager => _xxxManager;`
  - 在构造函数中初始化: `_xxxManager = XxxManager(_protocolHandler);`
  - 在 `dispose()` 中清理: `await _xxxManager.dispose();`

- [ ] **导出管理器**
  - 文件: `lib/alloop_blue.dart`
  - 添加: `export 'src/core/managers/business/xxx_manager.dart';`

### 阶段 3: 测试

- [ ] **单元测试**（计划中）
  ```dart
  // test/core/managers/business/xxx_manager_test.dart
  void main() {
    late XxxManager manager;
    late MockAlloopProtocolHandler mockProtocol;

    setUp(() {
      mockProtocol = MockAlloopProtocolHandler();
      manager = XxxManager(mockProtocol);
    });

    tearDown(() async {
      await manager.dispose();
    });

    test('should send command correctly', () async {
      // 测试逻辑
    });

    test('should emit data to stream', () async {
      // 测试 Stream
    });
  }
  ```

- [ ] **集成测试**（需要真实设备）
  - 连接并授权设备
  - 调用管理器方法
  - 验证功能正常

- [ ] **代码审查**
  - 使用 `code-reviewer` agent
  - 检查错误处理
  - 检查资源清理

### 阶段 4: 文档

- [ ] **添加 dartdoc 注释**
  ```dart
  /// XxxManager - [业务描述]
  ///
  /// 负责处理 [具体职责]
  ///
  /// ## 使用示例
  /// ```dart
  /// final device = AlloopBlue.instance.getDevice(deviceId);
  /// await device.connect();
  /// await device.authorize();
  ///
  /// // 调用管理器方法
  /// await device.xxxManager.mainMethod();
  ///
  /// // 监听数据流
  /// device.xxxManager.dataStream.listen((data) {
  ///   print('收到数据: $data');
  /// });
  /// ```
  ///
  /// ## 依赖的协议
  /// - [指令 0xXX] - [说明]
  ///
  /// ## 注意事项
  /// - [重要提示]
  class XxxManager {
    // ...
  }
  ```

- [ ] **更新快速参考** (`docs/QUICK_REFERENCE.md`)
  - 在核心类索引中添加新管理器
  - 更新业务管理表格

- [ ] **更新代码导航** (`docs/CODE_MAP.md`)
  - 在业务管理部分添加新管理器
  - 说明职责和关键方法

- [ ] **更新 README**（如是重要功能）
  - 在功能特性中说明
  - 添加使用示例

## 🎯 管理器模板代码

```dart
// lib/src/core/managers/business/xxx_manager.dart

import 'dart:async';

import '../../protocol/alloop_protocol_handler.dart';
import '../../constants/alloop_commands.dart';
import '../../../models/xxx_model.dart';
import '../../exceptions/alloop_blue_exception.dart';
import '../../../utils/ble_logger.dart';

/// XxxManager - [业务描述]
///
/// 负责处理 [具体职责]
///
/// ## 使用示例
/// ```dart
/// final device = AlloopBlue.instance.getDevice(deviceId);
/// await device.connect();
/// await device.authorize();
///
/// // 调用管理器方法
/// final result = await device.xxxManager.queryXxx();
/// print('结果: $result');
///
/// // 监听数据流
/// device.xxxManager.dataStream.listen((data) {
///   print('收到数据: $data');
/// });
/// ```
///
/// ## 依赖的协议
/// - [指令 0xXX] - [说明]
///
/// ## 注意事项
/// - [重要提示]
class XxxManager {
  final AlloopProtocolHandler _protocolHandler;

  // Stream 控制器
  final _dataController = StreamController<XxxData>.broadcast();

  /// 数据流
  ///
  /// 设备主动推送的数据会通过此 Stream 发送
  Stream<XxxData> get dataStream => _dataController.stream;

  /// 构造函数
  XxxManager(this._protocolHandler) {
    _initialize();
  }

  /// 初始化
  void _initialize() {
    // 注册协议处理器（如需要监听设备主动推送）
    _protocolHandler.registerSyncHandler(
      AlloopCommand.xxxSync,
      _handleXxxSync,
    );

    BleLogger.info('XxxManager initialized');
  }

  /// 主要业务方法 - 查询XXX
  ///
  /// 主动向设备发送查询指令
  ///
  /// Returns: [XxxData] 查询结果
  ///
  /// Throws:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopAuthException] 设备未授权
  /// - [AlloopProtocolException] 协议错误
  Future<XxxData> queryXxx() async {
    BleLogger.info('Querying xxx data...');

    try {
      // 构建指令数据
      final data = [
        AlloopCommand.xxxRequest,
        0x00, // 参数
      ];

      // 发送指令
      final response = await _protocolHandler.sendCommand(
        AlloopCommand.xxxRequest,
        data,
        timeout: Duration(seconds: 5),
      );

      // 解析响应
      final result = XxxData.fromBytes(response);

      BleLogger.info('Xxx data queried successfully: $result');
      return result;
    } catch (e) {
      BleLogger.error('Failed to query xxx data: $e');
      rethrow;
    }
  }

  /// 处理设备主动推送的 XXX 数据
  void _handleXxxSync(List<int> data) {
    try {
      final xxxData = XxxData.fromBytes(data);
      _dataController.add(xxxData);

      BleLogger.debug('Received xxx sync data: $xxxData');
    } catch (e) {
      BleLogger.error('Failed to parse xxx sync data: $e');
      // 不抛出异常，避免影响其他数据处理
    }
  }

  /// 清理资源
  Future<void> dispose() async {
    await _dataController.close();
    BleLogger.info('XxxManager disposed');
  }
}
```

## 🎯 参考资料

### 现有管理器示例
- `@lib/src/core/managers/business/device_status_manager.dart` - 设备状态管理
- `@lib/src/core/managers/business/measurement_manager.dart` - 测量控制
- `@lib/src/core/managers/business/session_manager.dart` - 会话/授权管理

### 文档
- `@docs/CODE_MAP.md` - 代码导航（查看业务管理器部分）
- `@docs/QUICK_REFERENCE.md` - 快速参考（查看核心类索引）

### Agent 支持
- 使用 `bluetooth-sdk-architect` agent 评审架构设计
- 使用 `task-executor` agent 实现业务逻辑
- 使用 `bluetooth-quality-assurance` agent 编写测试
- 使用 `code-reviewer` agent 审查代码

## ✅ 完成标准

- [ ] 管理器类已创建
- [ ] 核心业务逻辑已实现
- [ ] Stream 管理正确（如需要）
- [ ] 已集成到 AlloopDevice
- [ ] 已导出到包级别
- [ ] dartdoc 注释完整
- [ ] 资源清理正确
- [ ] 代码已审查
- [ ] 文档已更新
- [ ] 测试已通过（如有）

## 📝 示例

### 示例 1: DeviceStatusManager

**职责**: 设备状态查询和监听

**协议**:
- 0x07/0x87 - 设备状态请求
- 0x10/0x90 - 设备状态同步
- 0x11/0x91 - 事件状态同步

**实现**: `@lib/src/core/managers/business/device_status_manager.dart`

**使用**:
```dart
// 主动查询
final status = await device.deviceStatusManager.queryDeviceStatus();
print('电量: ${status.batteryLevel}%');

// 监听设备主动上报
device.deviceStatusManager.deviceStatusStream.listen((status) {
  print('设备状态更新: ${status.deviceState}');
});

// 监听事件
device.deviceStatusManager.eventStatusStream.listen((event) {
  print('设备事件: ${event.eventType}');
});
```

---

**祝开发顺利！** 🚀
