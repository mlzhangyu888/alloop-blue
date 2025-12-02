# Proposal: Add RealtimeDataManager

## Change ID
`add-realtime-data-manager`

## Overview
实现实时数据管理器（RealtimeDataManager），负责接收和处理设备主动上报的各类实时数据流，完成测量控制的反馈闭环。

## Rationale

### 当前问题
- ✅ 已完成：SessionManager（会话授权）、DeviceStatusManager（设备状态）、MeasurementManager（测量控制）
- ❌ 缺失：虽然可以通过 MeasurementManager 启动测量（如心率、血氧、运动模式），但无法接收和展示测量数据
- **关键痛点**：测量功能不完整，用户启动测量后看不到任何数据

### 为什么现在做
1. **完成核心功能闭环**：MeasurementManager 启动测量 → RealtimeDataManager 接收数据 → 用户看到结果
2. **协议优先级高**：实时数据流（0x12-0x18, 0x42）是 Alloop 协议的核心能力之一
3. **用户价值直接**：心率、血氧、运动数据是用户最关心的核心指标
4. **阻塞后续功能**：历史数据同步、OTA 等功能依赖实时数据管理的设计模式

## Scope

### 支持的数据流类型（8种）

#### 核心流（优先级1 - 必须实现）
- **0x15 实时测量结果同步**：心率/血氧点测结果
- **0x42 实时运动记录同步**：运动模式实时数据（心率、步数、活动当量）

#### 工厂模式流（优先级2）
- **0x12 实时PPG数据同步**：PPG 原始数据（需分帧处理）
- **0x13 实时ACC数据同步**：加速度原始数据（需分帧处理）
- **0x16 算法验证心率测量同步**：工厂模式心率验证
- **0x17 算法验证血氧测量同步**：工厂模式血氧验证

#### 扩展流（优先级3 - 可选）
- **0x14 实时Gyro数据同步**：陀螺仪原始数据
- **0x18 实时四元数数据同步**：四元数姿态数据

### 与 MeasurementManager 的对应关系

| 测量命令（0x06 Cmd=X） | 触发的实时数据流 | 说明 |
|---------------------|-----------------|------|
| 0x01（心率点测） | 0x15 (type=0x00) | 实时心率结果 |
| 0x02（血氧点测） | 0x15 (type=0x01) | 实时血氧结果 |
| 0x03（运动模式） | 0x42 + 0x15 | 运动记录 + 测量结果 |
| 0x04（OSAS监测） | 无实时流 | 离线数据通过历史同步获取 |
| 0x11（心率算法验证，工厂） | 0x12 + 0x13 + 0x15 (type=0x10) + 0x16 | PPG + ACC + 实时结果 + 验证数据 |
| 0x12（血氧算法验证，工厂） | 0x12 + 0x13 + 0x15 (type=0x11) + 0x17 | PPG + ACC + 实时结果 + 验证数据 |

## Goals

### 主要目标
1. **统一流管理模式**：使用 StreamManager<T> 管理所有实时数据流
2. **分帧数据处理**：实现 PPG/ACC/Gyro/Quaternion 的分帧接收与重组
3. **可靠 ACK 机制**：即使解析失败也确保发送确认包（fire-and-forget）
4. **类型安全**：每种数据流有明确的数据模型（Dart 类）
5. **资源管理**：设备断开时自动清理流和订阅

### 非目标
- ❌ 不包含历史数据同步（由 HistorySyncManager 负责）
- ❌ 不包含数据持久化（由业务层决定）
- ❌ 不包含数据可视化（由 UI 层实现）

## Success Criteria

### 功能完整性
- ✅ 支持所有核心实时数据流（0x15, 0x42）
- ✅ 支持工厂模式验证流（0x12, 0x13, 0x16, 0x17）
- ✅ 正确处理分帧数据（PackCount, FrameTotal, FrameSeq）
- ✅ 所有数据流都有对应的 Dart 数据模型

### 代码质量
- ✅ 继承 BaseBusinessManager，使用统一命令发送
- ✅ 使用 StreamManager<T> 管理流生命周期
- ✅ 所有协议解析有边界检查和错误处理
- ✅ ACK 确认包使用 fire-and-forget 模式

### 可测试性
- ✅ 单元测试覆盖所有数据解析逻辑
- ✅ 集成测试验证与 MeasurementManager 的配合

