# Spec: OSA Monitoring Plan Configuration

## Capability ID
`osa-monitoring`

## Overview
提供 OSA（睡眠呼吸暂停综合症）监测计划的查询和控制能力。OSA 监测计划具有复杂的状态机，支持睡眠保护机制。

**协议支持**:
- 查询: 0x04 (type=0x22) → 0x84
- 设置: 0x05 (type=0x22) → 0x85

**OSA 状态机**:
- 关闭 (0x00): 监测计划未启动
- 监测中 (0x01): 正在进行 OSA 监测
- 待关闭 (0x02): 用户请求关闭，但设备正在睡眠中，等待醒来后关闭（睡眠保护）

**睡眠保护机制**: 当用户在睡眠中请求关闭 OSA 监测时，设备会进入"待关闭"状态，等到用户醒来（退出睡眠状态）后才真正关闭监测，避免打断睡眠数据采集。

## ADDED Requirements

### Requirement: 查询 OSA 监测状态

The system SHALL provide the ability to query the 查询 osa 监测状态.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能查询设备的 OSA 监测状态，了解监测计划是否正在运行。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.getOsaStatus(deviceId)` 查询
- 发送 0x04 指令，type=0x22
- 解析 0x84 响应，提取 status 字段（1 字节）
- 返回 `OsaStatus` 枚举（off, monitoring, pendingClose）
- 错误响应抛出 `AlloopProtocolException`

#### Scenario: 查询关闭状态
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划未启动
- **WHEN** 调用 `getOsaStatus(deviceId)`
- **THEN** 返回 `OsaStatus.off`

#### Scenario: 查询监测中状态
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划正在运行
- **WHEN** 调用 `getOsaStatus(deviceId)`
- **THEN** 返回 `OsaStatus.monitoring`

#### Scenario: 查询待关闭状态
- **GIVEN** 设备已连接并授权
- **AND** 用户在睡眠中请求关闭 OSA 监测
- **WHEN** 调用 `getOsaStatus(deviceId)`
- **THEN** 返回 `OsaStatus.pendingClose`
- **NOTE**: 设备会在用户醒来后自动关闭监测

#### Scenario: 设备未连接
- **GIVEN** 设备未连接
- **WHEN** 调用 `getOsaStatus(deviceId)`
- **THEN** 抛出 `BleConnectionException`

---

### Requirement: 启动 OSA 监测

The system SHALL provide the ability to 启动 osa 监测.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能启动 OSA 监测计划，以监测我的睡眠呼吸暂停情况。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setOsaMonitoring(deviceId, enable: true)` 启动
- 发送 0x05 指令，type=0x22，status=0x01
- 解析 0x85 响应，验证 status=0x00
- status 非 0x00 时抛出 `AlloopProtocolException`

#### Scenario: 成功启动监测
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划当前关闭
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: true)`
- **THEN** 设备成功启动 OSA 监测
- **AND** 响应 status=0x00
- **AND** 后续查询状态返回 `OsaStatus.monitoring`

#### Scenario: 重复启动监测
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划已在运行中
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: true)`
- **THEN** 设备响应成功（幂等操作）
- **AND** 状态保持 `OsaStatus.monitoring`

---

### Requirement: 正常关闭 OSA 监测（睡眠保护）

The system SHALL provide the ability to 正常关闭 osa 监测（睡眠保护）.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能正常关闭 OSA 监测，但如果我正在睡眠中，设备应等到我醒来后再关闭，避免打断睡眠数据采集。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setOsaMonitoring(deviceId, enable: false)` 正常关闭
- 发送 0x05 指令，type=0x22，status=0x00
- 如果设备正在睡眠中，进入"待关闭"状态（0x02）
- 如果设备未在睡眠中，立即关闭监测
- 解析 0x85 响应，验证 status=0x00

#### Scenario: 非睡眠时关闭
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划正在运行
- **AND** 设备未在睡眠状态
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: false)`
- **THEN** 设备立即关闭 OSA 监测
- **AND** 响应 status=0x00
- **AND** 后续查询状态返回 `OsaStatus.off`

#### Scenario: 睡眠中关闭（睡眠保护）
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划正在运行
- **AND** 设备正在睡眠状态
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: false)`
- **THEN** 设备进入"待关闭"状态
- **AND** 响应 status=0x00
- **AND** 查询状态返回 `OsaStatus.pendingClose`
- **AND** 设备会在用户醒来后自动关闭监测

#### Scenario: 重复关闭监测
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划已关闭
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: false)`
- **THEN** 设备响应成功（幂等操作）
- **AND** 状态保持 `OsaStatus.off`

---

### Requirement: 强制关闭 OSA 监测（无睡眠保护）

The system SHALL provide the ability to 强制关闭 osa 监测（无睡眠保护）.

