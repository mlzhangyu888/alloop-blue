import 'package:alloop_blue/alloop_blue.dart';

/// 电量测试命令枚举
enum FactoryBatteryTestCmd {
  /// 获取当前电量信息 (0x00)
  getInfo(0x00, '获取当前电量信息', false),

  /// 启动ADC电压校准 (0x01) - ⚠️ 危险操作，可能损坏设备
  adcCalibration(0x01, '启动ADC电压校准', true),

  /// 设置充电电流 (0x02) - ⚠️ 危险操作，可能损坏设备
  setChargingCurrent(0x02, '设置充电电流', true);

  const FactoryBatteryTestCmd(this.cmd, this.description, this.isDangerous);

  final int cmd;
  final String description;
  final bool isDangerous;
}

/// 充电电流挡位枚举
enum FactoryChargingCurrentLevel {
  /// 挡位-4: 14mA (0x01)
  levelMinus4(0x01, '挡位-4', 14.0),

  /// 挡位-3: 16mA (0x02)
  levelMinus3(0x02, '挡位-3', 16.0),

  /// 挡位-2: 18mA (0x03)
  levelMinus2(0x03, '挡位-2', 18.0),

  /// 挡位-1: 20mA (0x04)
  levelMinus1(0x04, '挡位-1', 20.0),

  /// 挡位0: 22mA (0x05) - 默认挡位
  level0(0x05, '挡位0', 22.0),

  /// 挡位1: 24mA (0x06)
  level1(0x06, '挡位1', 24.0),

  /// 挡位2: 26mA (0x07)
  level2(0x07, '挡位2', 26.0),

  /// 挡位3: 28mA (0x08)
  level3(0x08, '挡位3', 28.0),

  /// 挡位4: 30mA (0x09)
  level4(0x09, '挡位4', 30.0);

  const FactoryChargingCurrentLevel(
    this.level,
    this.description,
    this.currentMa,
  );

  final int level;
  final String description;
  final double currentMa;
}

/// 工厂电量测试请求实体类
///
/// 根据协议 Alloop蓝牙协议03 § 7.35（电量测试指令 0x26）定义
class FactoryBatteryRequest {
  /// 测试命令类型
  final FactoryBatteryTestCmd testCommand;

  /// 充电电流挡位，仅当 testCommand 为 setChargingCurrent 时有效
  final FactoryChargingCurrentLevel? ccLevel;

  /// 构造函数（私有，仅供内部使用）
  const FactoryBatteryRequest._({required this.testCommand, this.ccLevel});

  /// 创建获取电量信息请求（安全操作）
  const FactoryBatteryRequest.getInfo()
    : this._(testCommand: FactoryBatteryTestCmd.getInfo, ccLevel: null);

  /// 创建ADC校准请求（⚠️ 危险操作）
  const FactoryBatteryRequest.adcCalibration()
    : this._(testCommand: FactoryBatteryTestCmd.adcCalibration, ccLevel: null);

  /// 创建设置充电电流请求（⚠️ 危险操作）
  factory FactoryBatteryRequest.setChargingCurrent(
    FactoryChargingCurrentLevel ccLevel,
  ) {
    // 运行时验证
    // ccLevel 是非空枚举类型，无需验证
    return FactoryBatteryRequest._(
      testCommand: FactoryBatteryTestCmd.setChargingCurrent,
      ccLevel: ccLevel,
    );
  }

  /// 检查是否为危险操作
  bool get isDangerous => testCommand.isDangerous;

  /// 检查 ccLevel 字段是否有效
  bool get isCcLevelValid =>
      testCommand == FactoryBatteryTestCmd.setChargingCurrent &&
      ccLevel != null;

  /// 获取测试命令的字节值
  int get cmd => testCommand.cmd;

  /// 获取测试命令名称
  String get testCommandName => testCommand.description;

  /// 获取充电电流值（mA）
  double? getChargingCurrentInMa() {
    if (!isCcLevelValid || ccLevel == null) return null;
    return ccLevel!.currentMa;
  }

  /// 获取挡位描述
  String get ccLevelDescription {
    if (!isCcLevelValid || ccLevel == null) return '无效';
    final level = ccLevel!;
    return '${level.description}: ${level.currentMa}mA${level == FactoryChargingCurrentLevel.level0 ? ' (默认)' : ''}';
  }