## Timeline

### Phase 1: 核心流（2-3天）
- 实现 RealtimeDataManager 基础框架
- 实现 0x15 实时测量结果流
- 实现 0x42 实时运动记录流
- 创建核心数据模型（MeasurementResult, SportRecord）

### Phase 2: 工厂模式流（3-4天）
- 实现分帧数据处理框架
- 实现 0x12 PPG 数据流（含分帧重组）
- 实现 0x13 ACC 数据流（含分帧重组）
- 实现 0x16 心率验证流、0x17 血氧验证流
- 创建工厂模式数据模型（PpgData, AccData, VerificationData）

### Phase 3: 集成与测试（1-2天）
- 在 AlloopDevice 中集成 RealtimeDataManager
- 编写单元测试和集成测试
- 更新 README 和文档

### Phase 4: 扩展流（可选，1-2天）
- 实现 0x14 Gyro 数据流
- 实现 0x18 四元数数据流

## Risks and Mitigations

### Risk 1: 分帧数据处理复杂度高
- **风险**：PPG/ACC 数据分多帧发送，需要正确处理丢帧、乱序
- **缓解**：
  - 使用 PackCount 追踪数据包序列
  - 使用 FrameTotal/FrameSeq 校验帧完整性
  - 设计超时机制，超时自动清理未完成的分帧数据

### Risk 2: 协议表格阅读错误
- **风险**：协议文档使用 `...` 和 `[6]:[15]` 特殊标记，容易误解
- **缓解**：
  - 已创建《测量控制与实时数据流说明.md》详细解释协议标记
  - 协议解析代码添加详细注释说明重复组和固定元数据的区别

### Risk 3: ACK 确认包遗漏导致设备阻塞
- **风险**：如果未及时发送 ACK，设备可能停止发送数据
- **缓解**：
  - 使用 fire-and-forget 模式发送 ACK
  - 即使解析失败也必须发送 ACK
  - ACK 发送失败记录日志但不抛异常

## Dependencies

### 内部依赖
- ✅ BaseBusinessManager（已完成）：提供统一命令发送
- ✅ StreamManager<T>（已完成）：提供流管理能力
- ✅ AlloopProtocolHandler（已完成）：提供协议编解码和 sendAck() 方法
- ✅ MeasurementManager（已完成）：启动测量触发数据流

### 外部依赖
- ✅ flutter_blue_plus：底层 BLE 通信
- ✅ Alloop 蓝牙协议文档：协议02 § 7.12-7.21

## Alternatives Considered

### Alternative 1: 将实时数据管理合并到 MeasurementManager
- **优点**：模块更少，测量和数据接收在同一个类
- **缺点**：
  - MeasurementManager 职责过重
  - 工厂模式验证流与普通测量耦合
  - 违反单一职责原则
- **结论**：不采用

### Alternative 2: 每种数据流创建独立管理器
- **优点**：职责极度清晰
- **缺点**：
  - 管理器数量爆炸（8个）
  - 代码重复严重
  - API 复杂度高
- **结论**：不采用

### Alternative 3: 使用单个通用 Stream<RawResponse>
- **优点**：实现简单
- **缺点**：
  - 失去类型安全
  - 业务层需要手动解析协议
  - 违反 SDK 封装目标
- **结论**：不采用

## Open Questions

1. **Gyro 和四元数数据流的优先级**
   - 当前定为可选（Phase 4）
   - 如果产品需求明确，可提前到 Phase 2

2. **分帧数据的内存管理策略**
   - 当前计划：超时 5 秒自动清理未完成的分帧数据
   - 待讨论：是否需要支持更长的超时时间？

3. **工厂模式流的用户场景**
   - 工厂模式流（0x12, 0x13, 0x16, 0x17）主要用于产线测试
   - 是否需要在用户模式下暴露？（建议不暴露，仅供内部调试）

## References

- [测量控制与实时数据流说明](../../docs/测量控制与实时数据流说明.md)
- [Alloop蓝牙协议02](../../docs/Alloop蓝牙协议02.md) § 7.12-7.21
- [DeviceStatusManager 实现](../../lib/src/core/managers/business/device_status_manager.dart)（参考模式）
- [MeasurementManager 实现](../../lib/src/core/managers/business/measurement_manager.dart)（关联管理器）

---

**Proposal Status**: Draft
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
