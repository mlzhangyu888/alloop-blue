# Proposal: Implement DeviceConfigManager

## Change ID
`implement-device-config-manager`

## Overview
实现设备参数配置管理器（DeviceConfigManager），负责查询和设置设备参数，完成设备初始化配置和用户个性化设置功能。

## Why

设备参数配置是连接授权后的关键步骤，缺失此能力会导致：
- 用户无法设置个人信息（性别、年龄、体重、身高），影响算法计算精度
- 无法调整测量间隔优化续航（正常模式 3-5 天 vs 节能模式 7-10 天）
- 无法启用核心健康功能（OSA 监测、自动运动识别）
- 设备初始化流程不完整，阻塞下游功能开发

参数配置指令（0x04/0x05）是 Alloop 协议的基础能力，所有业务场景都依赖。实现 DeviceConfigManager 完成核心功能闭环：连接 → 授权 → **配置** → 测量 → 数据同步。

## Rationale

### 当前问题
- ✅ 已完成：SessionManager（会话授权）、DeviceStatusManager（设备状态）、SystemControlManager（系统控制）、MeasurementManager（测量控制）
- ❌ 缺失：虽然可以连接设备、查询状态、启动测量，但无法配置设备参数（如用户信息、测量间隔、监测计划等）
- **关键痛点**：
  - 用户首次绑定设备后无法设置个人信息（性别、年龄、体重、身高）
  - 无法调整测量间隔（正常模式 vs 节能模式）以优化续航
  - 无法管理 OSA 监测计划和自适应运动监测
  - 设备初始化流程不完整

### 为什么现在做
1. **完成核心功能闭环**：连接 → 授权 → **配置** → 测量 → 数据同步
2. **协议优先级高**：参数配置指令（0x04/0x05）是 Alloop 协议的基础能力，所有业务场景都依赖
3. **用户价值直接**：
   - 用户信息影响算法精度（心率、血氧、卡路里等）
   - 测量间隔影响续航和数据密度
   - 监测计划直接关联核心健康功能
4. **阻塞后续功能**：
   - 设备绑定流程需要用户信息设置
   - 工作模式切换需要参数配置支持
   - 生产线测试需要硬件参数调整

## Scope

### 支持的参数类型

**重要说明**: 参数配置指令（0x04/0x05）是标准协议指令，可在正常模式和工厂模式下使用，只是应用场景不同。真正的"工厂模式指令"是协议 6.3 章节定义的命令（0x20-0x2E），它们有不同的数据帧格式（无 BCC 校验）。

#### 阶段1：日常使用参数（用户级功能）
- **测量间隔参数（type=0x20）**
  - 查询当前测量间隔模式（正常/节能）
  - 设置测量间隔模式
  - 影响：2.5min心率 vs 15min心率，5min血氧 vs 30min血氧
  - **协议**: § 7.4/7.5, type=0x20

- **用户信息参数（type=0x21）**
  - 查询用户信息（性别、年龄、体重、身高）
  - 设置用户信息
  - 影响：算法计算精度（心率、血氧、卡路里、运动强度等）
  - **协议**: § 7.4/7.5, type=0x21

- **OSA 监测计划参数（type=0x22）**
  - 查询 OSA 监测状态（关闭/监测中/待关闭）
  - 启动/关闭 OSA 监测
  - 支持睡眠保护机制（待关闭状态）
  - **协议**: § 7.4/7.5, type=0x22

- **自适应运动监测计划参数（type=0x23）**
  - 查询运动监测状态（启用/关闭）
  - 启用/关闭自动运动识别
  - **协议**: § 7.4/7.5, type=0x23

#### 阶段2：硬件校准参数（生产线/工程师级功能）
- **IDAC 参数（type=0x02）** - PPG 传感器校准
- **LED IDAC 偏置（type=0x03）** - LED 电流偏置校准
- **LED 电流（type=0x04）** - LED 电流设置
- **TIA 参数（type=0x05）** - 跨阻放大器参数
- **三轴传感器参数（type=0x0A）** - 加速度计校准
- **算法参数（type=0x10）** - 算法调试参数

