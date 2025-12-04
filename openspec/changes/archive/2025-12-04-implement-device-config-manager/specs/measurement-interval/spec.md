# Spec: Measurement Interval Configuration

## Capability ID
`measurement-interval`

## Overview
提供测量间隔参数的查询和设置能力，允许用户在正常模式和节能模式之间切换，以平衡数据密度和设备续航。

**协议支持**:
- 查询: 0x04 (type=0x20) → 0x84
- 设置: 0x05 (type=0x20) → 0x85

**模式对比**:
- 正常模式 (0x00): 2.5min心率 + 5min血氧，续航 3-5 天
- 节能模式 (0x01): 15min心率 + 30min血氧，续航 7-10 天

## ADDED Requirements

### Requirement: 查询当前测量间隔

The system SHALL provide the ability to query the 查询当前测量间隔.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能查询设备当前的测量间隔模式，以了解续航时间和数据密度。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.getMeasurementInterval(deviceId)` 查询
- 发送 0x04 指令，type=0x20
- 解析 0x84 响应，提取 interval 字段（1 字节）
- 返回 `MeasurementInterval` 枚举（normal 或 eco）
- 错误响应抛出 `AlloopProtocolException`

#### Scenario: 查询正常模式
- **GIVEN** 设备已连接并授权
- **AND** 设备当前处于正常模式
- **WHEN** 调用 `getMeasurementInterval(deviceId)`
- **THEN** 返回 `MeasurementInterval.normal`

#### Scenario: 查询节能模式
- **GIVEN** 设备已连接并授权
- **AND** 设备当前处于节能模式
- **WHEN** 调用 `getMeasurementInterval(deviceId)`
- **THEN** 返回 `MeasurementInterval.eco`

#### Scenario: 设备未连接
- **GIVEN** 设备未连接
- **WHEN** 调用 `getMeasurementInterval(deviceId)`
- **THEN** 抛出 `BleConnectionException`

---

### Requirement: 设置测量间隔

The system SHALL provide the ability to 设置测量间隔.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能切换测量间隔模式，在数据密度和续航时间之间做出权衡。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setMeasurementInterval(deviceId, interval)` 设置
- 发送 0x05 指令，type=0x20，interval=0x00/0x01
- 解析 0x85 响应，验证 status=0x00
- status 非 0x00 时抛出 `AlloopProtocolException`

#### Scenario: 切换到节能模式
- **GIVEN** 设备已连接并授权
- **AND** 设备当前处于正常模式
- **WHEN** 调用 `setMeasurementInterval(deviceId, MeasurementInterval.eco)`
- **THEN** 设备成功切换到节能模式
- **AND** 响应 status=0x00

#### Scenario: 切换到正常模式
- **GIVEN** 设备已连接并授权
- **AND** 设备当前处于节能模式
- **WHEN** 调用 `setMeasurementInterval(deviceId, MeasurementInterval.normal)`
- **THEN** 设备成功切换到正常模式
- **AND** 响应 status=0x00

#### Scenario: 设置失败
- **GIVEN** 设备已连接但状态异常
- **WHEN** 调用 `setMeasurementInterval(deviceId, interval)`
- **AND** 设备响应 status≠0x00
- **THEN** 抛出 `AlloopProtocolException`
- **AND** 异常消息包含 status 码

---

### Requirement: MeasurementInterval 枚举

The system SHALL provide a type-safe enumeration for measurementinterval 枚举.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望使用类型安全的枚举而非魔法数字，避免错误。

**Acceptance Criteria**:
- 提供 `MeasurementInterval` 枚举类
- 包含两个值：`normal(0x00)`, `eco(0x01)`
- 提供 `fromValue(int)` 工厂方法
- 无效值抛出 `ArgumentError`
- 提供 `toString()` 返回可读名称

#### Scenario: 从有效值创建
- **WHEN** 调用 `MeasurementInterval.fromValue(0x00)`
- **THEN** 返回 `MeasurementInterval.normal`
- **WHEN** 调用 `MeasurementInterval.fromValue(0x01)`
- **THEN** 返回 `MeasurementInterval.eco`

#### Scenario: 从无效值创建
- **WHEN** 调用 `MeasurementInterval.fromValue(0xFF)`
- **THEN** 抛出 `ArgumentError`
- **AND** 错误消息包含 "Invalid measurement interval value"

---

### Requirement: 多设备支持

The system SHALL support 多设备支持.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时管理多个设备的测量间隔，各设备配置互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 独立查询和设置
- 不同设备的配置互不影响
- 设备断开后不影响其他设备

#### Scenario: 多设备独立配置
- **GIVEN** 设备 A 和设备 B 都已连接
- **WHEN** 设置设备 A 为 eco 模式
- **AND** 设置设备 B 为 normal 模式
- **THEN** 查询设备 A 返回 eco
- **AND** 查询设备 B 返回 normal

---

### Requirement: AlloopDevice 快捷方法

The AlloopDevice SHALL provide convenient shortcut methods for alloopdevice 快捷方法.

