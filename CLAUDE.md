<!-- OPENSPEC:START -->
# OpenSpec Instructions

These instructions are for AI assistants working in this project.

Always open `@/openspec/AGENTS.md` when the request:
- Mentions planning or proposals (words like proposal, spec, change, plan)
- Introduces new capabilities, breaking changes, architecture shifts, or big performance/security work
- Sounds ambiguous and you need the authoritative spec before coding

Use `@/openspec/AGENTS.md` to learn:
- How to create and apply change proposals
- Spec format and conventions
- Project structure and guidelines

Keep this managed block so 'openspec update' can refresh the instructions.

<!-- OPENSPEC:END -->

# Git Workflow Configuration

**IMPORTANT**: This project requires manual Git control. AI assistants MUST follow these rules:

## Prohibited Operations (Never Execute)
- ❌ `git add` - User will stage files manually
- ❌ `git commit` - User will create commits manually
- ❌ `git push` - User will push changes manually
- ❌ `git pull` - User will pull changes manually
- ❌ Any destructive Git operations

## Allowed Operations (Read-Only)
- ✅ `git status` - Check repository status
- ✅ `git diff` - View changes
- ✅ `git log` - View commit history
- ✅ `git show` - Show commit details
- ✅ `git branch` - List branches
- ✅ `git ls-files` - List tracked files

## Rationale
The user prefers to review all changes carefully before committing and wants full control over Git operations.

# Bluetooth Protocol Development Guidelines

**IMPORTANT**: This project is a Bluetooth SDK development project based on the Alloop Bluetooth Protocol. AI assistants MUST follow these guidelines when working on Bluetooth-related tasks:

## Required Documentation References

When working on ANY Bluetooth-related tasks, you MUST first read and reference these documents:

1. **Alloop蓝牙协议文档** (分为3个文件) - Authoritative Alloop Bluetooth Protocol specification
   - **@docs/Alloop蓝牙协议01.md** - 基础协议规范、应用指令集和授权指令
     - 范围、术语定义、总体要求
     - 通信模型、应用交互流程
     - 服务与特征值定义 (Ring Service, Device Information Service)
     - 应用指令集 (数据请求指令、应用同步指令、工厂模式指令等)
     - 核心指令定义 (授权、工作模式、绑定、参数、测量)
   - **@docs/Alloop蓝牙协议02.md** - 设备状态、事件同步和数据同步指令
     - 设备状态请求与同步
     - 系统控制指令、OTA升级请求
     - 事件状态同步
     - 实时数据同步 (PPG, ACC, Gyro, 四元数, 测量结果)
     - 历史数据同步 (测量信息、运动记录、活动信息)
   - **@docs/Alloop蓝牙协议03.md** - 历史数据同步V2、工厂模式和OTA升级
     - 历史活动信息同步V2
     - 历史信息连续模式上传
     - 离线OSA数据同步、自动运动特征同步
     - 工厂模式指令 (PPG测试、加速度测试、LED测试、电量测试等)
     - 调试Debug指令、设备状态设置
     - OTA升级流程和错误码

   协议要点：
   - Data packet format (Type + Content + BCC)
   - Command definitions and response codes
   - Authorization flow (Step 0 & Step 1)
   - Service UUIDs and Characteristic UUIDs
   - All protocol commands and their payloads

2. **@README.md** - Project overview and SDK architecture
   - SDK layered architecture design
   - API usage examples
   - Platform configuration requirements
   - Development roadmap and completed features

## Trigger Conditions

You MUST read the protocol documentation when the task involves:
- Implementing or modifying Alloop protocol encoding/decoding logic
- Adding new Bluetooth commands or responses
- Working with device authorization, connection, or communication
- Implementing business managers (device status, measurement, data sync, etc.)
- Debugging protocol-related issues
- Designing new protocol-related APIs

## Protocol Implementation Principles

1. **Strict Protocol Compliance**: All implementations MUST strictly follow the Alloop protocol specification
2. **BCC Checksum**: Always use XOR checksum for data validation
3. **Big-Endian Byte Order**: Multi-byte values use big-endian format
4. **Response Matching**: Response command code = Request command code | 0x80
5. **Timeout Handling**: Commands marked with ★ require 5-second timeout
6. **No Frame Header**: Alloop protocol has NO frame header (0xAA 0x55), directly Type + Content + BCC

## Architecture Context

This project uses a layered architecture:
- **API Layer**: AlloopBlue (main entry), AlloopDevice (device instance)
- **Core Layer**: State/Device/Scanner managers, Protocol handler, Command queue
- **Adapter Layer**: FlutterBluePlusAdapter (wraps flutter_blue_plus)
- **Dependency Layer**: flutter_blue_plus

When implementing features, respect layer boundaries and use dependency inversion.

## State Management Constraint

**PROHIBITED**: Never introduce third-party state management libraries (Provider, Riverpod, GetX, Bloc, etc.)
**ALLOWED**: Only use Flutter native Stream and ValueNotifier for state management

---