**说明**：
- 硬件参数主要用于生产线校准和工程师调试
- 使用相同的协议指令（0x04/0x05）和数据帧格式
- 阶段2实现，确保 SDK 功能完整性
- 详见 `docs/设备参数配置说明.md` § 参数类型分类

### 与其他管理器的关系

| 管理器 | 关系 | 说明 |
|-------|------|------|
| **SessionManager** | 协作 | 工作模式设置（0x02）已在 SessionManager 实现，DeviceConfigManager 专注参数配置 |
| **MeasurementManager** | 依赖 | OSA 监测计划的设置会影响测量功能（需先关闭运动监测） |
| **DeviceStatusManager** | 协作 | 设备状态同步（0x10）包含测量间隔、监测计划状态 |
| **FactoryTestManager** | 隔离 | 工厂测试指令（协议 6.3, 0x20-0x2E）由 FactoryTestManager 负责，与参数配置指令不同 |

## Goals

### 主要目标
1. **完整的参数管理能力**
   - 支持所有参数类型的查询和设置（阶段1: 0x20-0x23，阶段2: 0x02-0x05, 0x0A, 0x10）
   - 提供类型安全的 API（枚举、数据模型）
   - 自动处理协议细节（字节序、BCC 校验）

2. **统一的基础架构**
   - 继承 BaseBusinessManager，复用命令发送逻辑
   - 使用 StreamManager\<T\> 管理实时数据流（如需要）
   - 遵循项目架构规范

3. **完善的数据模型**
   - `MeasurementInterval` - 测量间隔枚举（normal/eco）
   - `UserInfo` - 用户信息数据模型
   - `UserInfoRequest` - 用户信息设置请求
   - `OsaStatus` - OSA 监测状态枚举
   - `ParameterType` - 参数类型枚举（包含所有10种类型）

4. **良好的开发者体验**
   - 清晰的 API 命名（`getMeasurementInterval`, `setUserInfo`）
   - 在 AlloopDevice 暴露语义化方法（不直接暴露 manager）
   - 完整的文档注释和使用示例
   - 自动异常处理和错误提示

### 非目标
- ❌ 不包含参数持久化（由业务层决定）
- ❌ 不包含参数验证逻辑（如年龄范围、体重范围），由调用方负责
- ❌ 不包含工厂模式指令（协议 6.3, 0x20-0x2E），由 FactoryTestManager 负责

## Success Criteria

### 功能完整性
- ✅ 支持所有参数类型的查询（0x04, type=0x02-0x05, 0x0A, 0x10, 0x20-0x23）
- ✅ 支持所有参数类型的设置（0x05, type=0x02-0x05, 0x0A, 0x10, 0x20-0x23）
- ✅ 正确处理 OSA 监测的睡眠保护机制（待关闭状态）
- ✅ 正确处理性别字段的特殊逻辑（"其他"默认为"男性"）
- ✅ 所有参数类型都有对应的 Dart 数据模型

### 代码质量
- ✅ 继承 BaseBusinessManager，使用统一命令发送
- ✅ 所有协议解析有边界检查和错误处理
- ✅ 遵循项目命名规范和代码组织
- ✅ 完整的文档注释和使用示例
- ✅ 遵循 AlloopDevice API 设计模式（语义化方法，不暴露 manager）

### 可测试性
- ✅ 单元测试覆盖所有数据解析逻辑
- ✅ Mock 测试覆盖所有 API 方法

### 文档完善
- ✅ API 文档注释完整
- ✅ README 包含使用示例
- ✅ `设备参数配置说明.md` 文档已完善

## Risks & Mitigations

### 风险1: OSA 监测计划的复杂状态机
**描述**: OSA 监测有3种状态（关闭/监测中/待关闭），关闭逻辑复杂（睡眠保护）

**缓解措施**:
- 提供清晰的 API（在 AlloopDevice 上：`setOsaMonitoring(enable: bool, forceClose: bool?)`）
- 文档明确说明正常关闭 vs 强制关闭的区别
- 状态查询接口返回明确的枚举值（OsaStatus）

### 风险2: 用户信息参数的字节序和精度
**描述**: 体重使用大端 2 字节（kg*10），需要正确处理

**缓解措施**:
- 使用 ByteUtils 工具类统一处理字节序
- UserInfoRequest 接受 double（70.5kg），内部自动转换
- 单元测试覆盖边界情况

