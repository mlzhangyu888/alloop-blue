// 测量相关数据模型
// 包含测量控制所需的所有枚举和模型类：
// - [SportType] - 运动模式类型枚举
// - [ActivityType] - 活动类型枚举（用于工厂模式心率验证）
// - [MeasurementResponse] - 测量响应数据模型

// ==================== 运动模式类型枚举 ====================

/// 运动模式类型
///
/// 用于启动运动模式测量时指定运动类型（协议 § 7.6 Cmd=0x03）
enum SportType {
  /// 户外跑步 (0x01)
  outdoorRunning(0x01),

  /// 户外步行 (0x02)
  outdoorWalking(0x02),

  /// 室内跑步 (0x03)
  indoorRunning(0x03),

  /// 户外骑行 (0x04)
  outdoorCycling(0x04),

  /// 室内动感单车 (0x05)
  indoorCycling(0x05);

  /// 协议值
  final int value;

  const SportType(this.value);

  /// 从协议值创建枚举
  static SportType? fromValue(int value) {
    switch (value) {
      case 0x01:
        return SportType.outdoorRunning;
      case 0x02:
        return SportType.outdoorWalking;
      case 0x03:
        return SportType.indoorRunning;
      case 0x04:
        return SportType.outdoorCycling;
      case 0x05:
        return SportType.indoorCycling;
      default:
        return null;
    }
  }

  /// 获取运动类型名称
  String get displayName {
    switch (this) {
      case SportType.outdoorRunning:
        return '户外跑步';
      case SportType.outdoorWalking:
        return '户外步行';
      case SportType.indoorRunning:
        return '室内跑步';
      case SportType.outdoorCycling:
        return '户外骑行';
      case SportType.indoorCycling:
        return '室内动感单车';
    }
  }
}

// ==================== 活动类型枚举 ====================

/// 活动类型（用于心率算法验证测量）
///
/// 用于工厂模式下心率算法验证测量时指定活动类型（协议 § 7.6 Cmd=0x12）
enum ActivityType {
  /// 正常睡眠 (0x00)
  normalSleep(0x00),

  /// 户外跑步 (0x01)
  outdoorRunning(0x01),

  /// 户外步行 (0x02)
  outdoorWalking(0x02),

  /// 室内跑步 (0x03)
  indoorRunning(0x03),

  /// 户外骑行 (0x04)
  outdoorCycling(0x04);

  /// 协议值
  final int value;

  const ActivityType(this.value);

  /// 从协议值创建枚举
  static ActivityType? fromValue(int value) {
    switch (value) {
      case 0x00:
        return ActivityType.normalSleep;
      case 0x01:
        return ActivityType.outdoorRunning;
      case 0x02:
        return ActivityType.outdoorWalking;
      case 0x03:
        return ActivityType.indoorRunning;
      case 0x04:
        return ActivityType.outdoorCycling;
      default:
        return null;
    }
  }

  /// 获取活动类型名称
  String get displayName {
    switch (this) {
      case ActivityType.normalSleep:
        return '正常睡眠';
      case ActivityType.outdoorRunning:
        return '户外跑步';
      case ActivityType.outdoorWalking:
        return '户外步行';
      case ActivityType.indoorRunning:
        return '室内跑步';
      case ActivityType.outdoorCycling:
        return '户外骑行';
    }
  }
}

// ==================== 测量响应数据模型 ====================

/// 测量响应数据
///
/// 根据协议 § 7.6（启动测量请求应答 0x86）定义
///
/// Content 数据格式（1 字节）：
/// - [0] Status: 响应状态
///   - 0x00: 正常返回
///   - 0xFC: 运动模式启动失败，已经处于运动模式中
///   - 0xFD: 运动模式启动失败，历史数据未上传完成
///   - 0xFE: 指环在仓
///   - 其他: 无效
class MeasurementResponse {
  /// 响应状态码
  final int status;

  /// 是否成功
  final bool isSuccess;

  /// 错误消息（如果失败）
  final String? errorMessage;

  /// 原始响应数据
  final List<int> rawData;

  const MeasurementResponse({
    required this.status,
    required this.isSuccess,
    this.errorMessage,
    required this.rawData,
  });

  /// 从字节数组解析测量响应
  ///
  /// [bytes] Content 部分的字节数组（不包含 Type）
  factory MeasurementResponse.fromBytes(List<int> bytes) {
    // 最小长度检查（至少需要 1 字节）
    if (bytes.isEmpty) {
      throw ArgumentError('Invalid measurement response data: empty');
    }

    // [0] Status
    final status = bytes[0];
    final isSuccess = status == 0x00;

    // 根据状态码生成错误消息
    String? errorMessage;
    switch (status) {
      case 0x00:
        // 正常返回，无错误
        break;
      case 0xFC:
        errorMessage = '运动模式启动失败，已经处于运动模式中';
        break;
      case 0xFD:
        errorMessage = '运动模式启动失败，历史数据未上传完成';
        break;
      case 0xFE:
        errorMessage = '指环在仓';
        break;
      default:
        errorMessage = '未知错误 (Status: 0x${status.toRadixString(16)})';
    }

    return MeasurementResponse(
      status: status,
      isSuccess: isSuccess,
      errorMessage: errorMessage,
      rawData: List.from(bytes),
    );
  }

  @override
  String toString() {
    if (isSuccess) {
      return 'MeasurementResponse(success)';
    }
    return 'MeasurementResponse(failed: $errorMessage, status: 0x${status.toRadixString(16)})';
  }
}
