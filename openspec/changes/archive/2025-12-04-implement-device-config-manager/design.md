# Design: DeviceConfigManager

## Architecture Overview

### 层次结构

```
AlloopDevice (API层)
    ↓
DeviceConfigManager (业务层)
    ↓ (继承)
BaseBusinessManager (基础层)
    ↓ (使用)
AlloopProtocolHandler (协议层)
    ↓ (使用)
BleCommandQueue (队列层)
    ↓ (使用)
FlutterBluePlusAdapter (适配器层)
```

### 职责划分

| 模块 | 职责 | 输入 | 输出 |
|------|------|------|------|
| **DeviceConfigManager** | 参数查询和设置 | deviceId, 参数类型/值 | 参数数据/设置结果 |
| **BaseBusinessManager** | 统一命令发送、日志 | 命令类型、内容 | RawResponse |
| **AlloopProtocolHandler** | 协议编解码 | Type, Content | BLE 字节流 |
| **数据模型** | 类型安全、数据转换 | 字节数组 | Dart 对象 |

## Data Models

### 1. MeasurementInterval（测量间隔枚举）

**文件**: `lib/src/models/config/measurement_interval.dart`

```dart
/// 测量间隔模式
enum MeasurementInterval {
  /// 正常模式：2.5min心率 + 5min血氧
  /// 续航约 3-5 天
  normal(0x00),

  /// 节能模式：15min心率 + 30min血氧
  /// 续航约 7-10 天
  eco(0x01);

  final int value;
  const MeasurementInterval(this.value);

  /// 从协议值解析
  static MeasurementInterval fromValue(int value) {
    return MeasurementInterval.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw AlloopProtocolException(
        'Invalid MeasurementInterval value: 0x${value.toRadixString(16)}',
      ),
    );
  }
}
```

**设计要点**:
- 使用增强枚举（Dart 2.17+）关联协议值
- 提供 `fromValue()` 工厂方法解析协议数据
- 抛出明确异常处理非法值

---

### 2. Gender（性别枚举）

**文件**: `lib/src/models/config/gender.dart`

```dart
/// 用户性别
enum Gender {
  /// 男性（固件默认）
  male(0x01),

  /// 女性
  female(0x02),

  /// 其他（固件会默认为男性）
  other(0x03);

  final int value;
  const Gender(this.value);

  static Gender fromValue(int value) {
    return Gender.values.firstWhere(
      (e) => e.value == value,
      orElse: () => Gender.male, // 默认男性
    );
  }
}
```

**设计要点**:
- `other` 枚举值存在，但固件会默认为 `male`
- `fromValue()` 非法值默认为 `male`（容错）

---

### 3. UserInfo（用户信息数据模型）

**文件**: `lib/src/models/config/user_info.dart`

```dart
/// 用户信息
class UserInfo {
  /// 性别
  final Gender gender;

  /// 年龄（岁）
  final int age;

  /// 体重（kg）
  final double weight;

  /// 身高（cm）
  final int height;

  const UserInfo({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  });

  /// 从协议数据解析（0x84, type=0x21）
  ///
  /// 数据格式：
  /// [0x84, 0x21, Gender, Age, Weight_H, Weight_L, Height]
  factory UserInfo.fromBytes(List<int> content) {
    if (content.length < 7) {
      throw AlloopProtocolException('UserInfo data too short: ${content.length}');
    }

    return UserInfo(
      gender: Gender.fromValue(content[2]),
      age: content[3],
      weight: ByteUtils.bytesToUint16(content, 4) / 10.0, // kg*10 → kg
      height: content[6],
    );
  }
}
```

**设计要点**:
- 使用 `double` 存储体重（精度 0.1kg）
- `fromBytes()` 自动处理字节序和精度转换
- 边界检查防止数组越界

---

### 4. UserInfoRequest（用户信息设置请求）

**文件**: `lib/src/models/config/user_info.dart`