**Priority**: P1 (Should Have)

**User Story**: 作为用户，我希望能强制立即关闭 OSA 监测，即使我正在睡眠中（如设备故障、需要充电等紧急情况）。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setOsaMonitoring(deviceId, enable: false, forceClose: true)` 强制关闭
- 发送 0x05 指令，type=0x22，status=0x02
- 设备立即关闭监测，不进入"待关闭"状态
- 解析 0x85 响应，验证 status=0x00

#### Scenario: 睡眠中强制关闭
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划正在运行
- **AND** 设备正在睡眠状态
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: false, forceClose: true)`
- **THEN** 设备立即关闭 OSA 监测（不等待醒来）
- **AND** 响应 status=0x00
- **AND** 后续查询状态返回 `OsaStatus.off`
- **NOTE**: 可能导致睡眠数据不完整

#### Scenario: 非睡眠时强制关闭
- **GIVEN** 设备已连接并授权
- **AND** OSA 监测计划正在运行
- **AND** 设备未在睡眠状态
- **WHEN** 调用 `setOsaMonitoring(deviceId, enable: false, forceClose: true)`
- **THEN** 设备立即关闭 OSA 监测
- **AND** 效果同正常关闭

---

### Requirement: OsaStatus 枚举

The system SHALL provide a type-safe enumeration for osastatus 枚举.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望使用类型安全的 OSA 状态枚举而非魔法数字。

**Acceptance Criteria**:
- 提供 `OsaStatus` 枚举类
- 包含三个值：`off(0x00)`, `monitoring(0x01)`, `pendingClose(0x02)`
- 提供 `fromValue(int)` 工厂方法
- 无效值抛出 `ArgumentError`
- 提供 `toString()` 返回可读名称

#### Scenario: 从有效值创建
- **WHEN** 调用 `OsaStatus.fromValue(0x00)`
- **THEN** 返回 `OsaStatus.off`
- **WHEN** 调用 `OsaStatus.fromValue(0x01)`
- **THEN** 返回 `OsaStatus.monitoring`
- **WHEN** 调用 `OsaStatus.fromValue(0x02)`
- **THEN** 返回 `OsaStatus.pendingClose`

#### Scenario: 从无效值创建
- **WHEN** 调用 `OsaStatus.fromValue(0xFF)`
- **THEN** 抛出 `ArgumentError`
- **AND** 错误消息包含 "Invalid OSA status value"

---

### Requirement: 多设备支持

The system SHALL support 多设备支持.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时管理多个设备的 OSA 监测计划，各设备状态互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 独立查询和设置
- 不同设备的监测计划互不影响
- 设备断开后不影响其他设备

#### Scenario: 多设备独立监测
- **GIVEN** 设备 A 和设备 B 都已连接
- **WHEN** 启动设备 A 的 OSA 监测
- **AND** 设备 B 保持关闭
- **THEN** 查询设备 A 返回 `OsaStatus.monitoring`
- **AND** 查询设备 B 返回 `OsaStatus.off`

---

### Requirement: AlloopDevice 快捷方法

The AlloopDevice SHALL provide convenient shortcut methods for alloopdevice 快捷方法.

**Priority**: P1 (Should Have)

**User Story**: 作为开发者，我希望能通过设备实例直接调用，无需传递 deviceId。

**Acceptance Criteria**:
- `AlloopDevice` 提供 `getOsaStatus()` 方法
- `AlloopDevice` 提供 `setOsaMonitoring(enable, {forceClose})` 方法
- 内部自动使用 `device.id`

#### Scenario: 设备实例方法
- **GIVEN** 设备实例 `device`
- **WHEN** 调用 `device.getOsaStatus()`
- **THEN** 返回当前 OSA 状态
- **WHEN** 调用 `device.setOsaMonitoring(true)`
- **THEN** 启动 OSA 监测

---

## API Design

### Public API

