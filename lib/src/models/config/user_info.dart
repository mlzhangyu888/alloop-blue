import '../../utils/byte_utils.dart';
import '../session/binding.dart'; // Gender enum

/// 用户信息数据模型
///
/// 存储设备中保存的用户个人信息，影响算法计算精度。
///
/// **协议支持**: Alloop 协议01 § 7.4, type=0x21
///
/// **影响**:
/// - 心率算法精度
/// - 血氧算法精度
/// - 卡路里计算
/// - 运动强度评估
///
/// 示例:
/// ```dart
/// // 从协议数据解析（0x84 响应）
/// final userInfo = UserInfo.fromBytes(responseContent);
/// print('性别: ${userInfo.gender}');
/// print('年龄: ${userInfo.age}');
/// print('体重: ${userInfo.weight} kg');
/// print('身高: ${userInfo.height} cm');
/// ```
class UserInfo {
  /// 用户性别
  ///
  /// **注意**: 如果性别为"其他"，固件会默认为"男性"
  final Gender gender;

  /// 年龄（岁）
  ///
  /// **范围**: 0-150
  final int age;

  /// 体重（千克）
  ///
  /// **范围**: 2.0-200.0 kg
  /// **精度**: 0.1 kg（协议内部存储为 kg*10）
  final double weight;

  /// 身高（厘米）
  ///
  /// **范围**: 100-250 cm
  final int height;

  const UserInfo({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  });

  /// 从协议数据解析用户信息
  ///
  /// **协议格式** (0x84 响应，type=0x21):
  /// ```
  /// ┌────────┬─────┬─────────┬────────┐
  /// │ Gender │ Age │ Weight  │ Height │
  /// │ 1 byte │1 b  │ 2 bytes │ 1 byte │
  /// └────────┴─────┴─────────┴────────┘
  /// ```
  ///
  /// **字段说明**:
  /// - Gender: 性别值（0x01=男，0x02=女，0x03=其他）
  /// - Age: 年龄（0-150）
  /// - Weight: 体重（大端 2 字节，单位 kg*10）
  /// - Height: 身高（单位 cm）
  ///
  /// 示例:
  /// ```dart
  /// // 解析响应: [0x01, 30, 0x02, 0xBC, 175]
  /// // → 男性，30岁，70.0kg，175cm
  /// final userInfo = UserInfo.fromBytes(responseBytes);
  /// ```
  ///
  /// 抛出:
  /// - [ArgumentError] 如果数据长度不足或字段值无效
  factory UserInfo.fromBytes(List<int> bytes) {
    if (bytes.length < 5) {
      throw ArgumentError(
        'Invalid user info data length: ${bytes.length}, expected at least 5 bytes',
      );
    }

    // 解析字段
    final gender = Gender.fromValue(bytes[0]);
    final age = bytes[1];
    final weightRaw = ByteUtils.toInt16(bytes, index: 2, unsigned: true); // 大端
    final height = bytes[4];

    // 边界检查
    if (age < 0 || age > 150) {
      throw ArgumentError('Invalid age: $age (must be 0-150)');
    }
    if (height < 100 || height > 250) {
      throw ArgumentError('Invalid height: $height (must be 100-250 cm)');
    }
    if (weightRaw < 200 || weightRaw > 2000) {
      // 20.0kg ~ 200.0kg (kg*10)
      throw ArgumentError(
        'Invalid weight raw value: $weightRaw (must be 200-2000, i.e., 20.0-200.0 kg)',
      );
    }

    // 转换体重（kg*10 → kg）
    final weight = weightRaw / 10.0;

    return UserInfo(
      gender: gender,
      age: age,
      weight: weight,
      height: height,
    );
  }

  @override
  String toString() {
    return 'UserInfo(gender=$gender, age=$age, weight=${weight}kg, height=${height}cm)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserInfo &&
        other.gender == gender &&
        other.age == age &&
        (other.weight - weight).abs() < 0.01 && // 浮点数比较
        other.height == height;
  }

