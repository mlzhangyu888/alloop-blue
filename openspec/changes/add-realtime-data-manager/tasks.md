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
- **Status**: 🔄 In Progress
- **Owner**: bluetooth-protocol-handler
- **Estimate**: 0.5天
- **Description**: 创建实时数据相关的所有 Dart 数据模型类
- **Subtasks**:
  - [ ] 创建 `lib/src/models/realtime/measurement_result.dart`
    - 支持心率（type=0x00）和血氧（type=0x01）两种类型
    - 支持工厂验证（type=0x10, 0x11）
  - [ ] 创建 `lib/src/models/realtime/sport_record.dart`
    - 实时运动记录（0x42）
  - [ ] 创建 `lib/src/models/realtime/ppg_data.dart`
    - PPG 原始数据（0x12）
    - 包含 PpgSample 和 PpgData 两个类
  - [ ] 创建 `lib/src/models/realtime/acc_data.dart`
    - 加速度原始数据（0x13）
    - 包含 AccSample 和 AccData 两个类
  - [ ] 创建 `lib/src/models/realtime/verification_data.dart`
    - 工厂验证数据（0x16 心率，0x17 血氧）
  - [ ] 创建 `lib/src/models/realtime/gyro_data.dart` (可选)
    - 陀螺仪数据（0x14）
  - [ ] 创建 `lib/src/models/realtime/quaternion_data.dart` (可选)
    - 四元数数据（0x18）
  - [ ] 在 `lib/alloop_blue.dart` 中导出所有新模型
- **Dependencies**: Task 1
- **Acceptance Criteria**:
  - [ ] 所有模型类包含 `fromBytes()` 工厂方法
  - [ ] 所有字段使用正确的字节序（大端）
  - [ ] 边界检查和异常处理完善
  - [ ] 协议表格中的重复数据组正确解析（如 PPG 的 `[6]:[15]` 标记）

---

### Phase 2: 核心流实现 (2-3天)

#### Task 3: 实现 RealtimeDataManager 基础框架
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 创建 RealtimeDataManager 类，继承 BaseBusinessManager
- **Subtasks**:
  - [ ] 创建 `lib/src/core/managers/business/realtime_data_manager.dart`
  - [ ] 继承 BaseBusinessManager
  - [ ] 初始化所有 StreamManager<T> 实例
  - [ ] 实现 dispose() 和 clearDevice() 方法
  - [ ] 添加统一的日志前缀
- **Dependencies**: Task 2
- **Acceptance Criteria**:
  - [ ] 类结构符合 design.md 架构
  - [ ] 所有 StreamManager 正确初始化
  - [ ] 资源清理逻辑完整

---

#### Task 4: 实现实时测量结果流 (0x15)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 1天
- **Description**: 实现心率/血氧测量结果的实时监听
- **Subtasks**:
  - [ ] 实现 `getMeasurementResultStream(String deviceId)`
  - [ ] 实现 `_subscribeToMeasurementResult(String deviceId)`
  - [ ] 实现 `_handleMeasurementResultSync(String deviceId, List<int> content)`
  - [ ] 注册协议处理器：监听 0x15
  - [ ] 发送 ACK 确认包（0x95）
  - [ ] 添加错误处理（解析失败仍发送 ACK）
- **Dependencies**: Task 3
- **Acceptance Criteria**:
  - [ ] 正确解析心率数据（type=0x00）
  - [ ] 正确解析血氧数据（type=0x01）
  - [ ] 无论解析成功或失败，都发送 ACK
  - [ ] 单元测试覆盖所有分支

---

#### Task 5: 实现实时运动记录流 (0x42)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现运动模式实时数据监听
- **Subtasks**:
  - [ ] 实现 `getSportRecordStream(String deviceId)`
  - [ ] 实现 `_subscribeToSportRecord(String deviceId)`
  - [ ] 实现 `_handleSportRecordSync(String deviceId, List<int> content)`
  - [ ] 注册协议处理器：监听 0x42
  - [ ] 发送 ACK 确认包（0xC2）
- **Dependencies**: Task 3
- **Acceptance Criteria**:
  - [ ] 正确解析运动记录（心率、步数、活动当量）
  - [ ] 区分 PPG 心率和 ACC 心率
  - [ ] 单元测试覆盖

---

### Phase 3: 工厂模式流实现 (3-4天)

#### Task 6: 实现分帧数据处理框架
- **Status**: ⏳ Pending
- **Owner**: bluetooth-protocol-handler
- **Estimate**: 1天
- **Description**: 创建通用的分帧数据重组器
- **Subtasks**:
  - [ ] 创建 `lib/src/core/protocol/frame_assembler.dart`
  - [ ] 实现 FrameAssembler 类（见 design.md）
  - [ ] 实现超时机制（5 秒自动清理）
  - [ ] 实现帧序校验（frameSeq 范围检查）
  - [ ] 实现数据重组（按序拼接所有帧）
- **Dependencies**: Task 5
- **Acceptance Criteria**:
  - [ ] 支持乱序帧接收
  - [ ] 超时自动触发回调
  - [ ] 重组数据正确无误
  - [ ] 单元测试覆盖（正常、乱序、超时、重复帧）

---

#### Task 7: 实现实时 PPG 数据流 (0x12)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 1天
- **Description**: 实现 PPG 原始数据的分帧接收与重组
- **Subtasks**:
  - [ ] 实现 `getPpgDataStream(String deviceId)`
  - [ ] 实现 `_subscribeToPpgData(String deviceId)`
  - [ ] 实现 `_handlePpgFrameSync(String deviceId, List<int> content)`
  - [ ] 集成 FrameAssembler 处理分帧
  - [ ] 注册协议处理器：监听 0x12
  - [ ] 发送 ACK 确认包（0x92）
    - 0x00 = 接收完整
    - 0x01 = 接收有误，请求重传
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [ ] 正确重组多帧 PPG 数据
  - [ ] 正确解析重复的 PPG 样本（4 个 LED）
  - [ ] 正确解析固定尾部元数据（IDAC, captureTime, rf）
  - [ ] 超时处理正确（发送 ACK 0x01）
  - [ ] 单元测试和集成测试覆盖

