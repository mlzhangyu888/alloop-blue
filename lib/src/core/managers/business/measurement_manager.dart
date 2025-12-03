import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/measurement/measurement.dart';

/// 测量控制管理器
///
/// 管理设备测量控制，提供：
/// - 启动/停止心率测量（指令 0x06, Cmd=0x01/0x00）
/// - 启动/停止血氧测量（指令 0x06, Cmd=0x02/0x00）
/// - 启动/停止运动模式（指令 0x06, Cmd=0x03/0x00）
/// - 启动/停止 OSAS 监测（指令 0x06, Cmd=0x04/0x00）
/// - 工厂模式验证测量（指令 0x06, Cmd=0x11-0x14）
///
/// ## 架构说明
///
/// - 继承 [BaseBusinessManager] 获得通用命令发送能力
/// - 处理参数条件依赖（type/timeout 只在特定 Cmd 时发送）
/// - 处理响应状态码（0x00/0xFC/0xFD/0xFE）
/// - 不负责实时数据监听（由 RealtimeDataManager 负责）
///
/// ## 协议说明
///
/// ### 参数条件依赖：
/// - **Cmd=0x03 (运动模式)**：需要 type (SportType) + timeout (30min为单位)
/// - **Cmd=0x12 (心率算法验证)**：需要 type (ActivityType)
/// - **Cmd=0x04 (OSAS监测)**：osaSn/startUTC/CurRefUTC 参数已废弃，不发送
/// - **其他 Cmd**：无额外参数
///
/// ### 点测约束：
/// - 如果当前处于运动模式，则点测不生效
/// - 运动模式下停止测量会退出运动模式
/// - 蓝牙断开后会自动停止点测模式和 OSAS 测量
///
/// ## 使用示例
///
/// ```dart
/// final manager = MeasurementManager(protocolHandler);
///
/// // 启动心率测量
/// await manager.startHeartRateMeasurement(deviceId);
///
/// // 启动血氧测量
/// await manager.startBloodOxygenMeasurement(deviceId);
///
/// // 启动运动模式（户外跑步，超时4小时）
/// await manager.startSportMode(
///   deviceId,
///   SportType.outdoorRunning,
///   timeoutHours: 4,
/// );
///
/// // 停止测量
/// await manager.stopMeasurement(deviceId);
/// ```
class MeasurementManager extends BaseBusinessManager {
  // ==================== 测量命令码（私有常量）====================

  /// 停止测量 (0x00)
  static const int _cmdStop = 0x00;

  /// 心率测量 (0x01)
  static const int _cmdHeartRate = 0x01;

  /// 血氧测量 (0x02)
  static const int _cmdBloodOxygen = 0x02;

  /// 运动模式 (0x03)
  static const int _cmdSportMode = 0x03;

  /// OSAS 监测 (0x04)
  static const int _cmdOsas = 0x04;

  /// 工厂模式 - 血氧算法验证 (0x11)
  static const int _cmdFactorySpO2 = 0x11;

  /// 工厂模式 - 心率算法验证 (0x12)
  static const int _cmdFactoryHR = 0x12;

  /// 工厂模式 - 血氧免心率验证 (0x13)
  static const int _cmdFactorySpO2WithoutHR = 0x13;

  /// 工厂模式 - OSA 验证 (0x14)
  static const int _cmdFactoryOsa = 0x14;

  // ==================== 构造函数 ====================