  @override
  int get hashCode {
    return Object.hash(gender, age, weight, height);
  }
}

/// 用户信息设置请求模型
///
/// 用于设置设备中的用户个人信息。
///
/// **协议支持**: Alloop 协议01 § 7.5, type=0x21
///
/// **参数范围**:
/// - 年龄: 1-150 岁
/// - 体重: 20.0-200.0 kg
/// - 身高: 100-250 cm
///
/// **注意事项**:
/// - 构造函数会自动验证参数范围，无效值会抛出 [ArgumentError]
/// - 如果性别为"其他"，固件会默认为"男性"
/// - 体重精度为 0.1 kg，会自动四舍五入
///
/// 示例:
/// ```dart
/// // 创建用户信息请求
/// final request = UserInfoRequest(
///   gender: Gender.male,
///   age: 30,
///   weight: 70.5,  // 支持小数
///   height: 175,
/// );
///
/// // 设置用户信息
/// await device.setUserInfo(request: request);
/// ```
class UserInfoRequest {
  /// 用户性别
  final Gender gender;

  /// 年龄（岁）
  ///
  /// **范围**: 1-150
  final int age;

  /// 体重（千克）
  ///
  /// **范围**: 20.0-200.0 kg
  /// **精度**: 0.1 kg（协议内部存储为 kg*10）
  final double weight;

  /// 身高（厘米）
  ///
  /// **范围**: 100-250 cm
  final int height;

  /// 创建用户信息请求
  ///
  /// 构造函数会自动验证参数范围：
  /// - 年龄: 1-150 岁
  /// - 体重: 20.0-200.0 kg
  /// - 身高: 100-250 cm
  ///
  /// 抛出:
  /// - [ArgumentError] 如果任何参数超出有效范围
  const UserInfoRequest({
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  })  : assert(age >= 1 && age <= 150, 'Age must be between 1 and 150'),
        assert(weight >= 20.0 && weight <= 200.0,
            'Weight must be between 20.0 and 200.0 kg'),
        assert(height >= 100 && height <= 250,
            'Height must be between 100 and 250 cm');

  /// 转换为协议数据
  ///
  /// **协议格式** (0x05 指令，type=0x21):
  /// ```
  /// ┌────────┬─────┬─────────┬────────┐
  /// │ Gender │ Age │ Weight  │ Height │
  /// │ 1 byte │1 b  │ 2 bytes │ 1 byte │
  /// └────────┴─────┴─────────┴────────┘
  /// ```
  ///
  /// **字段说明**:
  /// - Gender: 性别值（0x01=男，0x02=女，0x03=其他）
  /// - Age: 年龄（1-150）
  /// - Weight: 体重（大端 2 字节，单位 kg*10）
  /// - Height: 身高（单位 cm）
  ///
  /// 示例:
  /// ```dart
  /// final request = UserInfoRequest(
  ///   gender: Gender.male,
  ///   age: 30,
  ///   weight: 70.5,
  ///   height: 175,
  /// );
  /// final bytes = request.toBytes();
  /// // 输出: [0x01, 30, 0x02, 0xBC, 175]
  /// // 0x02BC = 700 (十进制) = 70.0kg
  /// ```
  List<int> toBytes() {
    // 转换体重（kg → kg*10）
    final weightRaw = (weight * 10).round();

    return [
      gender.value,
      age,
      ...ByteUtils.intToBytes(weightRaw, 2, isBigEndian: true), // 大端 2 字节
      height,
    ];
  }

  @override
  String toString() {
    return 'UserInfoRequest(gender=$gender, age=$age, weight=${weight}kg, height=${height}cm)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserInfoRequest &&
        other.gender == gender &&
        other.age == age &&
        (other.weight - weight).abs() < 0.01 && // 浮点数比较
        other.height == height;
  }

  @override
  int get hashCode {
    return Object.hash(gender, age, weight, height);
  }
}