---

#### Task 8: 实现实时 ACC 数据流 (0x13)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现加速度原始数据的分帧接收与重组
- **Subtasks**:
  - [ ] 实现 `getAccDataStream(String deviceId)`
  - [ ] 实现 `_subscribeToAccData(String deviceId)`
  - [ ] 实现 `_handleAccFrameSync(String deviceId, List<int> content)`
  - [ ] 集成 FrameAssembler 处理分帧
  - [ ] 注册协议处理器：监听 0x13
  - [ ] 发送 ACK 确认包（0x93）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [ ] 正确重组多帧 ACC 数据
  - [ ] 正确解析三轴加速度（有符号 Int16）
  - [ ] 单元测试覆盖

---

#### Task 9: 实现算法验证心率流 (0x16)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现工厂模式心率验证数据监听
- **Subtasks**:
  - [ ] 实现 `getVerificationHrStream(String deviceId)`
  - [ ] 实现 `_subscribeToVerificationHr(String deviceId)`
  - [ ] 实现 `_handleVerificationHrSync(String deviceId, List<int> content)`
  - [ ] 注册协议处理器：监听 0x16
  - [ ] 发送 ACK 确认包（0x96）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [ ] 正确解析验证心率数据
  - [ ] 正确解析 debug note 信息（如果 debugInfo=1）

---

#### Task 10: 实现算法验证血氧流 (0x17)
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现工厂模式血氧验证数据监听
- **Subtasks**:
  - [ ] 实现 `getVerificationSpo2Stream(String deviceId)`
  - [ ] 实现 `_subscribeToVerificationSpo2(String deviceId)`
  - [ ] 实现 `_handleVerificationSpo2Sync(String deviceId, List<int> content)`
  - [ ] 注册协议处理器：监听 0x17
  - [ ] 发送 ACK 确认包（0x97）
- **Dependencies**: Task 6
- **Acceptance Criteria**:
  - [ ] 正确解析验证血氧数据

---

### Phase 4: 集成与测试 (1-2天)

#### Task 11: 在 AlloopDevice 中集成 RealtimeDataManager
- **Status**: ⏳ Pending
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 暴露 RealtimeDataManager API 给外部使用
- **Subtasks**:
  - [ ] 在 `AlloopDevice` 中初始化 RealtimeDataManager
  - [ ] 添加 `realtimeDataManager` getter
  - [ ] 设备断开时调用 `realtimeDataManager.clearDevice()`
  - [ ] 更新 `README.md` 使用示例
  - [ ] 更新 `docs/CODE_MAP.md` 架构说明
- **Dependencies**: Task 10
- **Acceptance Criteria**:
  - [ ] 外部可通过 `device.realtimeDataManager` 访问
  - [ ] 文档更新完整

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
- **Status**: ⏳ Pending (Optional)
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现陀螺仪原始数据的分帧接收与重组
- **Subtasks**:
  - [ ] 实现 `getGyroDataStream(String deviceId)`
  - [ ] 实现 `_subscribeToGyroData(String deviceId)`
  - [ ] 实现 `_handleGyroFrameSync(String deviceId, List<int> content)`
  - [ ] 集成 FrameAssembler 处理分帧
  - [ ] 注册协议处理器：监听 0x14
  - [ ] 发送 ACK 确认包（0x94）
- **Dependencies**: Task 12
- **Acceptance Criteria**:
  - [ ] 正确重组多帧 Gyro 数据
  - [ ] 正确解析三轴陀螺仪（有符号 Int16）

---

#### Task 14: 实现实时四元数数据流 (0x18)
- **Status**: ⏳ Pending (Optional)
- **Owner**: task-executor
- **Estimate**: 0.5天
- **Description**: 实现四元数姿态数据的分帧接收与重组
- **Subtasks**:
  - [ ] 实现 `getQuaternionDataStream(String deviceId)`
  - [ ] 实现 `_subscribeToQuaternionData(String deviceId)`
  - [ ] 实现 `_handleQuaternionFrameSync(String deviceId, List<int> content)`
  - [ ] 集成 FrameAssembler 处理分帧
  - [ ] 注册协议处理器：监听 0x18
  - [ ] 发送 ACK 确认包（0x98）
- **Dependencies**: Task 13
- **Acceptance Criteria**:
  - [ ] 正确重组多帧四元数数据
  - [ ] 正确解析 XYZW 四个分量（有符号 Int32）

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
| Phase 1: 需求分析与设计 | Task 1-2 | 1-2天 | 🔄 In Progress |
| Phase 2: 核心流实现 | Task 3-5 | 2-3天 | ⏳ Pending |
| Phase 3: 工厂模式流实现 | Task 6-10 | 3-4天 | ⏳ Pending |
| Phase 4: 集成与测试 | Task 11-12 | 1-2天 | ⏳ Pending |
| Phase 5: 扩展流实现 | Task 13-14 | 1-2天 | ⏳ Optional |
| **Total** | **14 tasks** | **8-13天** | |

## Notes

- ✅ = Completed
- 🔄 = In Progress
- ⏳ = Pending
- **Phase 5 为可选**，根据产品需求决定是否实现

---

**Tasks Status**: 1/14 Completed (7%)
**Created**: 2025-12-01
**Last Updated**: 2025-12-01
