# Spec: User Info Configuration

## Capability ID
`user-info`

## Overview
提供用户信息参数的查询和设置能力，包括性别、年龄、体重、身高。用户信息直接影响算法计算精度（心率、血氧、卡路里、运动强度等）。

**协议支持**:
- 查询: 0x04 (type=0x21) → 0x84
- 设置: 0x05 (type=0x21) → 0x85

**重要约束**:
- "其他"性别默认为"男性"（固件限制）
- 体重使用大端 2 字节，单位 kg*10（如 70.5kg → 705）
- 身高单位 cm

## ADDED Requirements

### Requirement: 查询用户信息

The system SHALL provide the ability to query the 查询用户信息.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能查询设备中存储的用户信息，以验证配置是否正确。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.getUserInfo(deviceId)` 查询
- 发送 0x04 指令，type=0x21
- 解析 0x84 响应，提取 gender(1字节)、age(1字节)、weight(2字节)、height(1字节)
- 返回 `UserInfo` 对象
- 体重自动转换为 double（705 → 70.5kg）
- 错误响应抛出 `AlloopProtocolException`

#### Scenario: 查询完整用户信息
- **GIVEN** 设备已连接并授权
- **AND** 设备已配置用户信息（男性，30岁，70.5kg，175cm）
- **WHEN** 调用 `getUserInfo(deviceId)`
- **THEN** 返回 `UserInfo` 对象
- **AND** gender = Gender.male
- **AND** age = 30
- **AND** weight = 70.5
- **AND** height = 175

#### Scenario: 查询"其他"性别
- **GIVEN** 设备已配置用户信息（性别=其他）
- **WHEN** 调用 `getUserInfo(deviceId)`
- **THEN** 返回 gender = Gender.other
- **NOTE**: 固件实际会按男性处理算法

#### Scenario: 设备未连接
- **GIVEN** 设备未连接
- **WHEN** 调用 `getUserInfo(deviceId)`
- **THEN** 抛出 `BleConnectionException`

---

### Requirement: 设置用户信息

The system SHALL provide the ability to 设置用户信息.

**Priority**: P0 (Must Have)

**User Story**: 作为用户，我希望能设置个人信息，以提高算法计算精度（心率、血氧、卡路里等）。

**Acceptance Criteria**:
- 可通过 `device.deviceConfigManager.setUserInfo(deviceId, request)` 设置
- 发送 0x05 指令，type=0x21，包含 gender、age、weight(kg*10)、height
- 体重自动转换为大端 2 字节（70.5kg → 0x02C1）
- 解析 0x85 响应，验证 status=0x00
- status 非 0x00 时抛出 `AlloopProtocolException`

#### Scenario: 设置完整用户信息
- **GIVEN** 设备已连接并授权
- **WHEN** 调用 `setUserInfo(deviceId, UserInfoRequest(...))`
- **AND** gender=Gender.male, age=30, weight=70.5, height=175
- **THEN** 设备成功存储用户信息
- **AND** 响应 status=0x00
- **AND** 后续算法使用新配置计算

#### Scenario: 设置"其他"性别
- **GIVEN** 设备已连接并授权
- **WHEN** 调用 `setUserInfo(deviceId, UserInfoRequest(gender: Gender.other, ...))`
- **THEN** 设备存储性别为"其他"
- **BUT** 固件实际会按男性处理算法

#### Scenario: 设置体重精度
- **GIVEN** 设备已连接并授权
- **WHEN** 调用 `setUserInfo(deviceId, UserInfoRequest(weight: 62.5, ...))`
- **THEN** 体重转换为 625（0x0271）
- **AND** 设备成功存储（固件精确到整数 kg）

#### Scenario: 设置失败
- **GIVEN** 设备已连接但状态异常
- **WHEN** 调用 `setUserInfo(deviceId, request)`
- **AND** 设备响应 status≠0x00
- **THEN** 抛出 `AlloopProtocolException`
- **AND** 异常消息包含 status 码

---

### Requirement: Gender 枚举

The system SHALL provide a type-safe enumeration for gender 枚举.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望使用类型安全的性别枚举而非魔法数字。

**Acceptance Criteria**:
- 提供 `Gender` 枚举类
- 包含三个值：`male(0x01)`, `female(0x02)`, `other(0x03)`
- 提供 `fromValue(int)` 工厂方法
- 无效值抛出 `ArgumentError`
- 提供 `toString()` 返回可读名称

#### Scenario: 从有效值创建
- **WHEN** 调用 `Gender.fromValue(0x01)`
- **THEN** 返回 `Gender.male`
- **WHEN** 调用 `Gender.fromValue(0x02)`
- **THEN** 返回 `Gender.female`
- **WHEN** 调用 `Gender.fromValue(0x03)`
- **THEN** 返回 `Gender.other`

#### Scenario: 从无效值创建
- **WHEN** 调用 `Gender.fromValue(0xFF)`
- **THEN** 抛出 `ArgumentError`
- **AND** 错误消息包含 "Invalid gender value"

---

### Requirement: UserInfo 数据模型

The system SHALL provide a data model for userinfo 数据模型.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望使用类型安全的用户信息模型，避免手动解析协议。

**Acceptance Criteria**:
- 提供 `UserInfo` 不可变数据类
- 包含字段：gender(Gender)、age(int)、weight(double)、height(int)
- 提供 `fromBytes()` 工厂方法，自动转换体重（kg*10）
- 提供边界检查（年龄 0-150，体重 20.0-200.0，身高 100-250）
- 无效数据抛出 `ArgumentError`

#### Scenario: 从协议数据解析
- **GIVEN** 协议数据 [0x01, 30, 0x02, 0xC1, 175]
- **WHEN** 调用 `UserInfo.fromBytes(bytes)`
- **THEN** 返回 UserInfo(gender=Gender.male, age=30, weight=70.5, height=175)

#### Scenario: 边界检查
- **GIVEN** 协议数据包含无效年龄 200
- **WHEN** 调用 `UserInfo.fromBytes(bytes)`
- **THEN** 抛出 `ArgumentError`
- **AND** 错误消息包含 "Invalid age"

---

### Requirement: UserInfoRequest 请求模型

The system SHALL provide a data model for userinforequest 请求模型.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望使用类型安全的请求模型构建用户信息。

**Acceptance Criteria**:
- 提供 `UserInfoRequest` 不可变数据类
- 包含字段：gender(Gender)、age(int)、weight(double)、height(int)
- 提供 `toBytes()` 方法，自动转换体重为大端 2 字节
- 提供边界检查（年龄 1-150，体重 20.0-200.0，身高 100-250）
- 无效数据抛出 `ArgumentError`

#### Scenario: 转换为协议数据
- **GIVEN** UserInfoRequest(gender=Gender.male, age=30, weight=70.5, height=175)
- **WHEN** 调用 `request.toBytes()`
- **THEN** 返回 [0x01, 30, 0x02, 0xC1, 175]
- **AND** 体重正确转换为大端格式（705 → 0x02C1）

#### Scenario: 边界检查
- **GIVEN** UserInfoRequest(weight=250.0, ...)
- **WHEN** 创建实例
- **THEN** 抛出 `ArgumentError`
- **AND** 错误消息包含 "Weight must be between 20.0 and 200.0 kg"

---

### Requirement: 多设备支持

The system SHALL support 多设备支持.

**Priority**: P0 (Must Have)

**User Story**: 作为开发者，我希望能同时管理多个设备的用户信息，各设备配置互不干扰。

**Acceptance Criteria**:
- 每个 deviceId 独立查询和设置
- 不同设备的配置互不影响
- 设备断开后不影响其他设备

#### Scenario: 多设备独立配置
- **GIVEN** 设备 A 和设备 B 都已连接
- **WHEN** 设置设备 A 用户为 30 岁男性
- **AND** 设置设备 B 用户为 25 岁女性
- **THEN** 查询设备 A 返回 30 岁男性
- **AND** 查询设备 B 返回 25 岁女性

---

### Requirement: AlloopDevice 快捷方法

The AlloopDevice SHALL provide convenient shortcut methods for alloopdevice 快捷方法.

**Priority**: P1 (Should Have)

**User Story**: 作为开发者，我希望能通过设备实例直接调用，无需传递 deviceId。

**Acceptance Criteria**:
- `AlloopDevice` 提供 `getUserInfo()` 方法
- `AlloopDevice` 提供 `setUserInfo(request)` 方法
- 内部自动使用 `device.id`

#### Scenario: 设备实例方法
- **GIVEN** 设备实例 `device`
- **WHEN** 调用 `device.getUserInfo()`
- **THEN** 返回用户信息
- **WHEN** 调用 `device.setUserInfo(request)`
- **THEN** 设备更新用户信息

---

## API Design

### Public API

```dart
class DeviceConfigManager extends BaseBusinessManager {
  /// 查询用户信息
  ///
  /// 返回设备中存储的用户信息，包括性别、年龄、体重、身高。
  ///
  /// **协议**: 0x04 (type=0x21) → 0x84
  ///
  /// 示例:
  /// ```dart
  /// final userInfo = await device.deviceConfigManager.getUserInfo(deviceId);
  /// print('年龄: ${userInfo.age}, 体重: ${userInfo.weight}kg');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误
  Future<UserInfo> getUserInfo(String deviceId);