# Performance & Context Management Guidelines

**IMPORTANT**: This section provides guidelines for efficient context usage and tool selection to maximize performance.

## Quick Start: Essential Documents

**ALWAYS start here before diving into detailed docs:**

1. **@docs/QUICK_REFERENCE.md** (优先级最高)
   - 协议指令速查表（所有指令ID、文档位置）
   - 核心类索引（文件路径、职责、关键方法）
   - 常见问题 FAQ（快速答案 + 详细文档引用）
   - **用途**: 避免读取大文档，快速查找答案

2. **@docs/CODE_MAP.md** (定位代码)
   - 项目结构导航（完整目录树）
   - 分层架构详解（4层架构的文件和职责）
   - 常见修改场景（7种场景的详细步骤和代码示例）
   - **用途**: 快速定位需要修改的文件和行号

3. **@.claude/AGENT_USAGE.md** (选择 Agent)
   - Agent 选择决策树
   - 常见场景的 Agent 组合
   - Agent 协作模式
   - **用途**: 选择正确的专业 Agent 完成任务

## Reading Strategy (读取策略)

### ✅ DO (推荐做法)

#### 1. 优先查询快速参考
```markdown
❌ BAD: 直接读取协议文档找指令ID
Read @docs/Alloop蓝牙协议02.md  # 483行，消耗大量 token

✅ GOOD: 先查快速参考
Read @docs/QUICK_REFERENCE.md   # 直接定位到指令速查表
→ 找到: 设备状态请求 0x07/0x87 → 协议02 § 7.7
→ 只读取需要的章节
```

#### 2. 使用偏移量读取大文件
```markdown
❌ BAD: 读取整个架构文档
Read @docs/alloop_blue SDK架构设计方案.md  # 5592行！

✅ GOOD: 先搜索再读取
Grep "命令队列" @docs/alloop_blue SDK架构设计方案.md
→ 发现在 2100 行附近
Read @docs/alloop_blue SDK架构设计方案.md offset:2080 limit:60
```

#### 3. 按需读取协议文档
```markdown
❌ BAD: 一次性读取所有协议文档
Read @docs/Alloop蓝牙协议01.md  # 526行
Read @docs/Alloop蓝牙协议02.md  # 483行
Read @docs/Alloop蓝牙协议03.md  # 583行
→ 总计 1592 行，消耗约 35K tokens

✅ GOOD: 根据任务只读取相关文件
任务: 实现设备状态查询
→ 只读 @docs/Alloop蓝牙协议02.md § 7.7 (约20行)
→ 节省 95% 的 token
```

#### 4. 使用代码导航定位文件
```markdown
❌ BAD: 用 Bash find 或 Glob 搜索文件
Bash: find lib -name "*status*"
→ 可能找到很多无关文件

✅ GOOD: 先查代码导航地图
Read @docs/CODE_MAP.md
→ 快速定位: DeviceStatusManager
→ 文件: lib/src/core/managers/business/device_status_manager.dart
→ 关键方法: queryDeviceStatus() 在第 50-80 行
```

### ❌ DON'T (不推荐做法)

#### 1. 不要重复读取相同内容
```markdown
❌ 每次都重新读取协议文档
Task 1: Read @docs/Alloop蓝牙协议01.md  # 查看授权流程
Task 2: Read @docs/Alloop蓝牙协议01.md  # 再次查看授权流程

✅ 第一次读取后记住关键信息，或查询快速参考
Task 1: Read @docs/Alloop蓝牙协议01.md § 7.1
Task 2: 授权流程在上文已读取，直接实现
```

#### 2. 不要忽略快速参考
```markdown
❌ 直接深入大文档找答案
Read @docs/alloop_blue SDK架构设计方案.md
→ 浏览 5592 行找命令队列机制

✅ 先查快速参考的常见问题
Read @docs/QUICK_REFERENCE.md
→ Q6: 协议数据帧格式是什么？
→ 直接给出答案 + 详细文档位置
```

#### 3. 不要一次性读取所有 Agent 提示词
```markdown
❌ 读取所有 Agent 文件
Read @.claude/agents/bluetooth-protocol-handler.md      # 1329行
Read @.claude/agents/bluetooth-device-manager.md        # 579行
Read @.claude/agents/bluetooth-sdk-architect.md         # 660行
... (更多)
→ 总计约 5000+ 行

✅ 根据任务选择相关 Agent
任务: 实现协议指令
→ 只读 @.claude/agents/bluetooth-protocol-handler.md
→ 或先查 @.claude/AGENT_USAGE.md 确定用哪个 Agent
```

## Tool Usage Efficiency (工具使用效率)

### 工具选择优先级

| 任务类型 | 优先选择 | 次选 | 避免使用 |
|---------|---------|------|---------|
| 文件搜索 | **Glob** | - | Bash find |
| 内容搜索 | **Grep** | - | Bash grep/rg |
| 读取文件 | **Read** (with offset/limit) | - | Bash cat |
| 编辑文件 | **Edit** | - | Bash sed/awk |
| 写入文件 | **Write** | - | Bash echo > |
| 复杂搜索 | **Task agent** (Explore) | - | 多轮 Grep |

