/// 工厂蓝牙载波测试请求实体类
///
/// 根据协议 Alloop蓝牙协议03 § 7.39（蓝牙载波测试指令 0x2A）定义
/// 用于测试设备在不同频段的蓝牙载波信号强度
class FactoryBluetoothCarrierRequest {
  /// 载波测试命令（固定为 0x00）
  static const int testCommand = 0x00;

  /// 蓝牙频段通道 (0-39)
  /// BLE 4.0 使用 2.4GHz ISM 频段的 40 个通道
  /// - 通道 0-10: 广告通道（2402-2420 MHz）
  /// - 通道 11-36: 数据通道（2422-2476 MHz）
  /// - 通道 37-39: 广告通道（2480-2483 MHz）
  final int channel;

  /// 载波测试持续时间（秒）
  final int stayTime;

  /// 构造函数
  const FactoryBluetoothCarrierRequest({
    required this.channel,
    required this.stayTime,
  }) : assert(channel >= 0 && channel <= 39, '蓝牙通道必须在 0-39 范围内'),
       assert(stayTime > 0, '测试持续时间必须大于 0 秒');

  /// 创建广告通道测试请求
  /// BLE 广告通道为 37, 38, 39（对应 2402, 2426, 2480 MHz）
  FactoryBluetoothCarrierRequest.advertisingChannel(this.channel, this.stayTime)
    : assert(
        channel == 37 || channel == 38 || channel == 39,
        '广告通道必须为 37, 38 或 39',
      );

  /// 创建数据通道测试请求
  /// BLE 数据通道为 0-36
  FactoryBluetoothCarrierRequest.dataChannel(this.channel, this.stayTime)
    : assert(channel >= 0 && channel <= 36, '数据通道必须在 0-36 范围内');

  /// 创建标准广告通道测试（37通道，10秒）
  const FactoryBluetoothCarrierRequest.standardAdChannel37()
    : channel = 37,
      stayTime = 10;

  /// 创建标准广告通道测试（38通道，10秒）
  const FactoryBluetoothCarrierRequest.standardAdChannel38()
    : channel = 38,
      stayTime = 10;

  /// 创建标准广告通道测试（39通道，10秒）
  const FactoryBluetoothCarrierRequest.standardAdChannel39()
    : channel = 39,
      stayTime = 10;

  /// 创建快速测试（任意通道，5秒）
  FactoryBluetoothCarrierRequest.quickTest(this.channel)
    : assert(channel >= 0 && channel <= 39, '蓝牙通道必须在 0-39 范围内'),
      stayTime = 5;

  /// 获取通道频率（MHz）
  double get frequencyMHz {
    // BLE 频率计算公式: 2402 + channel * 2 MHz
    // 通道 0-10: 2402-2420 MHz
    // 通道 11-36: 2422-2476 MHz
    // 通道 37-39: 2480-2483 MHz
    if (channel >= 0 && channel <= 10) {
      return 2402.0 + (channel * 2.0);
    } else if (channel >= 11 && channel <= 36) {
      return 2422.0 + ((channel - 11) * 2.0);
    } else if (channel == 37) {
      return 2402.0;
    } else if (channel == 38) {
      return 2426.0;
    } else if (channel == 39) {
      return 2480.0;
    }
    return 0.0; // 不应该到达这里
  }

  /// 获取通道类型
  String get channelType {
    if (channel == 37 || channel == 38 || channel == 39) {
      return '广告通道';
    } else {
      return '数据通道';
    }
  }

  /// 获取通道描述
  String get channelDescription {
    switch (channel) {
      case 37:
        return '广告通道 37 (2402 MHz)';
      case 38:
        return '广告通道 38 (2426 MHz)';
      case 39:
        return '广告通道 39 (2480 MHz)';
      default:
        return '$channelType $channel (${frequencyMHz.toStringAsFixed(0)} MHz)';
    }
  }

  /// 检查是否为广告通道
  bool get isAdvertisingChannel =>
      channel == 37 || channel == 38 || channel == 39;

  /// 检查是否为数据通道
  bool get isDataChannel => !isAdvertisingChannel;

  /// 获取测试持续时间描述
  String get stayTimeDescription {
    if (stayTime < 60) {
      return '$stayTime 秒';
    } else {
      final minutes = stayTime ~/ 60;
      final seconds = stayTime % 60;
      if (seconds == 0) {
        return '$minutes 分钟';
      } else {
        return '$minutes 分 $seconds 秒';
      }
    }
  }

  /// 获取测试优先级建议
  String get testingPriority {
    if (isAdvertisingChannel) {
      return '高优先级 - 广告通道影响设备发现';
    } else if (channel >= 0 && channel <= 10) {
      return '中优先级 - 低频数据通道';
    } else {
      return '低优先级 - 高频数据通道';
    }
  }

  /// 转换为字节列表
  /// 格式: [0x00, channel, stayTime]
  List<int> toBytes() {
    return [testCommand, channel, stayTime];
  }

  /// 创建全通道扫描测试
  static List<FactoryBluetoothCarrierRequest> createFullChannelScan({
    int stayTimeSeconds = 5,
  }) {
    return List.generate(
      40,
      (index) => FactoryBluetoothCarrierRequest(
        channel: index,
        stayTime: stayTimeSeconds,
      ),
    );
  }

  @override
  String toString() {
    return 'FactoryBluetoothCarrierRequest{'
        'testCommand: 0x${testCommand.toRadixString(16).padLeft(2, '0')}, '
        'channel: $channel, '
        'channelDescription: $channelDescription, '
        'frequency: ${frequencyMHz.toStringAsFixed(1)} MHz, '
        'stayTime: $stayTime seconds, '
        'stayTimeDescription: $stayTimeDescription, '
        'channelType: $channelType, '
        'priority: $testingPriority'
        '}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FactoryBluetoothCarrierRequest &&
        other.channel == channel &&
        other.stayTime == stayTime;
  }

  @override
  int get hashCode => channel.hashCode ^ stayTime.hashCode;
}
