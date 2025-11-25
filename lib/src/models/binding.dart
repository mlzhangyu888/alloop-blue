import 'package:alloop_blue/src/utils/byte_utils.dart';

/// 性别枚举
///
/// 根据协议 7.3 节定义
enum Gender {
  /// 男性
  male(1),

  /// 女性
  female(2),

  /// 其他
  other(3);

  const Gender(this.value);

  final int value;

  static Gender fromValue(int value) {
    return Gender.values.firstWhere(
      (e) => e.value == value,
      orElse: () => Gender.other,
    );
  }
}

/// 设备绑定请求
///
/// 根据协议 7.3 节，设备绑定请求用于上传用户信息
///
/// Content 数据格式：
/// - [0] userId: 用户 ID (1 字节)
/// - [1] gender: 性别 (1 字节, 1=男, 2=女, 3=其他)
/// - [2] age: 年龄 (1 字节)
/// - [3-4] weight: 体重 (2 字节, 单位 0.1kg)
/// - [5] height: 身高 (1 字节, 单位 cm)
class BindingRequest {
  /// 用户 ID
  final int userId;

  /// 性别
  final Gender gender;

  /// 年龄
  final int age;

  /// 体重（kg）
  final double weight;

  /// 身高（cm）
  final int height;

  const BindingRequest({
    required this.userId,
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
  });

  /// 构建绑定请求内容
  ///
  /// 返回按协议格式构建的字节数组
  List<int> build() {
    // userId: 1字节（限制在 0-255）
    final userIdByte = userId.clamp(0, 255);

    // weight: 2字节 (weight * 10)
    final weightValue = (weight * 10).toInt().clamp(0, 65535);
    final weightBytes = ByteUtils.intToBytes(weightValue, 2);

    return [
      userIdByte, // userId (1 byte)
      gender.value, // gender (1 byte)
      age.clamp(0, 255), // age (1 byte)
      ...weightBytes, // weight (2 bytes)
      height.clamp(0, 255), // height (1 byte)
    ];
  }

  /// 验证参数是否有效
  ///
  /// 检查年龄、体重、身高是否在合理范围内
  bool validate() {
    return age > 0 &&
        age <= 150 &&
        weight > 0 &&
        weight <= 300 &&
        height > 0 &&
        height <= 250;
  }

  @override
  String toString() {
    return 'BindingRequest(userId: $userId, gender: ${gender.name}, '
        'age: $age, weight: ${weight}kg, height: ${height}cm)';
  }
}