  /// 转换为字节列表
  List<int> toBytes() {
    final bytes = <int>[cmd];

    // 当 testCommand 为 setChargingCurrent 时，添加 ccLevel 字段
    if (isCcLevelValid && ccLevel != null) {
      bytes.add(ccLevel!.level);
    }

    return bytes;
  }

  @override
  String toString() {
    return 'FactoryBatteryRequest{'
        'testCommand: ${testCommand.name} (0x${cmd.toRadixString(16).padLeft(2, '0')}), '
        'commandDescription: $testCommandName, '
        'ccLevel: ${ccLevel != null ? '${ccLevel!.name} (0x${ccLevel!.level.toRadixString(16).padLeft(2, '0')} - $ccLevelDescription)' : 'null'}, '
        'isDangerous: $isDangerous'
        '}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FactoryBatteryRequest &&
        other.testCommand == testCommand &&
        other.ccLevel == ccLevel;
  }

  @override
  int get hashCode => testCommand.hashCode ^ ccLevel.hashCode;
}

/// 电量测试响应数据
///
/// 根据协议 Alloop蓝牙协议03 § 7.35（电量测试应答 0xA6）定义
///
/// Response 数据格式（6 字节）：
/// - [0] Status: 响应状态码（0x00 表示成功）
/// - [1-2] AD Data: ADC 检测值（Big-Endian）
/// - [3-4] Voltage: 电池电压（Big-Endian，单位 mV）
/// - [5] Battery Level: 电量等级（0-100%）
class BatteryTestResponse {
  // ==================== 基础信息 ====================

  /// 响应状态码
  ///
  /// - 0x00: 正常返回（测试成功）
  /// - 其他: 测试失败或错误
  final int status;

  /// ADC 检测值
  ///
  /// 原始 ADC 采样数据（2 字节，Big-Endian）
  final int adData;

  /// 电池电压
  ///
  /// 单位：毫伏（mV）
  /// 范围：通常 3000-4200 mV（锂电池）
  final int voltage;

  /// 电量等级
  ///
  /// 范围：0-100%
  final int batteryLevel;

  /// 原始响应字节（用于调试）
  final List<int> rawData;

  // ==================== 构造函数 ====================

  const BatteryTestResponse({
    required this.status,
    required this.adData,
    required this.voltage,
    required this.batteryLevel,
    required this.rawData,
  });

  // ==================== 工厂方法 ====================

  /// 从协议字节解析
  ///
  /// [bytes]: 响应数据字节（最少 6 字节）
  ///
  /// 抛出 [AlloopProtocolException] 如果数据不足
  factory BatteryTestResponse.fromBytes(List<int> bytes) {
    // 验证数据长度
    if (bytes.length < 6) {
      throw AlloopProtocolException(
        'Battery test response too short: ${bytes.length} bytes (expected 6)',
      );
    }

    // 解析字段（Big-Endian）
    return BatteryTestResponse(
      status: bytes[0],
      adData: ByteUtils.getUint16(bytes, 1, isBigEndian: true),
      voltage: ByteUtils.getUint16(bytes, 3, isBigEndian: true),
      batteryLevel: bytes[5],
      rawData: List<int>.from(bytes),
    );
  }

  // ==================== Getters ====================

  /// 测试是否成功
  ///
  /// 返回 true 当 status == 0x00
  bool get isSuccess => status == 0x00;

  /// 获取电压（伏特，保留 2 位小数）
  ///
  /// 示例：4000 mV → 4.00 V
  double get voltageInVolts => voltage / 1000.0;

  // ==================== 重写方法 ====================

  @override
  String toString() {
    return 'BatteryTestResponse('
        'status=0x${status.toRadixString(16).padLeft(2, '0')}, '
        'isSuccess=$isSuccess, '
        'adData=$adData, '
        'voltage=${voltage}mV (${voltageInVolts.toStringAsFixed(2)}V), '
        'batteryLevel=$batteryLevel%'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is BatteryTestResponse &&
        other.status == status &&
        other.adData == adData &&
        other.voltage == voltage &&
        other.batteryLevel == batteryLevel;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        adData.hashCode ^
        voltage.hashCode ^
        batteryLevel.hashCode;
  }
}
