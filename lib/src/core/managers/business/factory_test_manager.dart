import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/factory/battery_test_response.dart';

/// 工厂测试管理器
///
/// 管理所有工厂模式测试功能，提供硬件测试和校准能力。
///
/// ## 当前功能（Phase 1）
///
/// - **电量测试**：查询电池电压、ADC 值、电量等级
/// - 支持安全查询（默认）和危险指令（ADC 校准、充电电流设置）
///
/// ## 未来扩展计划
///
/// - **Phase 2**: PPG、加速度、陀螺仪、四元数、温度、LED 测试（6个指令）
/// - **Phase 3**: 烧码、验证码（2个指令）
/// - **Phase 4**: 蓝牙载波、充放电测试（2个指令）
/// - **Phase 5**: 退出工厂、进入船运、设备状态设置（3个指令）
/// - **Phase 6**: 功耗测试（1个指令）
///
/// ## 架构说明
///
/// - 继承 [BaseBusinessManager] 获得统一命令发送能力
/// - 遵循 SOLID 原则：单一职责（工厂测试）
/// - 每个工厂测试指令对应一个独立方法
/// - 危险指令默认禁用，需显式传参
///
/// ## 安全警告
///
/// ⚠️ **危险指令**：
/// - ADC 校准（testCommand=0x01）
/// - 充电电流设置（testCommand=0x02）
///
/// 这些指令可能导致设备损坏，仅在生产线或实验室环境中使用。
/// 务必确认设备可丢弃或有备份后再执行。
///
/// ## 使用示例
///
/// ```dart
/// final manager = FactoryTestManager(protocolHandler);
///
/// // 安全查询电量信息（默认）
/// final batteryTest = await manager.testBattery(deviceId);
/// if (batteryTest.isSuccess) {
///   print('电池电压: ${batteryTest.voltage} mV');
///   print('电量等级: ${batteryTest.batteryLevel}%');
/// } else {
///   print('测试失败: status=${batteryTest.status}');
/// }
///
/// // ⚠️ 危险操作：ADC 校准（需显式传参）
/// final calibration = await manager.testBattery(
///   deviceId,
///   testCommand: 0x01,
/// );
/// ```
///
/// ## 协议参考
///
/// - 电量测试：Alloop 蓝牙协议03 § 7.35（指令 0x26/0xA6）
class FactoryTestManager extends BaseBusinessManager {
  /// 构造函数：初始化工厂测试管理器
  ///
  /// [protocolHandler] 协议处理器实例
  FactoryTestManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'FactoryTestManager');

  // ==================== 电量测试 ====================

  /// 执行电量测试
  ///
  /// 查询设备电池状态，包括 ADC 值、电压、电量等级。
  ///
  /// **协议**: Alloop 蓝牙协议03 § 7.35（指令 0x26/0xA6）
  ///
  /// **参数**:
  /// - [deviceId] 设备 ID
  /// - [testCommand] 测试指令（可选）：
  ///   - `0x00`: 获取当前电量信息（默认，**安全**）
  ///   - `0x01`: 启动 ADC 电压校准 ⚠️ **危险指令**
  ///   - `0x02`: 设置充电电流 ⚠️ **危险指令**
  /// - [ccLevel] 充电电流档位（可选，仅当 testCommand=0x02 时有效）：
  ///   - `0x01`: 挡位-4: 14mA
  ///   - `0x02`: 挡位-3: 16mA
  ///   - `0x03`: 挡位-2: 18mA
  ///   - `0x04`: 挡位-1: 20mA
  ///   - `0x05`: 挡位0: 22mA（默认挡位）
  ///   - `0x06`: 挡位1: 24mA
  ///   - `0x07`: 挡位2: 26mA
  ///   - `0x08`: 挡位3: 28mA
  ///   - `0x09`: 挡位4: 30mA
  ///
  /// **返回**:
  /// - [BatteryTestResponse] 对象，包含：
  ///   - `status`: 响应状态码（0x00 表示成功）
  ///   - `isSuccess`: 是否成功（getter）
  ///   - `adData`: ADC 检测值
  ///   - `voltage`: 电池电压（mV）
  ///   - `batteryLevel`: 电量等级（0-100%）
  ///   - `rawData`: 原始响应字节（用于调试）
  ///
  /// **异常**:
  /// - [AlloopAuthException] 设备未授权
  /// - [AlloopProtocolException] 协议错误（响应数据不足）
  /// - [BleCommandError] 命令执行错误（超时、断开等）
  /// - [ArgumentError] 参数错误（如 testCommand=0x02 但未提供 ccLevel）
  ///
  /// **安全说明**:
  /// - 默认参数（0x00）仅查询电量，**安全无风险**
  /// - 危险指令（0x01, 0x02）需显式传参，会记录警告日志
  /// - 危险指令可能导致设备损坏，请谨慎使用
  ///
  /// **使用示例**:
  /// ```dart
  /// // 安全查询（推荐）
  /// final batteryTest = await manager.testBattery(deviceId);
  /// print('电压: ${batteryTest.voltage} mV');
  ///
  /// // ⚠️ 危险操作：ADC 校准
  /// final calibration = await manager.testBattery(
  ///   deviceId,
  ///   testCommand: 0x01,
  /// );
  ///
  /// // ⚠️ 危险操作：设置充电电流
  /// final setChargingCurrent = await manager.testBattery(
  ///   deviceId,
  ///   testCommand: 0x02,
  ///   ccLevel: 0x05, // 设置为默认挡位 22mA
  /// );
  /// ```
  Future<BatteryTestResponse> testBattery(
    String deviceId, {
    int testCommand = 0x00, // 默认安全查询
    int? ccLevel, // 充电电流档位（仅 testCommand=0x02 时需要）
  }) async {
    // 危险指令警告
    if (testCommand == 0x01) {
      log('⚠️  WARNING: Executing dangerous command 0x01 (ADC Calibration)');
    } else if (testCommand == 0x02) {
      log('⚠️  WARNING: Executing dangerous command 0x02 (Set Charging Current)');

      // 验证 ccLevel 参数
      if (ccLevel == null) {
        throw ArgumentError(
          'ccLevel is required when testCommand=0x02 (Set Charging Current). '
          'Valid values: 0x01-0x09',
        );
      }
      if (ccLevel < 0x01 || ccLevel > 0x09) {
        throw ArgumentError(
          'Invalid ccLevel: 0x${ccLevel.toRadixString(16)}. '
          'Valid range: 0x01-0x09',
        );
      }

      log('Setting charging current level: 0x${ccLevel.toRadixString(16)}');
    }

    // 构建命令内容
    final content = testCommand == 0x02 && ccLevel != null
        ? [testCommand, ccLevel] // 设置充电电流需要 2 字节
        : [testCommand]; // 其他命令只需 1 字节

    // 使用基类的 sendCommand 方法，自动验证响应类型
    final response = await sendCommand(
      deviceId,
      AlloopCommand.batteryTest,
      content: content,
      expectedResponseType: AlloopCommand.batteryTestResponse,
    );

    // 解析响应数据
    final batteryTest = BatteryTestResponse.fromBytes(response.content);

    log('Battery test completed: $batteryTest');

    return batteryTest;
  }

  // ==================== 资源释放 ====================

  @override
  Future<void> dispose() async {
    log('Disposing FactoryTestManager');
    super.dispose();
  }
}
