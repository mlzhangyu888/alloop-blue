# Spec: Adaptive Sports Monitoring Plan Configuration

## Capability ID
`adaptive-sports-monitoring`

## Overview
提供自适应运动监测计划的查询和控制能力。启用后，设备会自动识别用户的运动类型（如健走、跑步、骑行、球类运动等）并记录运动数据。

**协议支持**:
- 查询: 0x04 (type=0x23) → 0x84
- 设置: 0x05 (type=0x23) → 0x85

**运动类型识别**:
- 自动健走
- 自动跑步
- 自动户外骑行
- 球类运动
- 其他运动类型（待定）

## ADDED Requirements

### Requirement: 查询运动监测状态

The system SHALL provide the ability to query the 查询运动监测状态.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能查询设备的自适应运动监测状态，了解监测计划是否已启用。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.getSportsMonitoringStatus(deviceId)` 查询
- 发送 0x04 指令，type=0x23
- 解析 0x84 响应，提取 status 字段（1 字节）
- 返回 `bool`（true=启用，false=关闭）
- 错误响应抛出 `AlloopProtocolException`

#### Scenario: 查询启用状态
- **GIVEN** 设备已连接并授权
- **AND** 自适应运动监测计划已启用
- **WHEN** 调用 `getSportsMonitoringStatus(deviceId)`
- **THEN** 返回 `true`

#### Scenario: 查询关闭状态
- **GIVEN** 设备已连接并授权
- **AND** 自适应运动监测计划已关闭
- **WHEN** 调用 `getSportsMonitoringStatus(deviceId)`
- **THEN** 返回 `false`

#### Scenario: 设备未连接
- **GIVEN** 设备未连接
- **WHEN** 调用 `getSportsMonitoringStatus(deviceId)`
- **THEN** 抛出 `BleConnectionException`

---

### Requirement: 启用运动监测

The system SHALL implement 启用运动监测.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能启用自适应运动监测计划，让设备自动识别并记录我的运动活动。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setSportsMonitoring(deviceId, enable: true)` 启用
- 发送 0x05 指令，type=0x23，status=0x01
- 解析 0x85 响应，验证 status=0x00
- status 非 0x00 时抛出 `AlloopProtocolException`

#### Scenario: 成功启用监测
- **GIVEN** 设备已连接并授权
- **AND** 运动监测计划当前关闭
- **WHEN** 调用 `setSportsMonitoring(deviceId, enable: true)`
- **THEN** 设备成功启用运动监测
- **AND** 响应 status=0x00
- **AND** 后续查询状态返回 `true`
- **AND** 设备开始自动识别运动类型

#### Scenario: 重复启用监测
- **GIVEN** 设备已连接并授权
- **AND** 运动监测计划已启用
- **WHEN** 调用 `setSportsMonitoring(deviceId, enable: true)`
- **THEN** 设备响应成功（幂等操作）
- **AND** 状态保持启用

---

### Requirement: 关闭运动监测

The system SHALL provide the ability to 关闭运动监测.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能关闭自适应运动监测计划，停止自动运动识别。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setSportsMonitoring(deviceId, enable: false)` 关闭
- 发送 0x05 指令，type=0x23，status=0x00
- 解析 0x85 响应，验证 status=0x00
- status 非 0x00 时抛出 `AlloopProtocolException`

#### Scenario: 成功关闭监测
- **GIVEN** 设备已连接并授权
- **AND** 运动监测计划已启用
- **WHEN** 调用 `setSportsMonitoring(deviceId, enable: false)`
- **THEN** 设备成功关闭运动监测
- **AND** 响应 status=0x00
- **AND** 后续查询状态返回 `false`
- **AND** 设备停止自动识别运动类型

#### Scenario: 重复关闭监测
- **GIVEN** 设备已连接并授权
- **AND** 运动监测计划已关闭
- **WHEN** 调用 `setSportsMonitoring(deviceId, enable: false)`
- **THEN** 设备响应成功（幂等操作）
- **AND** 状态保持关闭

---

### Requirement: 多设备支持

The system SHALL support 多设备支持.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时管理多个设备的运动监测计划，各设备状态互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 独立查询和设置
- 不同设备的监测计划互不影响
- 设备断开后不影响其他设备

#### Scenario: 多设备独立配置
- **GIVEN** 设备 A 和设备 B 都已连接
- **WHEN** 启用设备 A 的运动监测
- **AND** 关闭设备 B 的运动监测
- **THEN** 查询设备 A 返回 `true`
- **AND** 查询设备 B 返回 `false`

---

### Requirement: AlloopDevice 快捷方法

The AlloopDevice SHALL provide convenient shortcut methods for alloopdevice 快捷方法.

**Priority**: P1 (Should Have)

**User Story**: 作为开发者，我希望能通过设备实例直接调用，无需传递 deviceId。

**Acceptance Criteria**:
- `AlloopDevice` 提供 `getSportsMonitoringStatus()` 方法
- `AlloopDevice` 提供 `setSportsMonitoring(enable)` 方法
- 内部自动使用 `device.id`

#### Scenario: 设备实例方法
- **GIVEN** 设备实例 `device`
- **WHEN** 调用 `device.getSportsMonitoringStatus()`
- **THEN** 返回当前运动监测状态
- **WHEN** 调用 `device.setSportsMonitoring(true)`
- **THEN** 启用运动监测

---

### Requirement: 与 OSA 监测的交互

The system SHALL define clear interaction rules for 与 osa 监测的交互.

**Priority**: P1 (Should Have)

**User Story**: 作为系统，我希望明确运动监测与 OSA 监测的交互规则，避免冲突。

**Acceptance Criteria**:
- 运动监测和 OSA 监测可以同时启用
- 两种监测计划相互独立，互不影响
- 文档明确说明两者的交互关系

#### Scenario: 同时启用两种监测
- **GIVEN** 设备已连接并授权
- **WHEN** 启用运动监测
- **AND** 启用 OSA 监测
- **THEN** 两种监测都正常运行
- **AND** 运动监测继续识别运动类型
- **AND** OSA 监测继续监测睡眠呼吸暂停

---

## API Design

### Public API

```dart
class DeviceConfigManager extends BaseBusinessManager {
  /// 查询自适应运动监测状态
  ///
  /// 返回自适应运动监测计划是否已启用。启用后，设备会自动识别
  /// 用户的运动类型（如健走、跑步、骑行等）并记录运动数据。
  ///
  /// **协议**: 0x04 (type=0x23) → 0x84
  ///
  /// 示例:
  /// ```dart
  /// final isEnabled = await device.deviceConfigManager.getSportsMonitoringStatus(deviceId);
  /// if (isEnabled) {
  ///   print('自动运动识别已启用');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误
  Future<bool> getSportsMonitoringStatus(String deviceId);

