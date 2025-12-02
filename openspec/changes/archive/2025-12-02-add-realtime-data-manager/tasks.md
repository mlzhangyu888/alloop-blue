# Tasks: Add RealtimeDataManager

## Task List

### Phase 1: 需求分析与设计 (1-2天)

#### Task 1: 分析需求与协议映射
- **Status**: ✅ Completed
- **Owner**: bluetooth-protocol-handler
- **Description**: 梳理 RealtimeDataManager 需要支持的所有数据流类型
- **Deliverables**:
  - [x] 协议指令对应关系表（测量命令 → 数据流）
  - [x] 数据流优先级评估（核心流、工厂流、扩展流）
  - [x] 分帧处理需求分析（哪些数据需要分帧）
  - [x] 创建《测量控制与实时数据流说明.md》文档
- **Dependencies**: None
- **Notes**: 已完成，文档位于 `docs/测量控制与实时数据流说明.md`

---

#### Task 2: 设计数据模型
- **Status**: ✅ Completed
- **Owner**: bluetooth-protocol-handler
- **Estimate**: 0.5天
- **Description**: 创建实时数据相关的所有 Dart 数据模型类
- **Subtasks**:
  - [x] 创建 `lib/src/models/realtime/measurement_result.dart`
    - 支持心率（type=0x00）和血氧（type=0x01）两种类型
    - 支持工厂验证（type=0x10, 0x11）
  - [x] 创建 `lib/src/models/realtime/sport_record.dart`
    - 实时运动记录（0x42）
  - [x] 创建 `lib/src/models/realtime/ppg_data.dart`
    - PPG 原始数据（0x12）
    - 包含 PpgSample 和 PpgData 两个类
  - [x] 创建 `lib/src/models/realtime/acc_data.dart`
    - 加速度原始数据（0x13）
    - 包含 AccSample 和 AccData 两个类
  - [x] 创建 `lib/src/models/realtime/verification_data.dart`
    - 工厂验证数据（0x16 心率，0x17 血氧）
  - [x] 创建 `lib/src/models/realtime/gyro_data.dart`
    - 陀螺仪数据（0x14）
  - [x] 创建 `lib/src/models/realtime/sflp_data.dart`
    - 四元数数据（0x18，SFLP = Sensor Fusion Low Power）
  - [x] 在 `lib/alloop_blue.dart` 中导出所有新模型
- **Dependencies**: Task 1
- **Acceptance Criteria**:
  - [x] 所有模型类包含 `fromBytes()` 工厂方法
  - [x] 所有字段使用正确的字节序（大端）
  - [x] 边界检查和异常处理完善
  - [x] 协议表格中的重复数据组正确解析（如 PPG 的 `[6]:[15]` 标记）

---

### Phase 2: 核心流实现 (2-3天)

#### Task 3: 实现 RealtimeDataManager 基础框架
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 创建 RealtimeDataManager 类，继承 BaseBusinessManager
- **Subtasks**:
  - [x] 创建 `lib/src/core/managers/business/realtime_data_manager.dart`
  - [x] 继承 BaseBusinessManager
  - [x] 初始化所有 StreamManager<T> 实例
  - [x] 实现 dispose() 和 clearDevice() 方法
  - [x] 添加统一的日志前缀
- **Dependencies**: Task 2
- **Acceptance Criteria**:
  - [x] 类结构符合 design.md 架构
  - [x] 所有 StreamManager 正确初始化
  - [x] 资源清理逻辑完整

---

#### Task 4: 实现实时测量结果流 (0x15)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 1天
- **Description**: 实现心率/血氧测量结果的实时监听
- **Subtasks**:
  - [x] 实现 `getMeasurementResultStream(String deviceId)`
  - [x] 实现 `_subscribeToMeasurementResult(String deviceId)`
  - [x] 注册协议处理器：监听 0x15
  - [x] 发送 ACK 确认包（0x95）
  - [x] 添加错误处理（解析失败仍发送 ACK）
- **Dependencies**: Task 3
- **Acceptance Criteria**:
  - [x] 正确解析心率数据（type=0x00）
  - [x] 正确解析血氧数据（type=0x01）
  - [x] 无论解析成功或失败，都发送 ACK

---

#### Task 5: 实现实时运动记录流 (0x42)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现运动模式实时数据监听
- **Subtasks**:
  - [x] 实现 `getSportRecordStream(String deviceId)`
  - [x] 实现 `_subscribeToSportRecord(String deviceId)`
  - [x] 注册协议处理器：监听 0x42
  - [x] 发送 ACK 确认包（0xC2）
- **Dependencies**: Task 3
- **Acceptance Criteria**:
  - [x] 正确解析运动记录（心率、步数、活动当量）
  - [x] 区分 PPG 心率和 ACC 心率

---

### Phase 3: 工厂模式流实现 (3-4天)

