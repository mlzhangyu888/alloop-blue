import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/queue/command_priority.dart';

/// 蓝牙命令数据结构
///
/// 封装单个蓝牙指令的所有属性，包括：
/// - 命令类型和内容
/// - 重试配置
/// - 超时配置
/// - 回调处理
class BleCommand {
  /// 帧类型（命令 ID）
  final int frameType;

  /// 指令内容数据
  final List<int> content;

  /// 当前重试次数
  int retryCount = 0;

  /// 最大重试次数
  final int maxRetryCount;

  /// 超时时间（毫秒）
  final int timeoutMs;

  /// 指令间隔时间（毫秒）
  final int intervalMs;

  /// 是否需要写入响应确认
  final bool withoutResponse;

  /// 任意响应即成功
  ///
  /// 用于某些不需要严格匹配响应类型的场景
  final bool anyResponseSuccess;

  /// 相同指令丢弃
  ///
  /// 如果队列中已存在相同类型的指令，则丢弃新指令
  final bool sameDiscard;

  /// 只发送 content（不加帧头和校验）
  ///
  /// 用于 OTA 数据传输等特殊场景
  final bool onlyContent;

  /// 是否写入日志
  final bool writeLog;

  /// 命令优先级
  final CommandPriority priority;

  /// 是否可被中断
  final bool interruptible;

  BleCommand({
    required this.frameType,
    required this.content,
    this.maxRetryCount = 3,
    this.timeoutMs = 5000,
    this.intervalMs = 400,
    this.withoutResponse = false,
    this.anyResponseSuccess = false,
    this.sameDiscard = false,
    this.onlyContent = false,
    this.writeLog = true,
    this.priority = CommandPriority.normal,
    this.interruptible = true,
  });

  /// 根据 cmdMaps 查找对应的响应帧类型
  int? get responseFrameType => _cmdMaps[frameType];

  /// 是否需要等待命令响应
  bool get isWaitForResponse => (responseFrameType ?? 0) > 0;

  /// 是否是快速命令（确认帧等）
  ///
  /// 快速命令发送后不需要延时即可发送下一个
  bool get isQuickCmd => _quickCmds.contains(frameType);

  /// 帧类型的 16 进制字符串表示
  String get hexFrameType => '0x${frameType.toRadixString(16).padLeft(2, '0')}';

  /// 判断是否为关键命令
  bool get isCritical => priority == CommandPriority.critical;

  /// 判断是否为高优先级以上
  bool get isHighOrAbove => priority.isHighOrAbove;

  /// 判断是否为低优先级以下（可被中断）
  bool get isLowOrBelow => priority.isLowOrBelow;

  /// 判断是否为可中断命令
  bool get isInterruptibleCommand => interruptible && isLowOrBelow;

  @override
  String toString() {
    return 'BleCommand(type: $hexFrameType, priority: ${priority.name}, content: ${content.length} bytes, retry: $retryCount/$maxRetryCount, interruptible: $interruptible)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BleCommand) return false;
    return frameType == other.frameType;
  }

  @override
  int get hashCode => frameType.hashCode;
}