### 风险3: API 设计与架构一致性
**描述**: 需确保 API 设计符合 SDK 架构规范（不暴露 manager）

**缓解措施**:
- 参考现有 AlloopDevice 实现（connect(), authorize(), startHeartRateMeasurement() 等）
- DeviceConfigManager 保持私有，通过 AlloopDevice 的语义化方法调用
- 代码审查确保一致性

### 风险4: 硬件参数的测试覆盖
**描述**: 硬件参数的测试需要特殊设备或工厂环境

**缓解措施**:
- 阶段1先实现日常参数，积累经验
- 阶段2实现硬件参数时，使用 Mock 测试 + 文档说明
- 与硬件团队协作，获取测试支持

## Dependencies

### 代码依赖
- ✅ BaseBusinessManager（已实现）
- ✅ AlloopProtocolHandler（已实现）
- ✅ ByteUtils（已实现）
- ✅ AlloopCommand 常量（0x04/0x84, 0x05/0x85 已定义）

### 文档依赖
- ✅ `docs/设备参数配置说明.md`（已完善）
- ✅ `docs/Alloop蓝牙协议01.md` § 7.4-7.5（协议规范）

### 模型依赖（需创建）
- ❌ MeasurementInterval 枚举
- ❌ UserInfo 数据模型
- ❌ UserInfoRequest 请求模型
- ❌ OsaStatus 枚举
- ❌ ParameterType 枚举（包含所有10种类型）

## Timeline

### 阶段划分
- **阶段1（2-3天）**: 数据模型 + 日常参数（0x20-0x23）
  - MeasurementInterval, UserInfo, OsaStatus 枚举
  - 测量间隔、用户信息、OSA 监测、运动监测参数
  - AlloopDevice API 集成

- **阶段2（3-4天）**: 硬件参数（0x02-0x05, 0x0A, 0x10）
  - IdacConfig, LedCurrent, TiaConfig 数据模型
  - IDAC、LED、TIA、加速度、算法参数
  - 完善 ParameterType 枚举

- **阶段3（1-2天）**: 集成测试 + 文档完善
  - 单元测试、Mock 测试
  - README 更新、使用示例

**总计**: 6-9天

## Alternatives Considered

### 备选方案1: 合并到 SessionManager
**优点**: 减少管理器数量
**缺点**: SessionManager 职责过重，参数配置是独立的业务领域
**决策**: ❌ 不采用，保持职责清晰

### 备选方案2: 拆分为多个小管理器
**优点**: 每个管理器更小、更专注
**缺点**: 管理器数量过多，API 复杂
**决策**: ❌ 不采用，参数配置是统一的业务概念（0x04/0x05）

### 备选方案3: 当前方案（单一 DeviceConfigManager）
**优点**:
- 职责清晰（参数查询和设置）
- API 统一（所有参数操作在一个管理器）
- 便于扩展（未来添加新参数类型）
**决策**: ✅ 采用

## Stakeholders
- **SDK 开发者**: 实现管理器和数据模型
- **SDK 用户**: 调用参数配置 API
- **技术文档维护者**: 更新 README 和使用示例

## Open Questions
1. ⚠️ **硬件参数的验证逻辑是否由 SDK 提供？**
   - 当前决策：不提供，由调用方负责
   - 原因：验证规则可能随硬件版本变化，SDK 保持通用性

2. ⚠️ **是否需要参数变更通知流？**
   - 当前决策：暂不实现，设备状态同步（0x10）已包含部分参数信息
   - 未来可扩展：如需要，可添加 `parameterChangedStream`

3. ⚠️ **是否需要参数缓存？**
   - 当前决策：不实现，每次查询都发送协议指令
   - 原因：参数变更频率低，实时查询更可靠

## References
- [设备参数配置说明文档](../../../docs/设备参数配置说明.md)
- [Alloop蓝牙协议01](../../../docs/Alloop蓝牙协议01.md) § 7.4-7.5
- [BaseBusinessManager](../../../lib/src/core/managers/business/base/base_business_manager.dart)
- [SessionManager 参考实现](../../../lib/src/core/managers/business/session_manager.dart)
- [AlloopDevice API 设计参考](../../../lib/src/api/alloop_device.dart)
