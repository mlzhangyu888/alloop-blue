# Change: 添加工厂测试 - 电量测试指令

## Why

**问题/机会**：
当前 SDK 缺少工厂模式测试能力，无法在生产环境中对设备电池进行测试和校准。根据 Alloop 蓝牙协议 03 § 7.35，设备支持电量测试指令（0x26/0xA6），可以获取电池电压、ADC 值和电量等级，这对于生产质量保证至关重要。

**业务价值**：
- 生产质量保证：工厂可以测试电池是否正常工作
- 硬件校准：支持 ADC 电压校准功能
- 诊断支持：帮助排查电池相关问题

## What Changes

### 核心变更

1. **新增 FactoryTestManager 业务管理器**（新建）
   - 职责：管理所有工厂测试相关功能
   - 架构：继承 BaseBusinessManager，遵循现有架构模式
   - 初期功能：电量测试（未来扩展至 16 个工厂测试指令）

2. **新增 BatteryTestResponse 数据模型**（新建）
   - 解析电量测试响应数据（6 字节）
   - 字段：status, adData, voltage, batteryLevel
   - 支持成功/失败状态判断

3. **新增协议指令常量**（修改 `alloop_commands.dart`）
   - `batteryTest = 0x26`（请求）
   - `batteryTestResponse = 0xA6`（响应）

4. **集成到 AlloopDevice**（修改）
   - 添加 `factoryTestManager` getter
   - 初始化 FactoryTestManager 实例

5. **导出新模型和管理器**（修改 `alloop_blue.dart`）

### 非功能性变更

- 更新文档：README、QUICK_REFERENCE、CODE_MAP

### 不包含的变更（Non-Goals）

- ❌ 其他 15 个工厂测试指令（留待后续 Phase）
- ❌ 工厂模式状态管理（当前仅支持测试指令调用）
- ❌ UI 界面（SDK 层级）

## Impact

### 影响的能力（Affected Capabilities）

- **新增能力**：`factory-test`（工厂测试）
- **修改能力**：无
- **依赖能力**：`device-management`（设备管理）、`protocol-handler`（协议处理）

### 影响的代码

**新建文件**：
- `lib/src/models/battery_test_response.dart`
- `lib/src/core/managers/business/factory_test_manager.dart`
- `openspec/specs/factory-test/spec.md`

**修改文件**：
- `lib/src/core/constants/alloop_commands.dart`（+4 行，添加常量）
- `lib/src/api/alloop_device.dart`（+3 行，集成管理器）
- `lib/alloop_blue.dart`（+2 行，导出）
- `README.md`（+10 行，使用示例）
- `docs/QUICK_REFERENCE.md`（+2 行，API 索引）
- `docs/CODE_MAP.md`（+5 行，架构导航）

### 风险和缓解措施

| 风险 | 严重性 | 缓解措施 |
|------|--------|----------|
| 危险指令误用（ADC 校准、充电电流设置） | 🔴 高 | 1. 默认只允许安全指令（0x00 查询）<br>2. 危险指令需显式参数<br>3. 文档明确警告 |
| 未来扩展混乱（16 个工厂指令） | 🟡 中 | 1. 设计文档明确 6 阶段扩展计划<br>2. 单一职责：每个指令独立方法 |
| 与 SystemControlManager 职责重叠 | 🟢 低 | 1. SystemControlManager 负责用户级系统控制<br>2. FactoryTestManager 负责工厂级硬件测试 |

### Breaking Changes

**无 BREAKING 变更**。这是纯新增功能，不影响现有 API。

### 依赖变更

无新增外部依赖。

### 部署注意事项

- 需要设备处于工厂模式才能执行（协议层约束）
- 危险指令（ADC 校准、充电电流设置）需谨慎使用
- 建议先在测试设备上验证后再用于生产

### 迁移指南

无需迁移。现有代码完全兼容。

---

**变更规模**：小（Small）
- 新增代码：约 200 行（模型 ~50 行，管理器 ~80 行，测试 ~70 行）
- 修改代码：约 25 行（常量、集成、导出）
- 影响文件：9 个文件
- 开发时间：预估 1-2 天