  /// 设置用户信息
  ///
  /// 设置用户的性别、年龄、体重、身高。用户信息直接影响算法计算精度
  /// （心率、血氧、卡路里、运动强度等）。
  ///
  /// **协议**: 0x05 (type=0x21) → 0x85
  ///
  /// **重要提示**:
  /// - "其他"性别会被固件默认按"男性"处理算法
  /// - 体重支持一位小数（如 70.5kg），但固件精确到整数
  ///
  /// 示例:
  /// ```dart
  /// final request = UserInfoRequest(
  ///   gender: Gender.male,
  ///   age: 30,
  ///   weight: 70.5,  // 自动转换为 705
  ///   height: 175,
  /// );
  /// await device.deviceConfigManager.setUserInfo(deviceId, request);
  /// print('用户信息已更新');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败
  /// - [ArgumentError] 参数超出范围
  Future<void> setUserInfo(String deviceId, UserInfoRequest request);
}

class AlloopDevice {
  /// 查询用户信息（快捷方法）
  Future<UserInfo> getUserInfo() async {
    return deviceConfigManager.getUserInfo(id);
  }

  /// 设置用户信息（快捷方法）
  Future<void> setUserInfo(UserInfoRequest request) async {
    return deviceConfigManager.setUserInfo(id, request);
  }
}
```

### Data Models

```dart
/// 性别枚举
enum Gender {
  male(0x01),    // 男性
  female(0x02),  // 女性
  other(0x03);   // 其他（固件默认按男性处理）