  /// 设置自适应运动监测状态
  ///
  /// 启用或关闭自适应运动监测计划。
  ///
  /// **协议**: 0x05 (type=0x23) → 0x85
  ///
  /// **自动识别的运动类型**:
  /// - 自动健走
  /// - 自动跑步
  /// - 自动户外骑行
  /// - 球类运动
  ///
  /// 示例:
  /// ```dart
  /// // 启用自动运动识别
  /// await device.deviceConfigManager.setSportsMonitoring(deviceId, enable: true);
  /// print('设备会自动识别并记录运动活动');
  ///
  /// // 关闭自动运动识别
  /// await device.deviceConfigManager.setSportsMonitoring(deviceId, enable: false);
  /// print('已停止自动运动识别');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败
  Future<void> setSportsMonitoring(String deviceId, {required bool enable});
}

class AlloopDevice {
  /// 查询自适应运动监测状态（快捷方法）
  Future<bool> getSportsMonitoringStatus() async {
    return deviceConfigManager.getSportsMonitoringStatus(id);
  }

  /// 设置自适应运动监测状态（快捷方法）
  Future<void> setSportsMonitoring({required bool enable}) async {
    return deviceConfigManager.setSportsMonitoring(id, enable: enable);
  }
}
```

---

## Protocol Details

### 查询运动监测状态 (0x04 → 0x84)

**请求帧**:
```
┌────┬──────┬─────┐
│ ID │ Type │ BCC │
├────┼──────┼─────┤
│0x04│ 0x23 │ ... │
└────┴──────┴─────┘
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x84│ 0x23 │ 1 byte │ ... │
└────┴──────┴────────┴─────┘

Status:
  0x00 - 运动监测计划关闭
  0x01 - 运动监测计划启用
```

### 设置运动监测状态 (0x05 → 0x85)

**请求帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x05│ 0x23 │ 1 byte │ ... │
└────┴──────┴────────┴─────┘

Status:
  0x00 - 关闭运动监测计划
  0x01 - 启用运动监测计划
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x85│ 0x23 │ 1 byte │ ... │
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
1. **简单开关**: 只有两种状态（启用/关闭），无复杂状态机
2. **自动识别**: 启用后，设备会自动检测运动类型并记录
3. **历史数据**: 自动识别的运动会生成历史运动特征记录（0x4A）
4. **幂等操作**: 重复启用/关闭应该是安全的
5. **响应验证**: 使用 BaseBusinessManager.sendCommand() 自动验证

### 测试覆盖
- 单元测试: 状态值边界检查
- Mock 测试:
  - 查询启用/关闭状态
  - 启用监测
  - 关闭监测
  - 幂等操作
- 集成测试: 实际设备的运动监测启用/关闭、自动识别验证

---

## Dependencies

- BaseBusinessManager (继承)
- AlloopProtocolHandler (协议编解码)
- AlloopCommand (指令常量)

---

## Related Capabilities

- `device-status` - 状态同步（0x10）包含 sportsMonitor 字段
- `device-status` - 授权响应（0x81）包含 sportsMonitor 字段
- `osa-monitoring` - OSA 监测计划（可同时启用）
- `history-data-sync` - 自动运动特征同步（0x4A）
