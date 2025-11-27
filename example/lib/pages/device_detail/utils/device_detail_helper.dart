import 'package:alloop_blue/alloop_blue.dart';

/// 设备详情页辅助工具类
///
/// 提供数据格式化、状态文本转换等通用方法
class DeviceDetailHelper {
  DeviceDetailHelper._(); // 私有构造函数，防止实例化

  /// 获取设备状态文本
  static String getDeviceStateText(DeviceState state) {
    switch (state) {
      case DeviceState.bind:
        return '待绑定';
      case DeviceState.idle:
        return '空闲';
      case DeviceState.wearing:
        return '佩戴中';
      case DeviceState.measuring:
        return '测量中';
      case DeviceState.inbox:
        return '在充电仓';
      case DeviceState.factory_:
        return '工厂模式';
      case DeviceState.sports:
        return '运动模式';
      case DeviceState.sleep:
        return '睡眠状态';
    }
  }

  /// 格式化更新时间
  ///
  /// 根据时间差返回友好的时间描述：
  /// - 小于 1 分钟：N秒前
  /// - 小于 1 小时：N分钟前
  /// - 小于 24 小时：N小时前
  /// - 超过 24 小时：显示具体时间 HH:MM
  static String formatUpdateTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}秒前';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}小时前';
    } else {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  /// 格式化温度值
  ///
  /// 将温度值格式化为字符串，保留一位小数
  /// 如果温度为 null，返回 "未测量"
  static String formatTemperature(double? temperature) {
    if (temperature == null) {
      return '未测量';
    }
    return '${temperature.toStringAsFixed(1)} °C';
  }

  /// 格式化布尔值为中文
  static String formatBoolean(
    bool value, {
    String trueText = '是',
    String falseText = '否',
  }) {
    return value ? trueText : falseText;
  }

  /// 格式化历史数据标志
  static String formatHistoryDataFlag(bool hasData) {
    return hasData ? '有待同步数据' : '无';
  }
}