  final int value;
  const Gender(this.value);

  static Gender fromValue(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Invalid gender value: 0x${value.toRadixString(16)}'),
    );
  }
}

/// 用户信息（查询响应）
class UserInfo {
  final Gender gender;
  final int age;        // 年龄
  final double weight;  // 体重 (kg)
  final int height;     // 身高 (cm)

  const UserInfo({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  });

  factory UserInfo.fromBytes(List<int> bytes) {
    if (bytes.length < 5) {
      throw ArgumentError('Invalid user info data length: ${bytes.length}');
    }

    final gender = Gender.fromValue(bytes[0]);
    final age = bytes[1];
    final weightRaw = ByteUtils.bytesToInt16(bytes, 2); // 大端
    final height = bytes[4];

    // 边界检查
    if (age < 0 || age > 150) {
      throw ArgumentError('Invalid age: $age');
    }
    if (height < 100 || height > 250) {
      throw ArgumentError('Invalid height: $height');
    }

    final weight = weightRaw / 10.0; // kg*10 → kg
    if (weight < 20.0 || weight > 200.0) {
      throw ArgumentError('Invalid weight: $weight');
    }

    return UserInfo(
      gender: gender,
      age: age,
      weight: weight,
      height: height,
    );
  }
}

/// 用户信息设置请求
class UserInfoRequest {
  final Gender gender;
  final int age;        // 年龄: 1-150
  final double weight;  // 体重: 20.0-200.0 kg
  final int height;     // 身高: 100-250 cm