```dart
/// 用户信息设置请求
class UserInfoRequest {
  final Gender gender;
  final int age;
  final double weight; // kg
  final int height;    // cm

  const UserInfoRequest({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  });

  /// 转换为协议字节（0x05, type=0x21）
  ///
  /// 格式：[0x05, 0x21, Gender, Age, Weight_H, Weight_L, Height]
  List<int> toBytes() {
    final weightValue = (weight * 10).round(); // kg → kg*10
    return [
      0x21, // type
      gender.value,
      age,
      (weightValue >> 8) & 0xFF, // 大端高位
      weightValue & 0xFF,         // 大端低位
      height,
    ];
  }
}
```

**设计要点**:
- 接受用户友好的 `double` 体重值
- `toBytes()` 自动转换为协议格式（kg*10, 大端）
- 不做参数验证，由调用方负责

---

### 5. OsaStatus（OSA 监测状态枚举）

**文件**: `lib/src/models/config/osa_status.dart`

```dart
/// OSA 监测计划状态
enum OsaStatus {
  /// 关闭状态
  closed(0x00),

  /// 监测中
  monitoring(0x01),

  /// 待关闭状态（睡眠中收到关闭指令，等待退出睡眠后正式关闭）
  pendingClose(0x02);

  final int value;
  const OsaStatus(this.value);

  static OsaStatus fromValue(int value) {
    return OsaStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => OsaStatus.closed, // 默认关闭
    );
  }
}
```

**设计要点**:
- `pendingClose` 状态体现睡眠保护机制
- `fromValue()` 非法值默认为 `closed`（安全）

---

### 6. ParameterType（参数类型枚举）

**文件**: `lib/src/models/config/parameter_type.dart`

```dart
/// 参数类型
enum ParameterType {
  /// 预留
  reserved(0x01),

  /// IDAC 参数（生产线校准）
  idac(0x02),

  /// LED IDAC 偏置（生产线校准）
  ledIdacBias(0x03),

  /// LED 电流（生产线校准）
  ledCurrent(0x04),

  /// TIA 参数（生产线校准）
  tia(0x05),

  /// 三轴传感器参数（生产线校准）
  accelerometer(0x0A),

  /// 算法参数（算法调试）
  algorithm(0x10),

  /// 测量间隔参数（日常使用）
  measurementInterval(0x20),

  /// 用户信息参数（日常使用）
  userInfo(0x21),

  /// OSA 监测计划参数（日常使用）
  osaMonitoring(0x22),

  /// 自适应运动监测计划参数（日常使用）
  sportsMonitoring(0x23);

  final int value;
  const ParameterType(this.value);

  /// 是否为日常使用参数
  bool get isUserParameter {
    return value >= 0x20 && value <= 0x23;
  }

  /// 是否为硬件校准参数
  bool get isHardwareParameter {
    return (value >= 0x02 && value <= 0x05) || value == 0x0A || value == 0x10;
  }
}
```

**设计要点**:
- 包含所有参数类型（日常 + 硬件）
- 提供分类辅助方法（`isUserParameter`, `isHardwareParameter`）
- 预留未来扩展

---

## API Design

### DeviceConfigManager API

