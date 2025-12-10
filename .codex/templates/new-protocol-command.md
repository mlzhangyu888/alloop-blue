# 添加新协议指令模板

> 使用此模板添加新的 Alloop 蓝牙协议指令

## 📋 任务清单

### 阶段 1: 需求分析

- [ ] **查阅协议文档**
  - 协议文档位置: `@docs/Alloop蓝牙协议0X.md` § X.X
  - 指令ID: `0xXX` (请求) / `0xXX` (响应)
  - 指令名称: _______________
  - 数据方向: ⬇️ 下行 / ⬆️ 上行 / ⬆️⬇️ 双向

- [ ] **明确指令格式**
  ```
  请求帧格式:
  ┌─────┬─────────┬──────────┬─────┐
  │ Type│ Content │   ...    │ BCC │
  │ 0xXX│         │          │     │
  └─────┴─────────┴──────────┴─────┘

  响应帧格式:
  ┌─────┬─────────┬──────────┬─────┐
  │ Type│ Content │   ...    │ BCC │
  │ 0xXX│         │          │     │
  └─────┴─────────┴──────────┴─────┘
  ```

- [ ] **确认业务需求**
  - 使用场景: _______________
  - 触发条件: _______________
  - 预期结果: _______________

### 阶段 2: 代码实现

- [ ] **添加指令常量** (`lib/src/core/constants/alloop_commands.dart`)
  ```dart
  /// 指令名称 (APP → 设备 / 设备 → APP)
  static const int commandName = 0xXX;

  /// 指令名称应答 (设备 → APP / APP → 设备)
  static const int commandNameResponse = 0xXX;
  ```

- [ ] **更新 `getCommandName()` 方法** (`alloop_commands.dart`)
  ```dart
  case commandName:
    return 'Command Name';
  case commandNameResponse:
    return 'Command Name Response';
  ```

- [ ] **实现协议编码** (`lib/src/core/protocol/alloop_protocol_handler.dart`)
  - 如需特殊编码逻辑，在此实现
  - 大多数指令可使用 `encodeFrame()` 通用方法

- [ ] **实现协议解码** (`lib/src/core/protocol/alloop_protocol_handler.dart`)
  - 如需特殊解码逻辑，在此实现
  - 大多数指令可使用 `decodeFrame()` 通用方法

- [ ] **创建数据模型**（如需要）
  - 文件位置: `lib/src/models/xxx_model.dart`
  - 实现 `fromBytes()` 工厂方法
  - 实现 `toString()` 用于调试

- [ ] **在业务管理器中实现** (`lib/src/core/managers/business/xxx_manager.dart`)
  ```dart
  Future<XxxResponse> sendXxxCommand() async {
    final data = [AlloopCommand.commandName, /* 参数 */];
    final response = await _protocolHandler.sendCommand(
      AlloopCommand.commandName,
      data,
      timeout: Duration(seconds: 5),
    );
    return XxxResponse.fromBytes(response);
  }
  ```

- [ ] **在 AlloopDevice 中暴露 API**（如需要）
  - 文件: `lib/src/api/alloop_device.dart`
  - 添加便捷方法或暴露管理器

- [ ] **导出模型**（如有新模型）
  - 文件: `lib/alloop_blue.dart`
  - 添加 `export 'src/models/xxx_model.dart';`

### 阶段 3: 测试验证

- [ ] **单元测试**（计划中）
  - 测试协议编码是否正确
  - 测试协议解码是否正确
  - 测试 BCC 校验
  - 测试字节序（大端）

- [ ] **集成测试**（需要真实设备）
  - 连接设备并授权
  - 发送测试指令
  - 验证响应数据
  - 检查超时处理

- [ ] **代码审查**
  ```markdown
  使用 code-reviewer agent 审查代码:
  - BCC 校验是否正确
  - 字节序是否正确（大端）
  - 错误处理是否完善
  - 代码风格是否符合规范
  ```

### 阶段 4: 文档更新

- [ ] **更新快速参考** (`docs/QUICK_REFERENCE.md`)
  - 在协议指令速查表中添加新指令
  - 更新核心类索引（如有新类）
  - 添加常见问题（如需要）

- [ ] **更新 README**（如是重要功能）
  - 在功能特性中说明
  - 添加使用示例

- [ ] **添加 dartdoc 注释**
  - 为新方法添加详细注释
  - 说明参数、返回值、异常

## 🎯 参考资料

### 协议文档
- `@docs/Alloop蓝牙协议01.md` - 基础协议、核心指令
- `@docs/Alloop蓝牙协议02.md` - 设备状态、实时数据、历史数据
- `@docs/Alloop蓝牙协议03.md` - 工厂模式、OTA升级

### 代码参考
- `@docs/CODE_MAP.md` - 代码导航地图
- `@docs/QUICK_REFERENCE.md` - 快速参考手册
- `@lib/src/core/constants/alloop_commands.dart` - 现有指令常量

### Agent 支持
- 使用 `bluetooth-protocol-handler` agent 实现协议编解码
- 使用 `task-executor` agent 实现业务逻辑
- 使用 `code-reviewer` agent 审查代码

## ✅ 完成标准

- [ ] 指令常量已添加
- [ ] 协议编解码已实现
- [ ] 业务逻辑已实现
- [ ] 数据模型已创建（如需要）
- [ ] API 已暴露
- [ ] 代码已审查
- [ ] 文档已更新
- [ ] 测试已通过（如有）

## 📝 示例

### 示例 1: 设备重启指令

**需求**: 实现系统控制指令 - 设备重启

**协议**: `@docs/Alloop蓝牙协议02.md` § 7.8

**实现**:
```dart
// 1. 添加常量（已存在）
AlloopCommand.systemControl = 0x08;

// 2. 在 SystemControlManager 中实现
Future<void> rebootDevice() async {
  final data = [AlloopCommand.systemControl, 0x02]; // 0x02 = 重启
  await _protocolHandler.sendCommand(
    AlloopCommand.systemControl,
    data,
    timeout: Duration(seconds: 5),
  );
}

// 3. 在 AlloopDevice 中暴露
class AlloopDevice {
  Future<void> rebootDevice() => systemControlManager.rebootDevice();
}
```

---

**祝开发顺利！** 🚀
