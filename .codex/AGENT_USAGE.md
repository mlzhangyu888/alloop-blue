# Agent 使用指南

> Codex 版本：镜像自 `.claude/AGENT_USAGE.md`，供 Codex CLI 使用。更新时请保持与 Claude 提示同步。

## 📋 目录

- [Agent 总览](#agent-总览)
- [何时使用哪个 Agent](#何时使用哪个-agent)
- [Agent 协作模式](#agent-协作模式)
- [最佳实践](#最佳实践)

---

## 🤖 Agent 总览

### 蓝牙相关 Agents（项目核心）

| Agent | 专长领域 | 何时使用 |
|-------|---------|---------|
| **bluetooth-protocol-handler** | Alloop 协议编解码、命令处理 | 实现/修改协议指令、数据帧解析 |
| **bluetooth-device-manager** | 设备连接、扫描、状态管理 | 连接逻辑、扫描优化、重连机制 |
| **bluetooth-sdk-architect** | SDK 架构设计、API 设计 | 架构评审、API 设计、模块划分 |
| **bluetooth-platform-adapter** | 平台适配、flutter_blue_plus 封装 | 适配器实现、平台差异处理 |
| **bluetooth-quality-assurance** | 测试策略、代码审查、性能优化 | 编写测试、质量保证、性能分析 |

### 通用开发 Agents

| Agent | 专长领域 | 何时使用 |
|-------|---------|---------|
| **flutter-dev-expert** | Flutter 开发最佳实践 | Flutter 特定问题、Widget 优化 |
| **flutter-blue-plus-expert** | flutter_blue_plus 源码分析 | 深入理解 flutter_blue_plus |
| **strategic-planner** | 需求分析、技术设计、任务规划 | 新功能规划、需求分析 |
| **task-executor** | 具体任务执行、代码实现 | 执行具体编码任务 |
| **code-reviewer** | 代码质量审查、安全检查 | 代码审查、最佳实践检查 |
| **prd-writer** | 产品需求文档、用户故事 | 编写 PRD、需求整理 |

---

## 🎯 何时使用哪个 Agent

### 场景 1: 添加新的协议指令

**任务描述**: 需要实现一个新的蓝牙协议指令（如设备重启）

**推荐 Agent 组合**:
```
1. strategic-planner (需求分析)
   → 分析需求，明确指令格式、参数、响应

2. bluetooth-protocol-handler (协议实现)
   → 实现指令编解码逻辑
   → 添加到 AlloopCommand 常量
   → 实现协议帧构建和解析

3. task-executor (业务实现)
   → 在对应的业务管理器中调用
   → 暴露 API 接口

4. code-reviewer (代码审查)
   → 检查协议实现是否符合规范
   → 验证字节序、BCC 校验
```

**示例对话流程**:
```markdown
User: 我需要实现设备重启指令
Assistant: [使用 strategic-planner]
  → 分析: 系统控制指令 0x08，Content=[0x02]
  → 无返回数据，只需等待确认

User: 开始实现
Assistant: [使用 bluetooth-protocol-handler]
  → 在 AlloopCommand 添加常量
  → 在 SystemControlManager 实现 rebootDevice() 方法

User: 审查代码
Assistant: [使用 code-reviewer]
  → 检查 BCC 校验、字节序、错误处理
```

---

### 场景 2: 优化设备连接逻辑

**任务描述**: 连接成功率低，需要优化重连机制

**推荐 Agent 组合**:
```
1. bluetooth-device-manager (诊断问题)
   → 分析当前连接流程
   → 识别失败点（扫描、连接、服务发现）

2. flutter-blue-plus-expert (底层分析)
   → 分析 flutter_blue_plus 连接机制
   → 了解平台差异（iOS/Android）

3. bluetooth-quality-assurance (测试验证)
   → 设计测试用例
   → 验证优化效果
```

---

### 场景 3: 设计新的业务功能（如运动模式）

**任务描述**: 添加运动模式管理功能

**推荐 Agent 组合**:
```
1. strategic-planner (需求规划)
   → 功能分析、API 设计、任务拆解

2. bluetooth-sdk-architect (架构设计)
   → 确定模块位置（SportModeManager）
   → 设计 API 接口
   → 评审架构影响

3. bluetooth-protocol-handler (协议支持)
   → 实现相关协议指令
   → 数据解析逻辑

4. task-executor (编码实现)
   → 实现 SportModeManager
   → 在 AlloopDevice 中暴露

5. bluetooth-quality-assurance (测试)
   → 单元测试、集成测试
```

---

### 场景 4: 修复协议解析 Bug

**任务描述**: 设备状态数据解析错误

**推荐 Agent**:
```
bluetooth-protocol-handler (单 Agent)
  → 检查协议文档
  → 验证字节偏移、字节序
  → 修复解析逻辑
  → 添加边界检查

可选: code-reviewer (代码审查)
  → 确保修复正确且健壮
```

---

### 场景 5: 编写测试用例

**任务描述**: 为 AlloopProtocolHandler 编写单元测试

**推荐 Agent**:
```
bluetooth-quality-assurance (主力)
  → 设计测试用例
  → 编写 Mock 对象
  → 实现测试代码
  → 覆盖率分析
```

---

### 场景 6: 切换蓝牙库（flutter_blue_plus → flutter_reactive_ble）

**任务描述**: 评估并实现蓝牙库切换

**推荐 Agent 组合**:
```
1. strategic-planner (可行性分析)
   → 分析两个库的差异
   → 评估迁移成本

2. bluetooth-sdk-architect (架构评审)
   → 确认适配器模式是否支持
   → 设计迁移方案

3. bluetooth-platform-adapter (适配器实现)
   → 实现新的适配器类
   → 适配接口差异

4. bluetooth-quality-assurance (测试验证)
   → 测试新适配器
   → 回归测试
```

---

### 场景 7: 性能优化（数据同步速度慢）

**任务描述**: 历史数据同步速度慢，需要优化

**推荐 Agent 组合**:
```
1. bluetooth-quality-assurance (性能分析)
   → 识别瓶颈（队列延迟、响应超时）
   → 制定优化方案

2. bluetooth-protocol-handler (协议优化)
   → 实现批量确认机制
   → 优化命令队列策略

3. code-reviewer (优化审查)
   → 检查是否引入新问题
   → 验证性能提升
```

---

## 🔄 Agent 协作模式

### 模式 1: 串行协作（复杂任务）

**适用场景**: 大型功能开发、架构变更

```
strategic-planner (规划)
    ↓
bluetooth-sdk-architect (设计)
    ↓
bluetooth-protocol-handler (协议)
    ↓
task-executor (实现)
    ↓
code-reviewer (审查)
    ↓
bluetooth-quality-assurance (测试)
```

**优点**: 职责清晰，每步都有专家把关
**缺点**: 时间较长，适合重要功能

---

### 模式 2: 并行协作（独立子任务）

**适用场景**: 多个独立的子任务可以同时进行

```
┌─ bluetooth-protocol-handler (协议A)
├─ bluetooth-protocol-handler (协议B)
└─ task-executor (UI实现)
    ↓
  code-reviewer (统一审查)
```

**优点**: 速度快，高效
**缺点**: 需要确保任务真正独立

---

### 模式 3: 单 Agent（简单任务）

**适用场景**: 明确的单一职责任务

```
task-executor (直接执行)
    ↓
code-reviewer (快速审查)
```

**优点**: 最快
**缺点**: 只适合简单、明确的任务

---

## 📚 最佳实践

### ✅ DO（推荐做法）

1. **复杂任务用 strategic-planner 开始**
   - 先规划再实施，避免返工
   - 明确任务拆解，便于并行

2. **协议相关必用 bluetooth-protocol-handler**
   - 深入理解 Alloop 协议
   - 确保严格遵循协议规范

3. **代码完成后用 code-reviewer**
   - 自动发现潜在问题
   - 确保代码质量

4. **关键功能用 bluetooth-quality-assurance**
   - 测试驱动开发
   - 性能和稳定性保证

5. **架构变更咨询 bluetooth-sdk-architect**
   - 避免破坏现有架构
   - 保持模块边界清晰

---

### ❌ DON'T（不推荐做法）

1. **不要跳过规划直接编码**（复杂任务）
   ```
   ❌ 直接用 task-executor 实现大功能
   ✅ 先用 strategic-planner 规划
   ```

2. **不要忽视协议专家**（协议相关）
   ```
   ❌ 用 task-executor 实现协议编解码
   ✅ 用 bluetooth-protocol-handler
   ```

3. **不要省略代码审查**
   ```
   ❌ 写完代码就提交
   ✅ 用 code-reviewer 审查
   ```

4. **不要过度使用 Agent**（简单任务）
   ```
   ❌ 修改一个变量名也启动多个 Agent
   ✅ 简单任务直接执行
   ```

---

## 🛠️ 如何创建新业务管理器

### 概述

当需要添加新的业务功能（如运动模式、心理健康监测等）时，SDK 提供了 BaseBusinessManager 和 StreamManager\<T\> 两个基础组件，大幅简化开发流程。

### 核心步骤

#### 1. 继承 BaseBusinessManager

所有业务管理器都应继承 `BaseBusinessManager`，获得：
- ✅ 统一命令发送能力（自动处理协议编码、响应验证、异常）
- ✅ 自动响应类型验证（如 0x01 → 0x81）
- ✅ 统一日志格式
- ✅ Fire-and-forget 发送支持

#### 2. 使用 StreamManager\<T\> 管理数据流

如果需要监听设备主动上报的数据，使用 `StreamManager<T>`：
- ✅ 懒加载流创建（首次订阅才创建）
- ✅ 自动订阅追踪，防止泄漏
- ✅ 多设备支持
- ✅ 统一资源清理

### 完整示例：创建 SportModeManager

```dart
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/managers/business/base/stream_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';

/// 运动模式管理器
class SportModeManager extends BaseBusinessManager {
  // 使用 StreamManager 管理实时运动数据流
  late final StreamManager<SportData> _sportDataStreamManager;

  SportModeManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'SportModeManager') {
    // 初始化流管理器
    _sportDataStreamManager = StreamManager<SportData>(
      onListen: _subscribeToSportData,
      onCancel: _unsubscribeFromSportData,
    );
  }

  // ==================== 命令发送 ====================

  /// 启动运动模式
  Future<void> startSportMode(String deviceId, SportType type) async {
    final response = await sendCommand(
      deviceId,
      AlloopCommand.startMeasurement,
      content: [0x03, type.value], // 0x03 = 运动模式
      expectedResponseType: AlloopCommand.startMeasurementResponse,
    );

    // 基类已自动验证响应类型和结果码，这里只需处理业务逻辑
    log('Sport mode started: type=$type');
  }

  /// 停止运动模式
  Future<void> stopSportMode(String deviceId) async {
    await sendCommand(
      deviceId,
      AlloopCommand.startMeasurement,
      content: [0x00], // 0x00 = 停止测量
      expectedResponseType: AlloopCommand.startMeasurementResponse,
    );

    log('Sport mode stopped');
  }

  // ==================== 数据流管理 ====================

  /// 获取实时运动数据流
  Stream<SportData> getSportDataStream(String deviceId) {
    return _sportDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToSportData(id),
    );
  }

  /// 订阅实时运动数据（设备主动推送 0x42）
  void _subscribeToSportData(String deviceId) {
    final subscription = protocolHandler.registerSyncHandler(
      deviceId,
      AlloopCommand.realTimeSportRecordSync, // 0x42
      (response) {
        try {
          final data = SportData.fromBytes(response.content);
          _sportDataStreamManager.add(deviceId, data);

          // 自动发送 ACK
          protocolHandler.sendAck(
            deviceId,
            AlloopCommand.realTimeSportRecordSyncConfirm,
          );
        } catch (e) {
          log('Failed to parse sport data: $e');
        }
      },
    );

    // 记录订阅，便于清理
    _sportDataStreamManager.addSubscription(deviceId, subscription);
  }

  /// 取消订阅
  void _unsubscribeFromSportData(String deviceId) {
    // StreamManager 会自动取消订阅
    log('Unsubscribed from sport data: $deviceId');
  }

  // ==================== 资源释放 ====================

  @override
  Future<void> dispose() async {
    log('Disposing SportModeManager');
    await _sportDataStreamManager.dispose();
    super.dispose();
  }
}
```

### 推荐 Agent 组合

创建新业务管理器时，推荐以下 Agent 组合：

```
1. strategic-planner (需求分析)
   → 分析功能需求，明确协议指令
   → 设计 API 接口

2. bluetooth-sdk-architect (架构评审)
   → 确认管理器位置和职责
   → 评审是否需要新的流类型

3. task-executor (编码实现)
   → 创建管理器类，继承 BaseBusinessManager
   → 使用 StreamManager 管理数据流
   → 在 AlloopDevice 中暴露

4. code-reviewer (代码审查)
   → 检查是否正确使用基类方法
   → 验证资源清理逻辑
```

### 关键要点

- ✅ **必须继承 BaseBusinessManager**: 获得统一的命令发送能力
- ✅ **使用 sendCommand()**: 不要直接调用 protocolHandler，让基类处理
- ✅ **使用 StreamManager\<T\>**: 避免手动管理流和订阅
- ✅ **实现 dispose()**: 确保资源正确释放
- ✅ **使用 log()**: 基类提供统一日志格式
- ✅ **使用 sendAck()**: 使用 protocolHandler.sendAck() 发送确认包

详细架构说明请参考：
- [代码导航地图 - 基础组件架构](../docs/CODE_MAP.md#基础组件架构)
- [README - 基础组件](../README.md#基础组件)

---

## 🎓 学习建议

### 第一次使用项目？

**建议顺序**:
1. 阅读 `@docs/QUICK_REFERENCE.md` 了解项目结构
2. 阅读 `@docs/CODE_MAP.md` 了解代码组织
3. 阅读 `@.claude/agents/bluetooth-sdk-architect.md` 了解架构
4. 开始使用 `strategic-planner` 规划第一个任务

### 不确定用哪个 Agent？

**决策树**:
```
任务是否涉及协议？
  └─ 是 → bluetooth-protocol-handler

任务是否涉及连接/扫描？
  └─ 是 → bluetooth-device-manager

任务是否涉及架构设计？
  └─ 是 → bluetooth-sdk-architect

任务是否涉及平台适配？
  └─ 是 → bluetooth-platform-adapter

任务是否需要测试？
  └─ 是 → bluetooth-quality-assurance

任务是否需要规划？
  └─ 是 → strategic-planner

其他具体编码任务？
  └─ task-executor
```

---

## 📊 Agent 使用统计（参考）

### 高频场景对应表

| 任务类型 | 推荐 Agent | 使用频率 |
|---------|-----------|---------|
| 协议指令实现 | bluetooth-protocol-handler | ⭐⭐⭐⭐⭐ |
| 业务功能开发 | strategic-planner + task-executor | ⭐⭐⭐⭐⭐ |
| 连接问题诊断 | bluetooth-device-manager | ⭐⭐⭐⭐ |
| 代码审查 | code-reviewer | ⭐⭐⭐⭐ |
| 架构设计 | bluetooth-sdk-architect | ⭐⭐⭐ |
| 测试编写 | bluetooth-quality-assurance | ⭐⭐⭐ |
| 平台适配 | bluetooth-platform-adapter | ⭐⭐ |
| PRD 编写 | prd-writer | ⭐ |

---

## 🔄 更新日志

- **2025-11-27**: 创建 Agent 使用指南，包含场景分析、协作模式、最佳实践