```dart
class DeviceConfigManager extends BaseBusinessManager {
  /// 查询 OSA 监测状态
  ///
  /// 返回当前 OSA 监测计划的状态。
  ///
  /// **协议**: 0x04 (type=0x22) → 0x84
  ///
  /// **状态说明**:
  /// - `off`: 监测计划关闭
  /// - `monitoring`: 正在监测
  /// - `pendingClose`: 待关闭（睡眠保护）
  ///
  /// 示例:
  /// ```dart
  /// final status = await device.deviceConfigManager.getOsaStatus(deviceId);
  /// if (status == OsaStatus.pendingClose) {
  ///   print('等待用户醒来后自动关闭监测');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误
  Future<OsaStatus> getOsaStatus(String deviceId);

  /// 设置 OSA 监测状态
  ///
  /// 启动或关闭 OSA 监测计划。
  ///
  /// **协议**: 0x05 (type=0x22) → 0x85
  ///
  /// **睡眠保护机制**:
  /// - 正常关闭 (`forceClose=false`): 如果正在睡眠中，进入"待关闭"状态，等到醒来后自动关闭
  /// - 强制关闭 (`forceClose=true`): 立即关闭，不等待醒来（可能导致睡眠数据不完整）
  ///
  /// 示例:
  /// ```dart
  /// // 启动 OSA 监测
  /// await device.deviceConfigManager.setOsaMonitoring(deviceId, enable: true);
  ///
  /// // 正常关闭（睡眠保护）
  /// await device.deviceConfigManager.setOsaMonitoring(deviceId, enable: false);
  ///
  /// // 强制关闭（无睡眠保护）
  /// await device.deviceConfigManager.setOsaMonitoring(
  ///   deviceId,
  ///   enable: false,
  ///   forceClose: true,
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败
  Future<void> setOsaMonitoring(
    String deviceId, {
    required bool enable,
    bool forceClose = false,
  });
}

class AlloopDevice {
  /// 查询 OSA 监测状态（快捷方法）
  Future<OsaStatus> getOsaStatus() async {
    return deviceConfigManager.getOsaStatus(id);
  }

  /// 设置 OSA 监测状态（快捷方法）
  Future<void> setOsaMonitoring({
    required bool enable,
    bool forceClose = false,
  }) async {
    return deviceConfigManager.setOsaMonitoring(
      id,
      enable: enable,
      forceClose: forceClose,
    );
  }
}
```

### Data Model

```dart
/// OSA 监测状态枚举
enum OsaStatus {
  /// 监测计划关闭
  off(0x00),

  /// 正在监测中
  monitoring(0x01),

  /// 待关闭（睡眠保护：等待用户醒来后自动关闭）
  pendingClose(0x02);

  final int value;
  const OsaStatus(this.value);

  static OsaStatus fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid OSA status value: 0x${value.toRadixString(16)}',
      ),
    );
  }

  @override
  String toString() => name;
}
```

---

## Protocol Details

### 查询 OSA 监测状态 (0x04 → 0x84)

**请求帧**:
```
┌────┬──────┬─────┐
│ ID │ Type │ BCC │
├────┼──────┼─────┤
│0x04│ 0x22 │ ... │
└────┴──────┴─────┘
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x84│ 0x22 │ 1 byte │ ... │
└────┴──────┴────────┴─────┘

Status:
  0x00 - 监测计划关闭
  0x01 - 正在监测中
  0x02 - 待关闭（睡眠保护）
```

### 设置 OSA 监测状态 (0x05 → 0x85)

**请求帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x05│ 0x22 │ 1 byte │ ... │
└────┴──────┴────────┴─────┘

Status:
  0x00 - 关闭监测（正常关闭，睡眠保护）
  0x01 - 启动监测
  0x02 - 强制关闭监测（无睡眠保护）
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x85│ 0x22 │ 1 byte │ ... │
└────┴──────┴────────┴─────┘

Status:
  0x00 - 设置成功
  其他 - 设置失败
```

---

## Implementation Notes

### 协议参考
- 详细协议定义: `docs/Alloop蓝牙协议01.md` § 7.4 (查询)、§ 7.5 (设置)
- 协议常量: `AlloopCommand.parameterRequest` (0x04), `AlloopCommand.parameterSet` (0x05)

### 关键实现细节
1. **睡眠保护逻辑**: 正常关闭时，设备会检查是否在睡眠状态，如果是则进入"待关闭"状态
2. **强制关闭**: 使用 status=0x02，设备会立即关闭，不等待醒来
3. **状态机**: 三态状态机（off → monitoring → pendingClose → off）
4. **幂等操作**: 重复启动/关闭应该是安全的
5. **响应验证**: 使用 BaseBusinessManager.sendCommand() 自动验证

### 测试覆盖
- 单元测试: OsaStatus.fromValue() 边界情况
- Mock 测试:
  - 查询三种状态
  - 正常启动/关闭
  - 睡眠中正常关闭（进入待关闭）
  - 强制关闭
  - 幂等操作
- 集成测试: 实际设备的 OSA 监测启动、睡眠保护、强制关闭

---

## Dependencies

- BaseBusinessManager (继承)
- AlloopProtocolHandler (协议编解码)
- AlloopCommand (指令常量)

---

## Related Capabilities

- `device-status` - 状态同步（0x10）包含 monitorPlanStatus 字段
- `device-status` - 授权响应（0x81）包含 monitorPlanStatus 字段
- `measurement` - 启动测量指令（0x06 Cmd=0x04）可启动 OSAS 监测模式
- `adaptive-sports-monitoring` - 自适应运动监测计划
