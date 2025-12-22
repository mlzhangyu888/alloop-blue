import '../core/queue/command_priority.dart';

/// 优先级队列配置
///
/// 控制命令优先级队列的行为和特性
class PriorityQueueConfig {
  /// 是否启用中断机制
  ///
  /// 当 true 时，critical 优先级的命令可以中断当前执行的 low/background 优先级命令
  final bool enableInterrupt;

  /// 最大中断等待时间
  ///
  /// 等待当前可中断命令完成的最大时间，超过则强制中断
  final Duration maxInterruptDelay;

  /// 各优先级的默认超时时间
  final Map<CommandPriority, Duration> priorityTimeouts;

  /// 是否记录优先级队列统计信息
  final bool enableStatistics;

  /// 队列大小限制（防止内存溢出）
  final int maxQueueSize;

  /// 同一优先级内命令的执行策略
  final SamePriorityExecutionStrategy samePriorityStrategy;

  const PriorityQueueConfig({
    this.enableInterrupt = true,
    this.maxInterruptDelay = const Duration(milliseconds: 500),
    this.priorityTimeouts = const {
      CommandPriority.critical: Duration(seconds: 5),
      CommandPriority.high: Duration(seconds: 10),
      CommandPriority.normal: Duration(seconds: 5),
      CommandPriority.low: Duration(seconds: 3),
      CommandPriority.background: Duration(seconds: 1),
    },
    this.enableStatistics = true,
    this.maxQueueSize = 1000,
    this.samePriorityStrategy = SamePriorityExecutionStrategy.fifo,
  });

  /// 创建默认配置（推荐配置）
  ///
  /// 提供最佳的响应性能和智能中断机制
  const PriorityQueueConfig.defaultConfig()
    : enableInterrupt = true,
      maxInterruptDelay = const Duration(milliseconds: 500),
      priorityTimeouts = const {
        CommandPriority.critical: Duration(seconds: 5),
        CommandPriority.high: Duration(seconds: 10),
        CommandPriority.normal: Duration(seconds: 5),
        CommandPriority.low: Duration(seconds: 3),
        CommandPriority.background: Duration(seconds: 1),
      },
      enableStatistics = true,
      maxQueueSize = 1000,
      samePriorityStrategy = SamePriorityExecutionStrategy.fifo;

  /// 创建最小化配置（禁用统计）
  const PriorityQueueConfig.minimal()
    : enableInterrupt = false,
      maxInterruptDelay = Duration.zero,
      priorityTimeouts = const {
        CommandPriority.critical: Duration(seconds: 5),
        CommandPriority.high: Duration(seconds: 10),
        CommandPriority.normal: Duration(seconds: 5),
        CommandPriority.low: Duration(seconds: 3),
        CommandPriority.background: Duration(seconds: 1),
      },
      enableStatistics = false,
      maxQueueSize = 500,
      samePriorityStrategy = SamePriorityExecutionStrategy.fifo;

  /// 获取指定优先级的超时时间
  Duration getTimeout(CommandPriority priority) {
    return priorityTimeouts[priority] ?? const Duration(seconds: 5);
  }

  /// 检查队列是否已满
  bool isQueueFull(int currentSize) {
    return currentSize >= maxQueueSize;
  }

  @override
  String toString() {
    return 'PriorityQueueConfig('
        'enableInterrupt: $enableInterrupt, '
        'maxInterruptDelay: $maxInterruptDelay, '
        'enableStatistics: $enableStatistics, '
        'maxQueueSize: $maxQueueSize, '
        'samePriorityStrategy: $samePriorityStrategy'
        ')';
  }
}

/// 同一优先级内命令的执行策略
enum SamePriorityExecutionStrategy {
  /// 先进先出（默认策略）
  fifo,

  /// 后进先出（适用于最新的命令更重要）
  lifo,

  /// 优先执行相同类型的命令（避免命令冲突）
  groupByType,

  /// 轮询执行（避免饥饿问题）
  roundRobin,
}