**Priority**: P1 (Should Have)

**User Story**: 作为开发者，我希望能通过设备实例直接调用，无需传递 deviceId。

**Acceptance Criteria**:
- `AlloopDevice` 提供 `getMeasurementInterval()` 方法
- `AlloopDevice` 提供 `setMeasurementInterval(interval)` 方法
- 内部自动使用 `device.id`

#### Scenario: 设备实例方法
- **GIVEN** 设备实例 `device`
- **WHEN** 调用 `device.getMeasurementInterval()`
- **THEN** 返回当前测量间隔
- **WHEN** 调用 `device.setMeasurementInterval(MeasurementInterval.eco)`
- **THEN** 设备切换到节能模式

---

## API Design

### Public API

```dart
class DeviceConfigManager extends BaseBusinessManager {
  /// 查询测量间隔
  ///
  /// 返回当前设备的测量间隔模式。
  ///
  /// **协议**: 0x04 (type=0x20) → 0x84
  ///
  /// 示例:
  /// ```dart
  /// final interval = await device.deviceConfigManager.getMeasurementInterval(deviceId);
  /// if (interval == MeasurementInterval.eco) {
  ///   print('当前处于节能模式，续航约 7-10 天');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误
  Future<MeasurementInterval> getMeasurementInterval(String deviceId);

  /// 设置测量间隔
  ///
  /// 切换测量间隔模式，在数据密度和续航时间之间做出权衡。
  ///
  /// **协议**: 0x05 (type=0x20) → 0x85
  ///
  /// **模式对比**:
  /// - 正常模式: 2.5min心率 + 5min血氧，续航 3-5 天
  /// - 节能模式: 15min心率 + 30min血氧，续航 7-10 天
  ///
  /// 示例:
  /// ```dart
  /// // 切换到节能模式以延长续航
  /// await device.deviceConfigManager.setMeasurementInterval(
  ///   deviceId,
  ///   MeasurementInterval.eco,
  /// );
  /// print('已切换到节能模式，续航约 7-10 天');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败
  Future<void> setMeasurementInterval(
    String deviceId,
    MeasurementInterval interval,
  );
}

class AlloopDevice {
  /// 查询测量间隔（快捷方法）
  Future<MeasurementInterval> getMeasurementInterval() async {
    return deviceConfigManager.getMeasurementInterval(id);
  }

  /// 设置测量间隔（快捷方法）
  Future<void> setMeasurementInterval(MeasurementInterval interval) async {
    return deviceConfigManager.setMeasurementInterval(id, interval);
  }
}
```

### Data Model

```dart
/// 测量间隔枚举
enum MeasurementInterval {
  /// 正常模式: 2.5min心率 + 5min血氧，续航 3-5 天
  normal(0x00),

  /// 节能模式: 15min心率 + 30min血氧，续航 7-10 天
  eco(0x01);

  final int value;
  const MeasurementInterval(this.value);

  static MeasurementInterval fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Invalid measurement interval value: 0x${value.toRadixString(16)}',
      ),
    );
  }

  @override
  String toString() => name;
}
```

---

## Protocol Details

### 查询测量间隔 (0x04 → 0x84)

**请求帧**:
```
┌────┬──────┬─────┐
│ ID │ Type │ BCC │
├────┼──────┼─────┤
│0x04│ 0x20 │ ... │
└────┴──────┴─────┘
```

**响应帧**:
```
┌────┬──────┬──────────┬─────┐
│ ID │ Type │ Interval │ BCC │
├────┼──────┼──────────┼─────┤
│0x84│ 0x20 │   1 byte │ ... │
└────┴──────┴──────────┴─────┘

Interval:
  0x00 - 正常模式
  0x01 - 节能模式
```

### 设置测量间隔 (0x05 → 0x85)

**请求帧**:
```
┌────┬──────┬──────────┬─────┐
│ ID │ Type │ Interval │ BCC │
├────┼──────┼──────────┼─────┤
│0x05│ 0x20 │   1 byte │ ... │
└────┴──────┴──────────┴─────┘

Interval:
  0x00 - 正常模式
  0x01 - 节能模式
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x85│ 0x20 │ 1 byte │ ... │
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
1. **字节序**: 所有数据使用大端字节序
2. **BCC 校验**: 必须对 Type + Content 进行异或校验
3. **响应验证**: 使用 BaseBusinessManager.sendCommand() 自动验证响应类型
4. **错误处理**: status≠0x00 时抛出 AlloopProtocolException

### 测试覆盖
- 单元测试: MeasurementInterval.fromValue() 边界情况
- Mock 测试: 查询和设置的成功/失败场景
- 集成测试: 实际设备的模式切换和验证

---

## Dependencies

- BaseBusinessManager (继承)
- AlloopProtocolHandler (协议编解码)
- AlloopCommand (指令常量)
- ByteUtils (字节处理，如需要)

---

## Related Capabilities

- `device-status` - 状态同步（0x10）包含 measureInterval 字段
- `user-info` - 用户信息配置
- `osa-monitoring` - OSA 监测计划