  /// 构造函数：初始化测量控制管理器
  /// [protocolHandler] 协议处理器实例
  MeasurementManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'MeasurementManager');

  // ==================== 正常模式 - 测量控制 ====================

  /// 启动心率测量（Cmd=0x01）
  ///
  /// 启动实时心率点测模式，设备会持续测量心率直到调用 [stopMeasurement]。
  ///
  /// **注意**：如果当前处于运动模式，则点测不生效。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败（设备在仓、已在运动模式等）
  /// - [AlloopProtocolException] 协议错误
  Future<void> startHeartRateMeasurement(String deviceId) async {
    await _startMeasurement(deviceId, _cmdHeartRate);
    log('Heart rate measurement started');
  }

  /// 启动血氧测量（Cmd=0x02）
  ///
  /// 启动实时血氧点测模式，设备会持续测量血氧直到调用 [stopMeasurement]。
  ///
  /// **注意**：如果当前处于运动模式，则点测不生效。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量启动失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> startBloodOxygenMeasurement(String deviceId) async {
    await _startMeasurement(deviceId, _cmdBloodOxygen);
    log('Blood oxygen measurement started');
  }

  /// 启动运动模式（Cmd=0x03）
  ///
  /// 启动运动模式测量，设备会根据指定的运动类型持续测量心率和运动数据。
  ///
  /// **参数说明**：
  /// - [type] 运动类型（户外跑步、户外步行、室内跑步、户外骑行、室内动感单车）
  /// - [timeoutHours] 断连超时时间（小时），范围 0.5-8h，默认 4h
  ///   - 当蓝牙断开超过此时间，设备会自动退出运动模式
  ///   - 设置为 null 或超出范围时使用设备默认值
  ///
  /// **注意**：
  /// - 运动模式期间，点测模式不生效
  /// - 停止测量会退出运动模式
  ///
  /// [deviceId] 设备 ID
  /// [type] 运动类型
  /// [timeoutHours] 断连超时时间（小时），0.5-8h
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败（已在运动模式、历史数据未上传等）
  /// - [AlloopProtocolException] 协议错误
  Future<void> startSportMode(
    String deviceId,
    SportType type, {
    double timeoutHours = 4.0,
  }) async {
    // 将小时转换为 30min 为单位（协议要求）
    // 范围：0.5h-8h → 1-16
    int timeoutValue = (timeoutHours * 2).round().clamp(1, 16);

    // Content: [Cmd, type, timeout]
    await _startMeasurement(
      deviceId,
      _cmdSportMode,
      additionalParams: [type.value, timeoutValue],
    );

    log(
      'Sport mode started: type=${type.displayName}, '
      'timeout=${timeoutHours}h (${timeoutValue * 30}min)',
    );
  }

  /// 启动 OSAS 监测模式（Cmd=0x04）
  ///
  /// 启动睡眠呼吸暂停综合症（OSAS）监测模式，用于检测睡眠期间的呼吸暂停事件。
  ///
  /// **注意**：
  /// - 协议中的 osaSn/startUTC/CurRefUTC 参数已废弃，SDK 不发送这些参数
  /// - 蓝牙断开后会自动停止 OSAS 监测
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败（低电量、存储已满等）
  /// - [AlloopProtocolException] 协议错误
  Future<void> startOsasMonitoring(String deviceId) async {
    // 不发送废弃的参数
    await _startMeasurement(deviceId, _cmdOsas);
    log('OSAS monitoring started');
  }

  /// 停止测量（Cmd=0x00）
  ///
  /// 停止当前的测量模式（心率、血氧、运动模式、OSAS监测）。
  ///
  /// **注意**：如果当前处于运动模式，停止测量会退出运动模式。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 停止失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> stopMeasurement(String deviceId) async {
    await _startMeasurement(deviceId, _cmdStop);
    log('Measurement stopped');
  }

  // ==================== 工厂模式 - 算法验证 ====================

  /// 启动工厂血氧算法验证测量（Cmd=0x11）
  ///
  /// **工厂模式专用**，用于血氧算法验证，会实时上传 PPG 和三轴数据以及测量结果。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> startFactoryBloodOxygenVerification(String deviceId) async {
    await _startMeasurement(deviceId, _cmdFactorySpO2);
    log('Factory blood oxygen verification started');
  }

  /// 启动工厂心率算法验证测量（Cmd=0x12）
  ///
  /// **工厂模式专用**，用于心率算法验证，需要指定活动类型。
  ///
  /// **参数说明**：
  /// - [activityType] 活动类型（正常睡眠、户外跑步、户外步行、室内跑步、户外骑行）
  ///   - 用于算法针对不同活动场景进行验证
  ///
  /// [deviceId] 设备 ID
  /// [activityType] 活动类型
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> startFactoryHeartRateVerification(
    String deviceId,
    ActivityType activityType,
  ) async {
    // Content: [Cmd, activityType]
    await _startMeasurement(
      deviceId,
      _cmdFactoryHR,
      additionalParams: [activityType.value],
    );

    log(
      'Factory heart rate verification started: '
      'activityType=${activityType.displayName}',
    );
  }

  /// 启动工厂血氧免心率验证测量（Cmd=0x13）
  ///
  /// **工厂模式专用**，用于血氧算法验证（不包含心率测量）。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> startFactoryBloodOxygenWithoutHR(String deviceId) async {
    await _startMeasurement(deviceId, _cmdFactorySpO2WithoutHR);
    log('Factory blood oxygen (without HR) verification started');
  }

  /// 启动工厂 OSA 验证测量（Cmd=0x14）
  ///
  /// **工厂模式专用**，用于 OSA（阻塞性睡眠呼吸暂停）算法验证。
  ///
  /// [deviceId] 设备 ID
  ///
  /// 抛出异常：
  /// - [MeasurementException] 启动失败
  /// - [AlloopProtocolException] 协议错误
  Future<void> startFactoryOsaVerification(String deviceId) async {
    await _startMeasurement(deviceId, _cmdFactoryOsa);
    log('Factory OSA verification started');
  }

  // ==================== 内部实现 ====================

  /// 核心测量命令发送方法
  ///
  /// 发送启动测量指令（0x06），并处理响应状态码。
  ///
  /// [deviceId] 设备 ID
  /// [cmd] 测量命令码（0x00-0x04, 0x11-0x14）
  /// [additionalParams] 额外参数（如 type, timeout）
  ///
  /// 抛出异常：
  /// - [MeasurementException] 测量失败（包含响应状态码和错误信息）
  /// - [AlloopProtocolException] 协议错误
  Future<void> _startMeasurement(
    String deviceId,
    int cmd, {
    List<int>? additionalParams,
  }) async {
    // 构建 Content: [Cmd, ...additionalParams]
    final content = <int>[cmd];
    if (additionalParams != null) {
      content.addAll(additionalParams);
    }

    // 发送命令，自动验证响应类型 0x06 → 0x86
    final response = await sendCommand(
      deviceId,
      AlloopCommand.startMeasurement,
      content: content,
      expectedResponseType: AlloopCommand.startMeasurementResponse,
    );

    // 解析响应状态
    final measurementResponse = MeasurementResponse.fromBytes(response.content);

    // 检查是否成功
    if (!measurementResponse.isSuccess) {
      throw MeasurementException(
        measurementResponse.errorMessage ?? 'Measurement failed',
        statusCode: measurementResponse.status,
      );
    }

    log(
      'Measurement command executed successfully: Cmd=0x${cmd.toRadixString(16)}',
    );
  }

  // ==================== 资源清理 ====================

  /// 释放资源
  ///
  /// 由于此管理器不持有流资源，所以只需调用基类的 dispose
  @override
  Future<void> dispose() async {
    log('Disposing MeasurementManager');
    super.dispose();
  }
}
