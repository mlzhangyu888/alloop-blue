/// 充放电测试命令枚举
enum FactoryChargeCmd {
  /// 强制结束充电 (0x00) - 注意：设备必须处于充电状态下才能生效
  forceStopCharging(0x00, '强制结束充电', false, false, true),

  /// 强制启动充电 (0x01) - 注意：设备必须处于非充电状态下才能生效
  forceStartCharging(0x01, '强制启动充电', false, false, true),

  /// 充电至指定电压值 (0x02)
  chargeToVoltage(0x02, '充电至指定电压', true, true, false),

  /// 放电至指定电压值 (0x03)
  dischargeToVoltage(0x03, '放电至指定电压', true, false, false),

  /// 结束充放电 (0x04)
  endChargeDischarge(0x04, '结束充放电', false, false, false);

  const FactoryChargeCmd(
    this.cmd,
    this.description,
    this.requiresTargetVoltage,
    this.isChargingOperation,
    this.isForceOperation,
  );

  final int cmd;
  final String description;
  final bool requiresTargetVoltage;
  final bool isChargingOperation;
  final bool isForceOperation;
}

/// 工厂充放电测试请求实体类
///
/// 根据协议 Alloop蓝牙协议03 § 7.40（充放电测试指令 0x2B）定义
class FactoryChargeRequest {
  /// 充放电命令类型
  final FactoryChargeCmd cmd;

  /// 目标电压值（mV），仅当 cmd 为 chargeToVoltage 或 dischargeToVoltage 时有效
  final int? targetVoltageMv;

  /// 构造函数（私有，仅供内部使用）
  const FactoryChargeRequest._({required this.cmd, this.targetVoltageMv});

  /// 创建强制结束充电请求
  const FactoryChargeRequest.forceStopCharging()
    : this._(cmd: FactoryChargeCmd.forceStopCharging, targetVoltageMv: null);

  /// 创建强制启动充电请求
  const FactoryChargeRequest.forceStartCharging()
    : this._(cmd: FactoryChargeCmd.forceStartCharging, targetVoltageMv: null);

  /// 创建充电至指定电压请求
  factory FactoryChargeRequest.chargeToVoltage(int targetVoltageMv) {
    // 运行时验证
    if (targetVoltageMv < 2000 || targetVoltageMv > 4200) {
      throw ArgumentError(
        'targetVoltageMv 必须在 2000-4200mV 范围内（实际值: $targetVoltageMv）',
      );
    }
    return FactoryChargeRequest._(
      cmd: FactoryChargeCmd.chargeToVoltage,
      targetVoltageMv: targetVoltageMv,
    );
  }

  /// 创建放电至指定电压请求
  factory FactoryChargeRequest.dischargeToVoltage(int targetVoltageMv) {
    // 运行时验证
    if (targetVoltageMv < 2000 || targetVoltageMv > 4200) {
      throw ArgumentError(
        'targetVoltageMv 必须在 2000-4200mV 范围内（实际值: $targetVoltageMv）',
      );
    }
    return FactoryChargeRequest._(
      cmd: FactoryChargeCmd.dischargeToVoltage,
      targetVoltageMv: targetVoltageMv,
    );
  }

  /// 创建结束充放电请求
  const FactoryChargeRequest.endChargeDischarge()
    : this._(cmd: FactoryChargeCmd.endChargeDischarge, targetVoltageMv: null);

  /// 检查是否需要目标电压
  bool get requiresTargetVoltage => cmd.requiresTargetVoltage;

  /// 检查 targetVoltageMv 字段是否有效
  bool get isTargetVoltageValid =>
      cmd.requiresTargetVoltage && targetVoltageMv != null;

  /// 检查是否为充电操作
  bool get isChargingOperation => cmd.isChargingOperation;

  /// 检查是否为放电操作
  bool get isDischargingOperation => cmd == FactoryChargeCmd.dischargeToVoltage;

  /// 检查是否为强制操作（需注意设备状态）
  bool get isForceOperation => cmd.isForceOperation;

  /// 获取命令名称
  String get commandName => cmd.description;

  /// 获取目标电压的字符串表示（V）
  String get targetVoltageString {
    if (!isTargetVoltageValid || targetVoltageMv == null) return 'N/A';
    return '${(targetVoltageMv! / 1000).toStringAsFixed(2)} V';
  }

  /// 获取操作类型描述
  String get operationTypeDescription {
    if (isChargingOperation) return '充电操作';
    if (isDischargingOperation) return '放电操作';
    if (isForceOperation) return '强制控制';
    return '控制操作';
  }

  /// 获取操作注意事项
  String get operationNote {
    switch (cmd) {
      case FactoryChargeCmd.forceStopCharging:
        return '注意：设备必须处于充电状态下才能生效';
      case FactoryChargeCmd.forceStartCharging:
        return '注意：设备必须处于非充电状态下才能生效';
      case FactoryChargeCmd.chargeToVoltage:
      case FactoryChargeCmd.dischargeToVoltage:
        return '注意：会持续充放电直到达到目标电压';
      case FactoryChargeCmd.endChargeDischarge:
        return '正常结束充放电控制';
    }
  }

  /// 获取命令的字节值
  int get cmdValue => cmd.cmd;

  /// 转换为字节列表
  List<int> toBytes() {
    final bytes = <int>[cmdValue];

    // 当 cmd 为 chargeToVoltage 或 dischargeToVoltage 时，添加 2 字节的目标电压（大端序）
    if (isTargetVoltageValid && targetVoltageMv != null) {
      final voltage = targetVoltageMv!;
      bytes.add((voltage >> 8) & 0xFF); // 高字节
      bytes.add(voltage & 0xFF); // 低字节
    }

    return bytes;
  }

  @override
  String toString() {
    return 'FactoryChargeRequest{'
        'cmd: ${cmd.name} (0x${cmdValue.toRadixString(16).padLeft(2, '0')}), '
        'commandDescription: $commandName, '
        'targetVoltageMv: ${targetVoltageMv != null ? '$targetVoltageMv ($targetVoltageString)' : 'null'}, '
        'operationType: $operationTypeDescription, '
        'note: "$operationNote"'
        '}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FactoryChargeRequest &&
        other.cmd == cmd &&
        other.targetVoltageMv == targetVoltageMv;
  }

  @override
  int get hashCode => cmd.hashCode ^ targetVoltageMv.hashCode;
}
