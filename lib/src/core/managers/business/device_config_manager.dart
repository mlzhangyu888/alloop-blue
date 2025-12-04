import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/config/adaptive_sports_status.dart';
import 'package:alloop_blue/src/models/config/idac_config.dart';
import 'package:alloop_blue/src/models/config/led_current.dart';
import 'package:alloop_blue/src/models/config/led_idac.dart';
import 'package:alloop_blue/src/models/config/measurement_interval.dart';
import 'package:alloop_blue/src/models/config/osa_status.dart';
import 'package:alloop_blue/src/models/config/parameter_type.dart';
import 'package:alloop_blue/src/models/config/tia_config.dart';
import 'package:alloop_blue/src/models/config/user_info.dart';

/// 设备参数配置管理器
///
/// 负责设备参数的查询和设置，支持以下参数类型：
///
/// **日常使用参数（用户级功能）**:
/// - 测量间隔（正常模式 vs 节能模式）
/// - 用户信息（性别、年龄、体重、身高）
/// - OSA 监测计划（启动/关闭睡眠呼吸暂停监测）
/// - 自适应运动监测计划（启动/关闭自动运动识别）
///
/// **硬件校准参数（生产线/工程师级功能）**:
/// - IDAC 参数（PPG 传感器校准）
/// - LED IDAC 偏置（LED 电流偏置校准）
/// - LED 电流（LED 电流设置）
/// - TIA 参数（跨阻放大器参数）
/// - todo 三轴传感器参数（加速度计校准）
/// - todo 算法参数（算法调试参数）
///
/// **协议支持**: Alloop 协议01 § 7.4/7.5
/// - 0x04/0x84 - 参数查询
/// - 0x05/0x85 - 参数设置
///
/// **重要说明**:
/// 参数配置指令（0x04/0x05）是标准协议指令，可在正常模式和工厂模式下使用。
/// 真正的"工厂模式指令"是协议 6.3 章节定义的命令（0x20-0x2E），它们有不同的数据帧格式。
class DeviceConfigManager extends BaseBusinessManager {
  /// 构造函数
  ///
  /// [protocolHandler] 协议处理器实例
  DeviceConfigManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'DeviceConfigManager');

  // ==================== 私有泛型方法 ====================

  /// 通用参数查询方法（私有）
  ///
  /// 统一处理参数查询的协议交互和验证逻辑，消除重复代码。
  ///
  /// **参数**:
  /// - [deviceId] 设备ID
  /// - [parameterType] 参数类型枚举
  /// - [parser] 数据解析函数（输入为去掉 type 字段后的数据）
  /// - [minimumResponseLength] 最小响应长度（默认2，包括type字段）
  ///
  /// **返回**: 解析后的参数对象
  ///
  /// **抛出**:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<T> _queryParameter<T>({
    required String deviceId,
    required ParameterType parameterType,
    required T Function(List<int> bytes) parser,
    int minimumResponseLength = 2,
  }) async {
    // 硬件参数自动添加警告日志前缀
    final logPrefix = parameterType.isHardwareParameter ? '⚠️ ' : '';
    log(
      '${logPrefix}Querying ${parameterType.getTypeName()} for device: $deviceId',
    );

    // 发送查询指令
    final response = await sendCommand(
      deviceId,
      AlloopCommand.parameterRequest,
      content: [parameterType.value],
      expectedResponseType: AlloopCommand.parameterRequestResponse,
    );

    // 第一步：检查是否至少有 type 字段（1字节）
    if (response.content.isEmpty) {
      throw AlloopProtocolException(
        'Empty response for ${parameterType.getTypeName()}',
      );
    }

    // 第二步：验证 type 字段
    final responseType = response.content[0];

    // 特殊处理：设备返回 0x00 表示参数未设置（未绑定）
    // 注意：此时 response.content 可能只有少量字节，不需要完整数据
    if (responseType == 0x00) {
      throw ParameterNotSetException(parameterType.getTypeName());
    }

    // 第三步：验证 type 字段是否匹配
    if (responseType != parameterType.value) {
      throw AlloopProtocolException(
        'Unexpected parameter type in response: 0x${responseType.toRadixString(16)}, '
        'expected: 0x${parameterType.value.toRadixString(16)}',
      );
    }

    // 第四步：验证完整响应长度（仅在 type 正确时检查）
    if (response.content.length < minimumResponseLength) {
      throw AlloopProtocolException(
        'Invalid ${parameterType.getTypeName()} response length: ${response.content.length}, '
        'expected at least $minimumResponseLength bytes',
      );
    }

    // 解析数据（跳过第一个字节 type）
    final result = parser(response.content.sublist(1));
    log('${parameterType.getTypeName()}: $result');
    return result;
  }

  /// 通用参数设置方法（私有）
  ///
  /// 统一处理参数设置的协议交互和验证逻辑，消除重复代码。
  ///
  /// **参数**:
  /// - [deviceId] 设备ID
  /// - [parameterType] 参数类型枚举
  /// - [data] 要设置的数据
  /// - [serializer] 数据序列化函数（将对象转为字节数组）
  ///
  /// **抛出**:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> _setParameter<T>({
    required String deviceId,
    required ParameterType parameterType,
    required T data,
    required List<int> Function(T data) serializer,
  }) async {
    // 硬件参数自动添加警告日志前缀
    final logPrefix = parameterType.isHardwareParameter ? '⚠️ ' : '';
    log(
      '${logPrefix}Setting ${parameterType.getTypeName()} for device: $deviceId, data: $data',
    );

    // 构建请求内容（type + 序列化后的数据）
    final content = [parameterType.value, ...serializer(data)];

    // 发送设置指令
    final response = await sendCommand(
      deviceId,
      AlloopCommand.parameterSet,
      content: content,
      expectedResponseType: AlloopCommand.parameterSetResponse,
    );

    // 第一步：检查是否至少有 type 字段（1字节）
    if (response.content.isEmpty) {
      throw AlloopProtocolException(
        'Empty response for set ${parameterType.getTypeName()}',
      );
    }

    // 第二步：验证 type 字段
    final responseType = response.content[0];

    // 特殊处理：设备返回 0x00 表示操作不允许（可能设备处于特殊状态）
    // 注意：此时 response.content 可能只有1字节
    if (responseType == 0x00) {
      throw ParameterNotSetException(parameterType.getTypeName());
    }

    // 第三步：验证 type 字段是否匹配
    if (responseType != parameterType.value) {
      throw AlloopProtocolException(
        'Unexpected parameter type in response: 0x${responseType.toRadixString(16)}, '
        'expected: 0x${parameterType.value.toRadixString(16)}',
      );
    }

    // 第四步：验证完整响应长度（仅在 type 正确时检查）
    if (response.content.length < 2) {
      throw AlloopProtocolException(
        'Invalid set ${parameterType.getTypeName()} response length: ${response.content.length}',
      );
    }

    // 第五步：验证 status 字段
    final status = response.content[1];
    if (status != 0x00) {
      throw AlloopProtocolException(
        'Failed to set ${parameterType.getTypeName()}: status=0x${status.toRadixString(16)}',
      );
    }

    log('${parameterType.getTypeName()} set successfully');
  }

  // ==================== 测量间隔参数 ====================

  /// 查询测量间隔
  ///
  /// 返回当前设备的测量间隔模式（正常模式 vs 节能模式）。
  ///
  /// **协议**: 0x04 (type=0x20) → 0x84
  ///
  /// **模式对比**:
  /// - 正常模式: 2.5min心率 + 5min血氧，续航 3-5 天
  /// - 节能模式: 15min心率 + 30min血氧，续航 7-10 天
  ///
  /// 示例:
  /// ```dart
  /// final interval = await deviceConfigManager.getMeasurementInterval(deviceId);
  /// if (interval == MeasurementInterval.eco) {
  ///   print('当前处于节能模式，续航约 7-10 天');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<MeasurementInterval> getMeasurementInterval(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.measurementInterval,
      parser: (bytes) => MeasurementInterval.fromValue(bytes[0]),
    );
  }

  /// 设置测量间隔
  ///
  /// 切换测量间隔模式，在数据密度和续航时间之间做出权衡。
  ///
  /// **协议**: 0x05 (type=0x20) → 0x85
  ///
  /// **模式对比**:
  /// - 正常模式: 2.5min心率 + 5min血氧，续航 3-5 天
  /// - 节能模式: 15min心率 + 30min血氧，续航 7-10 天
  ///
  /// 示例:
  /// ```dart
  /// // 切换到节能模式以延长续航
  /// await deviceConfigManager.setMeasurementInterval(
  ///   deviceId,
  ///   MeasurementInterval.eco,
  /// );
  /// print('已切换到节能模式，续航约 7-10 天');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setMeasurementInterval(
    String deviceId,
    MeasurementInterval interval,
  ) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.measurementInterval,
      data: interval,
      serializer: (interval) => [interval.value],
    );
  }

  // ==================== 用户信息参数 ====================

  /// 查询用户信息
  ///
  /// 获取设备中保存的用户个人信息（性别、年龄、体重、身高）。
  ///
  /// **协议**: 0x04 (type=0x21) → 0x84
  ///
  /// **影响**:
  /// - 心率算法精度
  /// - 血氧算法精度
  /// - 卡路里计算
  /// - 运动强度评估
  ///
  /// 示例:
  /// ```dart
  /// final userInfo = await deviceConfigManager.getUserInfo(deviceId);
  /// print('性别: ${userInfo.gender}');
  /// print('年龄: ${userInfo.age}');
  /// print('体重: ${userInfo.weight} kg');
  /// print('身高: ${userInfo.height} cm');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<UserInfo> getUserInfo(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.userInfo,
      parser: (bytes) => UserInfo.fromBytes(bytes),
      minimumResponseLength: 6, // type + gender + age + weight(2) + height
    );
  }

  /// 设置用户信息
  ///
  /// 将用户个人信息写入设备，影响算法计算精度。
  ///
  /// **协议**: 0x05 (type=0x21) → 0x85
  ///
  /// **参数范围**:
  /// - 年龄: 1-150 岁
  /// - 体重: 20.0-200.0 kg
  /// - 身高: 100-250 cm
  ///
  /// **注意事项**:
  /// - 参数范围由 UserInfoRequest 构造函数验证
  /// - 如果性别为"其他"，固件会默认为"男性"
  /// - 体重精度为 0.1 kg，会自动四舍五入
  ///
  /// 示例:
  /// ```dart
  /// await deviceConfigManager.setUserInfo(
  ///   deviceId,
  ///   userInfo: UserInfoRequest(
  ///     gender: Gender.male,
  ///     age: 30,
  ///     weight: 70.5,
  ///     height: 175,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setUserInfo(
    String deviceId, {
    required UserInfoRequest userInfo,
  }) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.userInfo,
      data: userInfo,
      serializer: (request) => userInfo.toBytes(),
    );
  }

  // ==================== OSA 监测计划参数 ====================

  /// 查询 OSA 监测计划状态
  ///
  /// 获取当前 OSA（睡眠呼吸暂停综合症）监测计划的状态。
  ///
  /// **协议**: 0x04 (type=0x22) → 0x84
  ///
  /// **状态说明**:
  /// - `off`: 监测计划关闭
  /// - `monitoring`: 正在监测中
  /// - `pendingClose`: 待关闭（睡眠保护 - 等待用户醒来后自动关闭）
  ///
  /// **睡眠保护机制**:
  /// 如果用户在睡眠中关闭 OSA 监测，设备会进入 `pendingClose` 状态，
  /// 等待用户醒来后自动关闭，避免打断睡眠。
  ///
  /// 示例:
  /// ```dart
  /// final status = await deviceConfigManager.getOsaMonitoringStatus(deviceId);
  /// if (status == OsaStatus.monitoring) {
  ///   print('OSA 监测进行中');
  /// } else if (status == OsaStatus.pendingClose) {
  ///   print('OSA 监测待关闭（等待用户醒来）');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<OsaStatus> getOsaMonitoringStatus(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.osaMonitoring,
      parser: (bytes) => OsaStatus.fromValue(bytes[0]),
    );
  }

  /// 设置 OSA 监测计划
  ///
  /// 启动或关闭 OSA（睡眠呼吸暂停综合症）监测计划。
  ///
  /// **协议**: 0x05 (type=0x22) → 0x85
  ///
  /// **参数说明**:
  /// - `enable`: true 启动监测，false 关闭监测
  /// - `forceClose`: 是否强制立即关闭（仅在 enable=false 时有效）
  ///
  /// **睡眠保护机制**:
  /// - 正常关闭（forceClose=false）: 如果用户在睡眠中，设备会进入 `pendingClose` 状态，
  ///   等待用户醒来后自动关闭，避免打断睡眠
  /// - 强制关闭（forceClose=true）: 立即关闭监测，不考虑睡眠状态
  ///
  /// 示例:
  /// ```dart
  /// // 启动 OSA 监测
  /// await deviceConfigManager.setOsaMonitoring(
  ///   deviceId,
  ///   enable: true,
  /// );
  ///
  /// // 正常关闭（睡眠保护）
  /// await deviceConfigManager.setOsaMonitoring(
  ///   deviceId,
  ///   enable: false,
  /// );
  ///
  /// // 强制立即关闭
  /// await deviceConfigManager.setOsaMonitoring(
  ///   deviceId,
  ///   enable: false,
  ///   forceClose: true,
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setOsaMonitoring(
    String deviceId, {
    required bool enable,
    bool forceClose = false,
  }) async {
    // 确定控制字节（业务逻辑）
    final int controlByte;
    if (enable) {
      controlByte = 0x01; // 启动 OSA 监测
    } else if (forceClose) {
      controlByte = 0x02; // 立即关闭 OSA 监测
    } else {
      controlByte = 0x00; // 正常关闭 OSA 监测（睡眠保护）
    }

    // 调用泛型方法发送设置指令
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.osaMonitoring,
      data: controlByte,
      serializer: (byte) => [byte],
    );
  }

  // ==================== 自适应运动监测计划参数 ====================

  /// 查询自适应运动监测计划状态
  ///
  /// 获取当前自适应运动监测计划的启用状态。
  ///
  /// **协议**: 0x04 (type=0x23) → 0x84
  ///
  /// **功能说明**:
  /// 自适应运动监测可以自动识别用户的运动类型：
  /// - 自动健走
  /// - 自动跑步
  /// - 自动户外骑行
  /// - 球类运动
  ///
  /// **与运动模式的区别**:
  /// - 运动模式: 用户主动启动的运动测量（通过 MeasurementManager）
  /// - 自适应运动监测: 设备自动检测和记录运动活动
  ///
  /// 示例:
  /// ```dart
  /// final status = await deviceConfigManager.getSportsMonitoringStatus(deviceId);
  /// if (status == AdaptiveSportsStatus.enabled) {
  ///   print('自适应运动监测已启用');
  /// }
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<AdaptiveSportsStatus> getSportsMonitoringStatus(
    String deviceId,
  ) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.adaptiveSportsMonitoring,
      parser: (bytes) => AdaptiveSportsStatus.fromValue(bytes[0]),
    );
  }

  /// 设置自适应运动监测计划
  ///
  /// 启用或关闭自适应运动监测计划。
  ///
  /// **协议**: 0x05 (type=0x23) → 0x85
  ///
  /// **功能说明**:
  /// - 启用后，设备会自动检测用户的运动活动并记录特征数据
  /// - 自动识别的运动类型包括：健走、跑步、骑行、球类运动等
  ///
  /// **注意事项**:
  /// - 与运动模式（MeasurementManager）不冲突，两者可以同时使用
  /// - 自适应监测在后台运行，不影响正常测量和点测功能
  ///
  /// 示例:
  /// ```dart
  /// // 启用自适应运动监测
  /// await deviceConfigManager.setSportsMonitoring(
  ///   deviceId,
  ///   enable: true,
  /// );
  ///
  /// // 关闭自适应运动监测
  /// await deviceConfigManager.setSportsMonitoring(
  ///   deviceId,
  ///   enable: false,
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setSportsMonitoring(
    String deviceId, {
    required bool enable,
  }) async {
    final controlByte = enable ? 0x01 : 0x00;

    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.adaptiveSportsMonitoring,
      data: controlByte,
      serializer: (byte) => [byte],
    );
  }

  // ==================== 硬件校准参数 ====================

  /// 查询 IDAC 配置
  ///
  /// 获取当前设备的 IDAC（数字模拟转换器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **协议**: 0x04 (type=0x02) → 0x84
  ///
  /// **IDAC 说明**:
  /// IDAC 用于 PPG 传感器校准，不正确的配置可能导致传感器数据异常。
  ///
  /// 示例:
  /// ```dart
  /// final idacConfig = await deviceConfigManager.getIdacConfig(deviceId);
  /// print('极性: ${idacConfig.polarity}');
  /// print('范围: ${idacConfig.range}');
  /// print('开关: ${idacConfig.switchEnabled}');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<IdacConfig> getIdacConfig(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.idacConfig,
      parser: (bytes) => IdacConfig.fromBytes(bytes),
      minimumResponseLength: 4, // type + pol + range + sw
    );
  }

  /// 设置 IDAC 配置
  ///
  /// 设置设备的 IDAC（数字模拟转换器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致传感器数据异常。
  ///
  /// **协议**: 0x05 (type=0x02) → 0x85
  ///
  /// 示例:
  /// ```dart
  /// await deviceConfigManager.setIdacConfig(
  ///   deviceId,
  ///   IdacConfig(
  ///     polarity: IdacPolarity.negative,
  ///     range: IdacRange.range31_75uA,
  ///     switchEnabled: true,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setIdacConfig(String deviceId, IdacConfig config) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.idacConfig,
      data: config,
      serializer: (config) => config.toBytes(),
    );
  }

  /// 查询 LED IDAC 偏置
  ///
  /// 获取当前设备的 LED IDAC 偏置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **协议**: 0x04 (type=0x03) → 0x84
  ///
  /// **IDAC 偏置说明**:
  /// LED IDAC 偏置用于 LED 电流偏置校准，单位取决于 IDAC Range 设置：
  /// - IDAC_Range=0: 0.125 μA
  /// - IDAC_Range=1: 0.25 μA (默认)
  /// - IDAC_Range=2: 0.5 μA
  /// - IDAC_Range=3: 1 μA
  ///
  /// 示例:
  /// ```dart
  /// final ledIdac = await deviceConfigManager.getLedIdac(deviceId);
  /// print('LED1 偏置: ${ledIdac.idacLed1}');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<LedIdac> getLedIdac(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.ledIdacOffset,
      parser: (bytes) => LedIdac.fromBytes(bytes),
      minimumResponseLength: 5, // type + 4个LED值
    );
  }

  /// 设置 LED IDAC 偏置
  ///
  /// 设置设备的 LED IDAC 偏置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致 PPG 信号异常。
  ///
  /// **协议**: 0x05 (type=0x03) → 0x85
  ///
  /// **参数范围**: 0-127
  ///
  /// 示例:
  /// ```dart
  /// await deviceConfigManager.setLedIdac(
  ///   deviceId,
  ///   LedIdac(
  ///     idacLed1: 64,
  ///     idacLed2: 64,
  ///     idacLed3: 64,
  ///     idacLed4: 64,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setLedIdac(String deviceId, LedIdac ledIdac) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.ledIdacOffset,
      data: ledIdac,
      serializer: (ledIdac) => ledIdac.toBytes(),
    );
  }

  /// 查询 LED 电流
  ///
  /// 获取当前设备的 LED 电流设置。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **协议**: 0x04 (type=0x04) → 0x84
  ///
  /// **电流单位**: 0.2 mA
  /// - 最小值: 0 (0 mA)
  /// - 最大值: 250 (50 mA)
  ///
  /// 示例:
  /// ```dart
  /// final ledCurrent = await deviceConfigManager.getLedCurrent(deviceId);
  /// print('LED1 电流: ${ledCurrent.getLed1CurrentInMa()} mA');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<LedCurrent> getLedCurrent(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.ledCurrent,
      parser: (bytes) => LedCurrent.fromBytes(bytes),
      minimumResponseLength: 5, // type + 4个LED值
    );
  }

  /// 设置 LED 电流
  ///
  /// 设置设备的 LED 电流。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的电流设置可能导致 PPG 信号质量下降或硬件损坏。
  ///
  /// **协议**: 0x05 (type=0x04) → 0x85
  ///
  /// **参数范围**: 0-250（对应 0-50 mA）
  ///
  /// 示例:
  /// ```dart
  /// await deviceConfigManager.setLedCurrent(
  ///   deviceId,
  ///   LedCurrent(
  ///     curLed1: 100,  // 20.0 mA
  ///     curLed2: 100,
  ///     curLed3: 100,
  ///     curLed4: 100,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setLedCurrent(String deviceId, LedCurrent ledCurrent) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.ledCurrent,
      data: ledCurrent,
      serializer: (ledCurrent) => ledCurrent.toBytes(),
    );
  }

  /// 查询 TIA 配置
  ///
  /// 获取当前设备的 TIA（跨阻放大器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  ///
  /// **协议**: 0x04 (type=0x05) → 0x84
  ///
  /// **TIA 说明**:
  /// TIA 用于将 PPG 传感器的微弱电流信号转换为电压信号并放大。
  /// 不正确的配置可能导致信号失真或饱和。
  ///
  /// 示例:
  /// ```dart
  /// final tiaConfig = await deviceConfigManager.getTiaConfig(deviceId);
  /// print('通道: ${tiaConfig.channel}');
  /// print('反馈电阻: ${tiaConfig.rf}');
  /// print('反馈电容: ${tiaConfig.cf}');
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议错误或响应数据无效
  Future<TiaConfig> getTiaConfig(String deviceId) async {
    return await _queryParameter(
      deviceId: deviceId,
      parameterType: ParameterType.tiaConfig,
      parser: (bytes) => TiaConfig.fromBytes(bytes),
      minimumResponseLength: 4, // type + channel + rf + cf
    );
  }

  /// 设置 TIA 配置
  ///
  /// 设置设备的 TIA（跨阻放大器）配置参数。
  ///
  /// **⚠️ 警告**: 仅供生产线/工程师使用，普通用户不应调用此方法！
  /// 不正确的配置可能导致信号失真或饱和。
  ///
  /// **协议**: 0x05 (type=0x05) → 0x85
  ///
  /// 示例:
  /// ```dart
  /// await deviceConfigManager.setTiaConfig(
  ///   deviceId,
  ///   TiaConfig(
  ///     channel: TiaChannel.channel0,
  ///     rf: TiaRf.rf500K,
  ///     cf: TiaCf.cf5p,
  ///   ),
  /// );
  /// ```
  ///
  /// 抛出:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 设置失败（status 非 0x00）
  Future<void> setTiaConfig(String deviceId, TiaConfig tiaConfig) async {
    await _setParameter(
      deviceId: deviceId,
      parameterType: ParameterType.tiaConfig,
      data: tiaConfig,
      serializer: (tiaConfig) => tiaConfig.toBytes(),
    );
  }

  // ==================== 资源释放 ====================

  /// 释放资源
  ///
  /// 清理所有订阅和流控制器。
  @override
  Future<void> dispose() async {
    log('Disposing DeviceConfigManager');
    super.dispose();
  }
}