#### Task 6: 实现分帧数据处理框架
- **Status**: ✅ Completed
- **Owner**: bluetooth-protocol-handler
- **Estimate**: 1天
- **Description**: 创建通用的分帧数据重组器
- **Subtasks**:
  - [x] 创建 `lib/src/core/protocol/frame_assembler.dart`
  - [x] 实现 FrameAssembler 类
  - [x] 实现超时机制（5 秒自动清理）
  - [x] 实现帧序校验（frameSeq 范围检查）
  - [x] 实现数据重组（按序拼接所有帧）
  - [x] **代码优化**：实现泛型分帧处理器 `_handleFramedData<T>`
    - 将 4 个重复的帧处理方法（PPG, ACC, Gyro, SFLP）从 280 行减少到 118 行
    - 保持类型安全、可读性和调试能力
    - 通过泛型参数和函数回调实现优雅复用
- **Dependencies**: Task 5
- **Acceptance Criteria**:
  - [x] 支持乱序帧接收
  - [x] 超时自动触发回调
  - [x] 重组数据正确无误
  - [x] 代码重复率降低 58%（从 280 行到 118 行）

---

#### Task 7: 实现实时 PPG 数据流 (0x12)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 1天
- **Description**: 实现 PPG 原始数据的分帧接收与重组
- **Subtasks**:
  - [x] 实现 `getPpgDataStream(String deviceId)`
  - [x] 实现 `_subscribeToPpgData(String deviceId)`
  - [x] 实现 `_handlePpgFrame(String deviceId, List<int> content)`
  - [x] 集成 FrameAssembler 处理分帧
  - [x] 注册协议处理器：监听 0x12
  - [x] 发送 ACK 确认包（0x92）
    - 0x00 = 接收完整
    - 0x01 = 接收有误，请求重传
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [x] 正确重组多帧 PPG 数据
  - [x] 正确解析重复的 PPG 样本（4 个 LED）
  - [x] 正确解析固定尾部元数据（IDAC, captureTime, rf）
  - [x] 超时处理正确（发送 ACK 0x01）

---

#### Task 8: 实现实时 ACC 数据流 (0x13)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现加速度原始数据的分帧接收与重组
- **Subtasks**:
  - [x] 实现 `getAccDataStream(String deviceId)`
  - [x] 实现 `_subscribeToAccData(String deviceId)`
  - [x] 实现 `_handleAccFrame(String deviceId, List<int> content)`
  - [x] 集成 FrameAssembler 处理分帧
  - [x] 注册协议处理器：监听 0x13
  - [x] 发送 ACK 确认包（0x93）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [x] 正确重组多帧 ACC 数据
  - [x] 正确解析三轴加速度（有符号 Int16）

---

#### Task 9: 实现算法验证心率流 (0x16)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现工厂模式心率验证数据监听
- **Subtasks**:
  - [x] 实现 `getVerificationHrStream(String deviceId)`
  - [x] 实现 `_subscribeToVerificationHr(String deviceId)`
  - [x] 注册协议处理器：监听 0x16
  - [x] 发送 ACK 确认包（0x96）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [x] 正确解析验证心率数据
  - [x] 正确解析 debug note 信息（如果 debugInfo=1）

---

#### Task 10: 实现算法验证血氧流 (0x17)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现工厂模式血氧验证数据监听
- **Subtasks**:
  - [x] 实现 `getVerificationSpo2Stream(String deviceId)`
  - [x] 实现 `_subscribeToVerificationSpo2(String deviceId)`
  - [x] 注册协议处理器：监听 0x17
  - [x] 发送 ACK 确认包（0x97）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [x] 正确解析验证血氧数据

---

### Phase 4: 集成与测试 (1-2天)

#### Task 11: 在 AlloopDevice 中集成 RealtimeDataManager
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 暴露 RealtimeDataManager API 给外部使用
- **Subtasks**:
  - [x] 在 `AlloopDevice` 中初始化 RealtimeDataManager
  - [x] 添加 `realtimeDataManager` getter
  - [x] 设备断开时调用 `realtimeDataManager.clearDevice()`
  - [x] 在 `AlloopDevice` 中添加使用示例注释
- **Dependencies**: Task 10
- **Acceptance Criteria**:
  - [x] 外部可通过 `device.realtimeDataManager` 访问
- **Notes**: 文档更新可在后续完善

---

#### Task 12: 编写单元测试和集成测试
- **Status**: ⏳ Pending
- **Owner**: bluetooth-quality-assurance
- **Estimate**: 1天
- **Description**: 完善测试覆盖率
- **Subtasks**:
  - [ ] 单元测试：所有数据模型的 `fromBytes()` 方法
  - [ ] 单元测试：FrameAssembler 类（正常、乱序、超时、重复帧）
  - [ ] 单元测试：RealtimeDataManager 各流订阅与取消
  - [ ] 集成测试：MeasurementManager + RealtimeDataManager 配合
    - 启动心率测量 → 接收 0x15 数据
    - 启动运动模式 → 接收 0x42 数据
    - 启动工厂验证 → 接收 0x12, 0x13, 0x16 数据
  - [ ] 性能测试：高频数据流（100Hz PPG）的内存和性能
- **Dependencies**: Task 11
- **Acceptance Criteria**:
  - [ ] 单元测试覆盖率 > 80%
  - [ ] 所有集成测试通过
  - [ ] 无内存泄漏

---

