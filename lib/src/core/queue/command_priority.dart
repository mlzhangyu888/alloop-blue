/// 命令优先级枚举
///
/// 定义 BLE 命令的执行优先级，支持高优先级命令插队执行
enum CommandPriority {
  /// 紧急命令 - 可中断其他命令，立即执行
  ///
  /// 适用场景：停止测量、系统控制、用户主动操作
  critical,

  /// 高优先级 - 在当前命令完成后立即执行
  ///
  /// 适用场景：设备授权、状态查询、测量启动
  high,

  /// 普通优先级 - 默认级别，按队列顺序执行
  ///
  /// 适用场景：参数设置、工作模式、配置操作
  normal,

  /// 低优先级 - 空闲时执行，可被中断
  ///
  /// 适用场景：数据确认、批量操作、设备主动上报的确认
  low,

  /// 后台任务 - 系统空闲时执行，最低优先级
  ///
  /// 适用场景：统计上报、日志记录、非关键任务
  background,
}

/// 命令优先级扩展方法
extension CommandPriorityExtension on CommandPriority {
  /// 获取优先级数值（用于比较）
  ///
  /// 数值越小优先级越高
  int get value {
    switch (this) {
      case CommandPriority.critical:
        return 1;
      case CommandPriority.high:
        return 2;
      case CommandPriority.normal:
        return 3;
      case CommandPriority.low:
        return 4;
      case CommandPriority.background:
        return 5;
    }
  }

  /// 获取优先级名称
  String get name {
    switch (this) {
      case CommandPriority.critical:
        return 'CRITICAL';
      case CommandPriority.high:
        return 'HIGH';
      case CommandPriority.normal:
        return 'NORMAL';
      case CommandPriority.low:
        return 'LOW';
      case CommandPriority.background:
        return 'BACKGROUND';
    }
  }

  /// 判断是否为关键优先级（可以中断其他命令）
  bool get isCritical => this == CommandPriority.critical;

  /// 判断是否为高优先级以上
  bool get isHighOrAbove => value <= CommandPriority.high.value;

  /// 判断是否为低优先级以下（可被中断）
  bool get isLowOrBelow => value >= CommandPriority.low.value;

  /// 判断是否为可中断优先级
  bool get isInterruptible => isLowOrBelow;
}