  const UserInfoRequest({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  }) {
    if (age < 1 || age > 150) {
      throw ArgumentError('Age must be between 1 and 150');
    }
    if (weight < 20.0 || weight > 200.0) {
      throw ArgumentError('Weight must be between 20.0 and 200.0 kg');
    }
    if (height < 100 || height > 250) {
      throw ArgumentError('Height must be between 100 and 250 cm');
    }
  }

  List<int> toBytes() {
    final weightRaw = (weight * 10).round(); // kg → kg*10
    return [
      gender.value,
      age,
      ...ByteUtils.int16ToBytes(weightRaw), // 大端 2 字节
      height,
    ];
  }
}
```

---

## Protocol Details

### 查询用户信息 (0x04 → 0x84)

**请求帧**:
```
┌────┬──────┬─────┐
│ ID │ Type │ BCC │
├────┼──────┼─────┤
│0x04│ 0x21 │ ... │
└────┴──────┴─────┘
```

**响应帧**:
```
┌────┬──────┬────────┬─────┬────────────┬────────┬─────┐
│ ID │ Type │ Gender │ Age │   Weight   │ Height │ BCC │
├────┼──────┼────────┼─────┼────────────┼────────┼─────┤
│0x84│ 0x21 │ 1 byte │1 byte│  2 bytes  │ 1 byte │ ... │
└────┴──────┴────────┴─────┴────────────┴────────┴─────┘

Gender:
  0x01 - 男性
  0x02 - 女性
  0x03 - 其他（固件按男性处理）

Weight: 大端 2 字节，单位 kg*10
  例如: 70.5kg → 705 → 0x02C1
```

### 设置用户信息 (0x05 → 0x85)

**请求帧**:
```
┌────┬──────┬────────┬─────┬────────────┬────────┬─────┐
│ ID │ Type │ Gender │ Age │   Weight   │ Height │ BCC │
├────┼──────┼────────┼─────┼────────────┼────────┼─────┤
│0x05│ 0x21 │ 1 byte │1 byte│  2 bytes  │ 1 byte │ ... │
└────┴──────┴────────┴─────┴────────────┴────────┴─────┘

Gender:
  0x01 - 男性
  0x02 - 女性
  0x03 - 其他

Weight: 大端 2 字节，单位 kg*10
Age: 1 byte
Height: 1 byte，单位 cm
```

**响应帧**:
```
┌────┬──────┬────────┬─────┐
│ ID │ Type │ Status │ BCC │
├────┼──────┼────────┼─────┤
│0x85│ 0x21 │ 1 byte │ ... │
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
1. **体重转换**: weight (kg) × 10 → int16（大端），如 70.5kg → 705 → [0x02, 0xC1]
2. **字节序**: 体重使用大端字节序（高位在前）
3. **"其他"性别**: 固件会默认按"男性"处理算法，但仍存储为"其他"
4. **边界检查**: 构造函数和 fromBytes 都需要验证范围
5. **响应验证**: 使用 BaseBusinessManager.sendCommand() 自动验证

### 测试覆盖
- 单元测试:
  - Gender.fromValue() 边界情况
  - UserInfo.fromBytes() 正常/异常数据
  - UserInfoRequest 边界检查和 toBytes() 转换
  - 体重精度转换（70.5 → 705 → 70.5）
- Mock 测试: 查询和设置的成功/失败场景
- 集成测试: 实际设备的用户信息读写

---

## Dependencies

- BaseBusinessManager (继承)
- AlloopProtocolHandler (协议编解码)
- AlloopCommand (指令常量)
- ByteUtils (字节处理，int16 大端转换)

---

## Related Capabilities

- `device-status` - 授权响应（0x81）包含 gender、age、weight、height 字段
- `binding` - 绑定指令（0x03）也包含用户信息设置
- `measurement-interval` - 测量间隔配置