### Phase 5: 扩展流实现 (1-2天，可选)

#### Task 13: 实现实时 Gyro 数据流 (0x14)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现陀螺仪原始数据的分帧接收与重组
- **Subtasks**:
  - [x] 实现 `getGyroDataStream(String deviceId)`
  - [x] 实现 `_subscribeToGyroData(String deviceId)`
  - [x] 实现 `_handleGyroFrame(String deviceId, List<int> content)`
  - [x] 集成 FrameAssembler 处理分帧
  - [x] 注册协议处理器：监听 0x14
  - [x] 发送 ACK 确认包（0x94）
- **Dependencies**: Task 12
- **Acceptance Criteria**:
  - [x] 正确重组多帧 Gyro 数据
  - [x] 正确解析三轴陀螺仪（有符号 Int16）
- **Deliverables**:
  - [x] 数据模型：`lib/src/models/realtime/gyro_data.dart`
  - [x] RealtimeDataManager 集成完成
  - [x] 在 `lib/alloop_blue.dart` 中导出

---

#### Task 14: 实现实时四元数数据流 (0x18)
- **Status**: ✅ Completed
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现四元数姿态数据的分帧接收与重组
- **Subtasks**:
  - [x] 实现 `getSflpDataStream(String deviceId)`
  - [x] 实现 `_subscribeToSflpData(String deviceId)`
  - [x] 实现 `_handleSflpFrame(String deviceId, List<int> content)`
  - [x] 集成 FrameAssembler 处理分帧
  - [x] 注册协议处理器：监听 0x18
  - [x] 发送 ACK 确认包（0x98）
- **Dependencies**: Task 13
- **Acceptance Criteria**:
  - [x] 正确重组多帧四元数数据
  - [x] 正确解析 XYZW 四个分量（有符号 Int32）
- **Deliverables**:
  - [x] 数据模型：`lib/src/models/realtime/sflp_data.dart`
  - [x] RealtimeDataManager 集成完成
  - [x] 在 `lib/alloop_blue.dart` 中导出

---

## Task Dependency Graph

```
Task 1 (需求分析) ✅
    ↓
Task 2 (数据模型设计) 🔄
    ↓
Task 3 (基础框架)
    ↓
    ├─→ Task 4 (0x15 测量结果流)
    └─→ Task 5 (0x42 运动记录流)
            ↓
        Task 6 (分帧框架)
            ↓
            ├─→ Task 7 (0x12 PPG)
            ├─→ Task 8 (0x13 ACC)
            ├─→ Task 9 (0x16 心率验证)
            └─→ Task 10 (0x17 血氧验证)
                    ↓
                Task 11 (集成到 AlloopDevice)
                    ↓
                Task 12 (测试)
                    ↓
                    ├─→ Task 13 (0x14 Gyro, 可选)
                    └─→ Task 14 (0x18 四元数, 可选)
```

## Timeline Summary

| Phase | Tasks | Estimate | Status |
|-------|-------|----------|--------|
| Phase 1: 需求分析与设计 | Task 1-2 | 1-2天 | ✅ Completed |
| Phase 2: 核心流实现 | Task 3-5 | 2-3天 | ✅ Completed |
| Phase 3: 工厂模式流实现 | Task 6-10 | 3-4天 | ✅ Completed |
| Phase 4: 集成与测试 | Task 11-12 | 1-2天 | 🔄 In Progress |
| Phase 5: 扩展流实现 | Task 13-14 | 1-2天 | ✅ Completed |
| **Total** | **14 tasks** | **8-13天** | **13/14 (93%)** |

## Notes

- ✅ = Completed
- 🔄 = In Progress
- ⏳ = Pending
- **Phase 5 为可选**，根据产品需求决定是否实现

---

**Tasks Status**: 13/14 Completed (93%)

**✅ Completed Tasks**:
- Task 1: ✅ 需求分析与协议映射
- Task 2: ✅ 设计数据模型（所有 7 个模型）
- Task 3: ✅ 实现 RealtimeDataManager 基础框架
- Task 4: ✅ 实现实时测量结果流 (0x15)
- Task 5: ✅ 实现实时运动记录流 (0x42)
- Task 6: ✅ 实现分帧数据处理框架（FrameAssembler）
- Task 7: ✅ 实现实时 PPG 数据流 (0x12)
- Task 8: ✅ 实现实时 ACC 数据流 (0x13)
- Task 9: ✅ 实现算法验证心率流 (0x16)
- Task 10: ✅ 实现算法验证血氧流 (0x17)
- Task 11: ✅ 在 AlloopDevice 中集成 RealtimeDataManager
- Task 13: ✅ 实现实时 Gyro 数据流 (0x14)
- Task 14: ✅ 实现实时四元数数据流 (0x18)

**⏳ Pending Tasks**:
- Task 12: ⏳ 编写单元测试和集成测试（待完成）

**Created**: 2025-12-01
**Last Updated**: 2025-12-02

**Summary**: RealtimeDataManager 的核心功能已全部实现完成，包括所有 8 种实时数据流的监听、分帧重组、ACK 响应等。仅剩单元测试和集成测试待完善。