```dart
class DeviceConfigManager extends BaseBusinessManager {
  DeviceConfigManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'DeviceConfigManager');

  // ==================== 测量间隔参数 ====================

  /// 查询当前测量间隔模式
  ///
  /// 返回：
  /// - [MeasurementInterval.normal]: 2.5min心率 + 5min血氧
  /// - [MeasurementInterval.eco]: 15min心率 + 30min血氧
  ///
  /// 抛出：
  /// - [BleConnectionException]: 设备未连接
  /// - [AlloopProtocolException]: 协议解析错误
  Future<MeasurementInterval> getMeasurementInterval(String deviceId);

  /// 设置测量间隔模式
  ///
  /// [interval]: 测量间隔模式
  ///
  /// 示例：
  /// ```dart
  /// // 切换到节能模式
  /// await deviceConfigManager.setMeasurementInterval(
  ///   deviceId,
  ///   MeasurementInterval.eco,
  /// );
  /// ```
  Future<void> setMeasurementInterval(
    String deviceId,
    MeasurementInterval interval,
  );

  // ==================== 用户信息参数 ====================

  /// 查询用户信息
  ///
  /// 返回：[UserInfo] 包含性别、年龄、体重、身高
  Future<UserInfo> getUserInfo(String deviceId);

  /// 设置用户信息
  ///
  /// [request]: 用户信息设置请求
  ///
  /// 示例：
  /// ```dart
  /// await deviceConfigManager.setUserInfo(
  ///   deviceId,
  ///   request: UserInfoRequest(
  ///     gender: Gender.male,
  ///     age: 30,
  ///     weight: 70.5, // kg
  ///     height: 175,  // cm
  ///   ),
  /// );
  /// ```
  Future<void> setUserInfo(
    String deviceId, {
    required UserInfoRequest request,
  });

  // ==================== OSA 监测计划 ====================

  /// 查询 OSA 监测状态
  ///
  /// 返回：
  /// - [OsaStatus.closed]: 关闭
  /// - [OsaStatus.monitoring]: 监测中
  /// - [OsaStatus.pendingClose]: 待关闭（睡眠中）
  Future<OsaStatus> getOsaMonitoringStatus(String deviceId);

  /// 设置 OSA 监测计划
  ///
  /// [enable]: true=启动监测, false=关闭监测
  /// [forceClose]: 是否立即强制关闭（不等待睡眠结束，默认 false）
  ///
  /// 注意：
  /// - 正常关闭（forceClose=false）：如果处于睡眠中，进入待关闭状态
  /// - 立即关闭（forceClose=true）：强制关闭，可能影响数据完整性
  ///
  /// 示例：
  /// ```dart
  /// // 启动 OSA 监测
  /// await deviceConfigManager.setOsaMonitoring(deviceId, enable: true);
  ///
  /// // 正常关闭（推荐）
  /// await deviceConfigManager.setOsaMonitoring(deviceId, enable: false);
  ///
  /// // 立即强制关闭（谨慎使用）
  /// await deviceConfigManager.setOsaMonitoring(
  ///   deviceId,
  ///   enable: false,
  ///   forceClose: true,
  /// );
  /// ```
  Future<void> setOsaMonitoring(
    String deviceId, {
    required bool enable,
    bool forceClose = false,
  });

  // ==================== 自适应运动监测 ====================

  /// 查询自适应运动监测状态
  ///
  /// 返回：true=已启用, false=已关闭
  Future<bool> getSportsMonitoringStatus(String deviceId);

  /// 设置自适应运动监测
  ///
  /// [enable]: true=启用自动运动识别, false=关闭
  ///
  /// 示例：
  /// ```dart
  /// // 启用自适应运动监测
  /// await deviceConfigManager.setSportsMonitoring(deviceId, enable: true);
  /// ```
  Future<void> setSportsMonitoring(
    String deviceId, {
    required bool enable,
  });

  // ==================== 通用参数接口（预留扩展） ====================

  /// 通用参数查询接口（预留，用于未来扩展硬件参数）
  ///
  /// [type]: 参数类型
  ///
  /// 注意：阶段1仅支持日常使用参数（0x20-0x23）
  Future<RawResponse> getParameter(
    String deviceId,
    ParameterType type,
  );

  /// 通用参数设置接口（预留，用于未来扩展硬件参数）
  ///
  /// [type]: 参数类型
  /// [content]: 参数内容
  ///
  /// 注意：阶段1仅支持日常使用参数（0x20-0x23）
  Future<void> setParameter(
    String deviceId,
    ParameterType type,
    List<int> content,
  );
}
```

---

## Protocol Details

### 参数请求协议（0x04）

**请求帧格式**:
```
[0x04, type, BCC]
```

**响应帧格式**:
```
[0x84, type, ...Data, BCC]
```

**type 值对应**:
- `0x20` → 测量间隔参数
- `0x21` → 用户信息参数
- `0x22` → OSA 监测计划参数
- `0x23` → 自适应运动监测计划参数

---

### 参数设置协议（0x05）

**请求帧格式**:
```
[0x05, type, ...Data, BCC]
```

**响应帧格式**:
```
[0x85, type, Status, BCC]
```

**Status 码**:
- `0x00` → 设置成功
- 其他 → 设置失败

---

## Implementation Sequence

### 阶段1: 基础模型和测量间隔（2-3天）
1. 创建 `MeasurementInterval` 枚举
2. 创建 `ParameterType` 枚举
3. 实现 `getMeasurementInterval()` 和 `setMeasurementInterval()`
4. 单元测试

### 阶段2: 用户信息参数（2-3天）
1. 创建 `Gender` 枚举
2. 创建 `UserInfo` 和 `UserInfoRequest` 数据模型
3. 实现 `getUserInfo()` 和 `setUserInfo()`
4. 单元测试（特别是字节序和精度转换）

### 阶段3: 监测计划参数（2-3天）
1. 创建 `OsaStatus` 枚举
2. 实现 `getOsaMonitoringStatus()` 和 `setOsaMonitoring()`
3. 实现 `getSportsMonitoringStatus()` 和 `setSportsMonitoring()`
4. 单元测试（特别是 OSA 睡眠保护逻辑）

### 阶段4: 集成和文档（1-2天）
1. 在 `AlloopDevice` 中暴露 API
2. 更新 README 使用示例
3. 集成测试
4. 代码审查

---

## Testing Strategy

### 单元测试覆盖
- ✅ 数据模型解析（`fromBytes()`）
- ✅ 数据模型编码（`toBytes()`）
- ✅ 枚举值转换（`fromValue()`）
- ✅ 边界情况（非法值、数组越界）
- ✅ 字节序转换（大端）
- ✅ 精度转换（体重 kg*10）

### 集成测试覆盖
- ✅ 参数查询流程（0x04 → 0x84）
- ✅ 参数设置流程（0x05 → 0x85）
- ✅ 错误处理（超时、断开、协议错误）

---

## Error Handling

### 异常类型
- **BleConnectionException**: 设备未连接
- **AlloopProtocolException**: 协议解析错误（非法值、数组越界）
- **BleCommandError**: 命令执行错误（超时、设置失败）

### 错误处理示例
```dart
try {
  final interval = await deviceConfigManager.getMeasurementInterval(deviceId);
} on BleConnectionException {
  // 设备未连接，提示用户先连接
} on AlloopProtocolException catch (e) {
  // 协议错误，记录日志
  log('Protocol error: ${e.message}');
} on BleCommandError catch (e) {
  // 命令执行错误
  if (e.isTimeout) {
    // 超时，提示用户重试
  }
}
```

---

## Performance Considerations

### 查询频率
- **测量间隔**: 低频查询（初始化时、用户手动触发）
- **用户信息**: 低频查询（初始化时、切换用户）
- **监测计划**: 中频查询（用户查看监测状态）

### 缓存策略
- ❌ 阶段1不实现缓存
- 原因：参数变更频率低，实时查询更可靠
- 未来扩展：可在 `DeviceConfigManager` 中添加可选缓存

---

## Security Considerations

### 硬件参数保护
- 硬件参数（IDAC、LED 电流等）仅供工程师使用
- SDK 阶段1暂不实现，避免误操作损坏设备
- 未来实现时需要：
  - 工厂模式检查
  - API 文档明确警告
  - 可能需要权限控制

---

## Future Extensions

### 可选功能（阶段2+）
1. **参数变更通知流**
   ```dart
   Stream<ParameterChange> parameterChangedStream;
   ```

2. **参数缓存**
   ```dart
   Future<UserInfo> getUserInfo(String deviceId, {bool cache = false});
   ```

3. **硬件参数支持**
   ```dart
   Future<void> setIdacParameter(String deviceId, IdacConfig config);
   ```

4. **批量参数设置**
   ```dart
   Future<void> setParameters(String deviceId, Map<ParameterType, dynamic> params);
   ```
