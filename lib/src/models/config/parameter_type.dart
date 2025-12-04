/// 设备参数类型枚举
///
/// 所有参数类型都通过协议指令 0x04/0x05 进行查询和设置，
/// 只是应用场景不同（日常使用 vs 生产线校准）。
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5
enum ParameterType {
  // ==================== 硬件校准参数（生产线/工程师级功能）====================

  /// IDAC 参数（type=0x02）
  ///
  /// **用途**: PPG 传感器校准
  /// **场景**: 生产线测试、硬件调试
  /// **协议**: § 7.4/7.5, type=0x02
  idacConfig(0x02),

  /// LED IDAC 偏置（type=0x03）
  ///
  /// **用途**: LED 电流偏置校准
  /// **场景**: 生产线测试、PPG 信号优化
  /// **协议**: § 7.4/7.5, type=0x03
  ledIdacOffset(0x03),

  /// LED 电流（type=0x04）
  ///
  /// **用途**: LED 电流设置
  /// **场景**: 生产线测试、PPG 信号强度调整
  /// **协议**: § 7.4/7.5, type=0x04
  ledCurrent(0x04),

  /// TIA 参数（type=0x05）
  ///
  /// **用途**: 跨阻放大器参数
  /// **场景**: 生产线测试、PPG 信号放大调整
  /// **协议**: § 7.4/7.5, type=0x05
  tiaConfig(0x05),

  /// 三轴传感器参数（type=0x0A）
  ///
  /// **用途**: 加速度计校准
  /// **场景**: 生产线测试、运动数据精度调整
  /// **协议**: § 7.4/7.5, type=0x0A
  accelerometerConfig(0x0A),

  /// 算法参数（type=0x10）
  ///
  /// **用途**: 算法调试参数
  /// **场景**: 算法优化、工程师调试
  /// **协议**: § 7.4/7.5, type=0x10
  algorithmConfig(0x10),

  // ==================== 日常使用参数（用户级功能）====================

  /// 测量间隔参数（type=0x20）
  ///
  /// **用途**: 切换测量间隔模式（正常模式 vs 节能模式）
  /// **场景**: 日常使用，平衡数据密度和续航
  /// **协议**: § 7.4/7.5, type=0x20
  ///
  /// **模式对比**:
  /// - 正常模式 (0x00): 2.5min心率 + 5min血氧，续航 3-5 天
  /// - 节能模式 (0x01): 15min心率 + 30min血氧，续航 7-10 天
  measurementInterval(0x20),

  /// 用户信息参数（type=0x21）
  ///
  /// **用途**: 设置用户性别、年龄、体重、身高
  /// **场景**: 设备首次绑定、切换用户
  /// **协议**: § 7.4/7.5, type=0x21
  ///
  /// **影响**: 算法计算精度（心率、血氧、卡路里、运动强度等）
  userInfo(0x21),

  /// OSA 监测计划参数（type=0x22）
  ///
  /// **用途**: 启动/关闭睡眠呼吸暂停综合症监测
  /// **场景**: 夜间睡眠监测
  /// **协议**: § 7.4/7.5, type=0x22
  ///
  /// **状态**:
  /// - 0x00: 监测计划关闭
  /// - 0x01: OSA 监测中
  /// - 0x02: OSA 监测待关闭（睡眠保护）
  osaMonitoring(0x22),

  /// 自适应运动监测计划参数（type=0x23）
  ///
  /// **用途**: 启动/关闭自动运动识别
  /// **场景**: 日常活动自动识别（健走、跑步、骑行、球类运动等）
  /// **协议**: § 7.4/7.5, type=0x23
  ///
  /// **识别类型**:
  /// - 自动健走
  /// - 自动跑步
  /// - 自动户外骑行
  /// - 球类运动
  adaptiveSportsMonitoring(0x23);

  /// 参数类型值（协议 type 字段）
  final int value;

  const ParameterType(this.value);

  /// 从协议 type 值创建枚举
  ///
  /// 示例:
  /// ```dart
  /// final type = ParameterType.fromValue(0x20);
  /// print(type); // ParameterType.measurementInterval
  /// ```
  ///
  /// 抛出:
  /// - [ArgumentError] 如果 type 值无效
  static ParameterType fromValue(int value) {
    return values.firstWhere(
      (type) => type.value == value,
      orElse: () => throw ArgumentError(
        'Invalid parameter type value: 0x${value.toRadixString(16).toUpperCase()}. '
        'Valid types: ${values.map((t) => '0x${t.value.toRadixString(16).toUpperCase()}').join(', ')}',
      ),
    );
  }

  /// 获取参数类型的可读名称
  ///
  /// 用于日志记录和调试。
  ///
  /// 示例:
  /// ```dart
  /// final type = ParameterType.measurementInterval;
  /// print(type.getTypeName()); // "测量间隔"
  /// ```
  String getTypeName() {
    switch (this) {
      // 硬件校准参数
      case ParameterType.idacConfig:
        return 'IDAC 参数';
      case ParameterType.ledIdacOffset:
        return 'LED IDAC 偏置';
      case ParameterType.ledCurrent:
        return 'LED 电流';
      case ParameterType.tiaConfig:
        return 'TIA 参数';
      case ParameterType.accelerometerConfig:
        return '三轴传感器参数';
      case ParameterType.algorithmConfig:
        return '算法参数';

      // 日常使用参数
      case ParameterType.measurementInterval:
        return '测量间隔';
      case ParameterType.userInfo:
        return '用户信息';
      case ParameterType.osaMonitoring:
        return 'OSA 监测计划';
      case ParameterType.adaptiveSportsMonitoring:
        return '自适应运动监测计划';
    }
  }

  /// 判断是否为日常使用参数
  ///
  /// 日常使用参数可供普通用户配置，硬件参数通常只在生产线或工程师调试时使用。
  bool get isDailyUseParameter {
    return value >= 0x20;
  }

  /// 判断是否为硬件校准参数
  ///
  /// 硬件校准参数主要用于生产线测试和工程师调试，不建议普通用户修改。
  bool get isHardwareParameter {
    return value < 0x20;
  }

  @override
  String toString() => '${getTypeName()} (0x${value.toRadixString(16).toUpperCase()})';
}