/// 命令映射表
///
/// 定义需要等待响应的指令及其对应的响应帧类型
/// key: 请求帧类型
/// value: 响应帧类型
final Map<int, int> _cmdMaps = {
  // 授权
  AlloopCommand.authorization: AlloopCommand.authorizationResponse,

  // 用户绑定
  AlloopCommand.userBinding: AlloopCommand.userBindingResponse,

  // 工作模式
  AlloopCommand.workModeSet: AlloopCommand.workModeSetResponse,

  // 参数请求
  AlloopCommand.parameterRequest: AlloopCommand.parameterRequestResponse,

  // 参数设置
  AlloopCommand.parameterSet: AlloopCommand.parameterSetResponse,

  // 测量控制
  AlloopCommand.startMeasurement: AlloopCommand.startMeasurementResponse,

  // 设备状态
  AlloopCommand.deviceStatusRequest: AlloopCommand.deviceStatusResponse,

  // 系统控制
  AlloopCommand.systemControl: AlloopCommand.systemControlResponse,

  // OTA 升级
  AlloopCommand.otaUpgradeRequest: AlloopCommand.otaUpgradeResponse,

  // 历史数据同步
  AlloopCommand.historyMeasurementsSync:
      AlloopCommand.historyMeasurementsSyncResponse,
  AlloopCommand.historySportsRecordsSync:
      AlloopCommand.historySportsRecordsSyncResponse,
  AlloopCommand.historyActivitiesSync:
      AlloopCommand.historyActivitiesSyncResponse,

  // 工厂测试指令
  FactoryTestCommands.exitFactoryMode:
      FactoryTestCommands.exitFactoryModeResponse,
  FactoryTestCommands.enterShippingMode:
      FactoryTestCommands.enterShippingModeResponse,
  FactoryTestCommands.ppgTest: FactoryTestCommands.ppgTestResponse,
  FactoryTestCommands.accelerometerTest:
      FactoryTestCommands.accelerometerTestResponse,
  FactoryTestCommands.ledTest: FactoryTestCommands.ledTestResponse,
  FactoryTestCommands.gyroscopeTest: FactoryTestCommands.gyroscopeTestResponse,
  FactoryTestCommands.batteryTest: FactoryTestCommands.batteryTestResponse,
  FactoryTestCommands.burnCode: FactoryTestCommands.burnCodeResponse,
  FactoryTestCommands.verifyCode: FactoryTestCommands.verifyCodeResponse,
  FactoryTestCommands.temperatureTest:
      FactoryTestCommands.temperatureTestResponse,
  FactoryTestCommands.bluetoothCarrierTest:
      FactoryTestCommands.bluetoothCarrierTestResponse,
  FactoryTestCommands.chargeDischargeTest:
      FactoryTestCommands.chargeDischargeTestResponse,
  FactoryTestCommands.quaternionTest:
      FactoryTestCommands.quaternionTestResponse,
  FactoryTestCommands.deviceStatusSet:
      FactoryTestCommands.deviceStatusSetResponse,
};

/// 快速指令列表
///
/// 这些指令发送后不需要延时即可发送下一个，用于加快数据同步速度
/// 主要是历史数据同步和实时数据的确认帧
final List<int> _quickCmds = [
  // 实时数据确认帧
  AlloopCommand.realTimePpgDataSyncConfirm, // 0x92
  AlloopCommand.realTimeAccDataSyncConfirm, // 0x93
  AlloopCommand.realTimeGyroDataSyncConfirm, // 0x94
  AlloopCommand.realTimeMeasurementSyncConfirm, // 0x95
  // 历史数据同步确认帧
  AlloopCommand.historyMeasurementsSyncResponse, // 0xC0
  AlloopCommand.historySportsRecordsSyncResponse, // 0xC1
  AlloopCommand.historyActivitiesSyncResponse, // 0xC3
  AlloopCommand.historyActivitiesV2SyncConfirm, // 0xC7
];

/// 蓝牙命令错误
class BleCommandError implements Exception {
  /// 错误码
  final int code;

  /// 错误消息
  final String message;

  /// 附加数据
  final dynamic data;

  const BleCommandError(this.code, this.message, {this.data});

  /// 断开连接错误
  static const int disconnectCode = -1;

  /// 超时错误
  static const int timeoutCode = -2;

  /// 设备在充电仓中
  static const int inboxCode = -3;

  /// 未预期的错误
  static const int unhopedCode = -110;

  /// 创建断开连接错误
  factory BleCommandError.disconnect(String message, {dynamic data}) =>
      BleCommandError(disconnectCode, message, data: data);

  /// 创建超时错误
  factory BleCommandError.timeout(String message, {dynamic data}) =>
      BleCommandError(timeoutCode, message, data: data);

  /// 创建充电仓错误
  factory BleCommandError.inbox(String message, {dynamic data}) =>
      BleCommandError(inboxCode, message, data: data);

  /// 创建未预期错误
  factory BleCommandError.unhoped(String message, {dynamic data}) =>
      BleCommandError(unhopedCode, message, data: data);

  @override
  String toString() => 'BleCommandError($code): $message';
}