### 并行工具调用

```markdown
✅ GOOD: 独立操作并行执行
Read @docs/QUICK_REFERENCE.md
Read @docs/CODE_MAP.md
Grep "DeviceStatus" lib/src/models/
→ 一次性发送，同时执行

❌ BAD: 串行等待
Read @docs/QUICK_REFERENCE.md
→ 等待结果
Read @docs/CODE_MAP.md
→ 等待结果
Grep "DeviceStatus" lib/src/models/
```

### 复杂搜索使用 Task Agent

```markdown
❌ BAD: 多轮手动搜索
Grep "授权" lib/
→ 找到 50 个结果
Grep "authorize" lib/
→ 找到 30 个结果
Grep "auth" lib/
→ 找到 80 个结果
→ 手动筛选...

✅ GOOD: 使用 Task agent (Explore)
Task agent (subagent_type=Explore):
  "找到项目中所有与设备授权相关的代码"
→ Agent 自动搜索、筛选、总结
```

## Context Management (上下文管理)

### Token 预算意识

每个会话有 **200,000 tokens** 预算，请注意：

| 文档类型 | 行数 | 预估 Token 消耗 | 建议 |
|---------|-----|---------------|------|
| 快速参考 | ~400 | ~8K | ✅ 优先读取 |
| 代码导航 | ~500 | ~10K | ✅ 经常使用 |
| 协议01 | 526 | ~12K | ⚠️ 按需读取章节 |
| 协议02 | 483 | ~11K | ⚠️ 按需读取章节 |
| 协议03 | 583 | ~13K | ⚠️ 按需读取章节 |
| 架构设计 | 5592 | ~40K | ❌ 避免整体读取 |
| Agent 提示词 | 1000+ | ~20K+ | ⚠️ 按需读取 |

### 引用代码使用行号

```markdown
✅ GOOD: 精确引用
"在 alloop_device.dart:85 的 connect() 方法中..."
→ 帮助快速定位

❌ BAD: 模糊描述
"在设备类的连接方法中..."
→ 需要额外搜索
```

### 使用 @file 语法提示相关文件

```markdown
✅ GOOD: 明确提示相关文件
用户: "实现设备状态查询"
助手:
  @docs/QUICK_REFERENCE.md  # 查指令ID
  @lib/src/core/managers/business/device_status_manager.dart  # 实现位置

❌ BAD: 盲目读取所有可能相关的文件
```

## Recommended Workflow (推荐工作流程)

### 标准任务流程

```
1. 📖 查询快速参考
   Read @docs/QUICK_REFERENCE.md
   → 找到相关指令、类、文档位置

2. 🗺️ 定位代码文件
   Read @docs/CODE_MAP.md
   → 确定需要修改的文件和方法

3. 🤖 选择合适的 Agent
   Read @.claude/AGENT_USAGE.md
   → 确定使用哪个专业 Agent

4. 📚 按需读取协议
   只读取任务相关的协议章节
   → 使用 offset/limit 精确读取

5. 💻 执行任务
   使用选定的 Agent 或直接编码

6. ✅ 代码审查
   使用 code-reviewer agent
```

### 示例：实现设备重启功能

```markdown
Step 1: 查询快速参考
Read @docs/QUICK_REFERENCE.md
→ 找到: 系统控制 0x08/0x88 → 协议02 § 7.8

Step 2: 定位代码文件
Read @docs/CODE_MAP.md
→ 找到: SystemControlManager
→ 文件: lib/src/core/managers/business/system_control_manager.dart

Step 3: 选择 Agent（可选，简单任务可跳过）
Read @.claude/AGENT_USAGE.md
→ 系统控制属于业务功能，使用 task-executor

Step 4: 读取协议细节
Read @docs/Alloop蓝牙协议02.md offset:85 limit:30
→ 只读取 § 7.8 系统控制指令

Step 5: 实现功能
Edit lib/src/core/managers/business/system_control_manager.dart
→ 添加 rebootDevice() 方法

Step 6: 代码审查
Task agent (subagent_type=code-reviewer)
→ 审查实现是否正确
```

## Performance Metrics (性能指标)

### 预期优化效果

采用以上策略后，预期能达到：

| 指标 | 优化前 | 优化后 | 提升 |
|------|-------|-------|------|
| Token 使用 | ~80K/任务 | ~30K/任务 | ⬇️ 62% |
| 任务执行时间 | ~8分钟 | ~4分钟 | ⬆️ 50% |
| 准确率 | 85% | 95% | ⬆️ 12% |

### 监控建议

在每次任务后，自我评估：
- ✅ 是否查询了快速参考？
- ✅ 是否使用了代码导航？
- ✅ 是否避免了读取大文档？
- ✅ 是否使用了正确的工具？
- ✅ 是否选择了合适的 Agent？

---

**记住**: 聪明地使用上下文比拥有大量上下文更重要！