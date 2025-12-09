import 'dart:async';

import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/factory/factory_acc_request.dart';
import 'package:alloop_blue/src/models/factory/factory_battery.dart';
import 'package:alloop_blue/src/models/factory/factory_bluetooth_carrier_request.dart';
import 'package:alloop_blue/src/models/factory/factory_burn_request.dart';
import 'package:alloop_blue/src/models/factory/factory_charge_request.dart';
import 'package:alloop_blue/src/models/factory/factory_command_result.dart';
import 'package:alloop_blue/src/models/factory/factory_gyro_reqeust.dart';
import 'package:alloop_blue/src/models/factory/factory_led_request.dart';
import 'package:alloop_blue/src/models/factory/factory_ppg_request.dart';
import 'package:alloop_blue/src/models/factory/factory_quaternion_reqeust.dart';
import 'package:alloop_blue/src/models/factory/factory_status_requst.dart';
import 'package:alloop_blue/src/models/factory/factory_temperature_response.dart';
import 'package:alloop_blue/src/models/factory/factory_verify_request.dart';

/// 工厂测试管理器
///
/// 覆盖工厂模式全部指令（0x20-0x29、0x2A、0x2B、0x2D、0x2E），包含：
/// - 模式/状态控制：退出工厂、船运模式、设备状态设置
/// - 传感器/硬件测试：PPG、ACC、LED、Gyro、四元数
/// - 电源/环境：电量、充放电、温度
/// - 烧录/校验：SN/MAC/尺寸/颜色/硬件版本
/// - 载波：蓝牙载波
///
/// 所有工厂模式指令均 **不包含 BCC 校验**。
class FactoryTestManager extends BaseBusinessManager {
  FactoryTestManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'FactoryTestManager');

  // ==================== 模式与状态 ====================

  /// 退出工厂模式 (0x20 → 0xA0)
  Future<FactoryCommandResult> exitFactoryMode(String deviceId) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.exitFactoryMode,
      expectedResponse: FactoryTestCommands.exitFactoryModeResponse,
      content: const [0x01],
    );
  }

  /// 进入船运/休眠模式 (0x21 → 0xA1)
  Future<FactoryCommandResult> enterShippingMode(String deviceId) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.enterShippingMode,
      expectedResponse: FactoryTestCommands.enterShippingModeResponse,
      content: const [0x01],
    );
  }

  /// 设置设备状态
  Future<FactoryCommandResult> setDeviceStatus(
    String deviceId,
    FactoryStatusRequest request,
  ) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.deviceStatusSet,
      expectedResponse: FactoryTestCommands.deviceStatusSetResponse,
      content: [request.cmd],
    );
  }

  // ==================== 传感器与硬件测试 ====================

  /// PPG 测试
  Future<FactoryCommandResult> testPpg(
    String deviceId,
    FactoryPpgRequest request,
  ) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.ppgTest,
      expectedResponse: FactoryTestCommands.ppgTestResponse,
      content: [request.cmd],
    );
  }

  /// 加速度传测试
  Future<FactoryCommandResult> testAcc(
    String deviceId,
    FactoryAccRequest request, {
    List<int>? factor,
  }) {
    final content = <int>[request.cmd];
    if (request == FactoryAccRequest.calibrate) {
      if (factor == null || factor.length != 3) {
        throw ArgumentError('ACC calibrationFactors must be 3 bytes (XYZ).');
      }
      for (final factor in factor) {
        if (factor < -128 || factor > 127) {
          throw ArgumentError('ACC calibration factor out of range: $factor');
        }
        content.add(factor & 0xFF);
      }
    }
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.accelerometerTest,
      expectedResponse: FactoryTestCommands.accelerometerTestResponse,
      content: content,
    );
  }

  /// 陀螺仪测试
  Future<FactoryCommandResult> testGyro(
    String deviceId,
    FactoryGyroRequest request,
  ) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.gyroscopeTest,
      expectedResponse: FactoryTestCommands.gyroscopeTestResponse,
      content: [request.cmd],
    );
  }

  /// 四元数测试
  Future<FactoryCommandResult> testQuaternion(
    String deviceId,
    FactoryQuaternionRequest request,
  ) {
    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.quaternionTest,
      expectedResponse: FactoryTestCommands.quaternionTestResponse,
      content: [request.cmd],
    );
  }

  /// LED 测试 (0x24 → 0xA4)
  ///
  /// 使用实体类进行类型安全的LED控制
  Future<FactoryCommandResult> testLed(
    String deviceId,
    FactoryLedRequest request,
  ) {
    final cmdByte = request.toCommandByte();
    log('LED Test: ${request.toString()}');

    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.ledTest,
      expectedResponse: FactoryTestCommands.ledTestResponse,
      content: [cmdByte],
    );
  }

  // ==================== 电源与环境 ====================

  /// 执行电量测试 (0x26 → 0xA6)
  ///
  /// 使用实体类进行类型安全的电量测试请求
  ///
  /// [request]: 电量测试请求实体类，如果为 null 则默认查询电量信息
  /// - 使用 `FactoryBatteryRequest.getBatteryInfo()` 获取电量信息（安全）
  /// - 使用 `FactoryBatteryRequest.adcCalibration()` 进行ADC校准（⚠️ 危险）
  /// - 使用 `FactoryBatteryRequest.setChargingCurrent(level)` 设置充电电流（⚠️ 危险）
  ///
  /// 使用示例：
  /// ```dart
  /// // 安全查询电量信息
  /// final batteryInfo = await testBattery(deviceId);
  ///
  /// // 使用默认请求获取电量信息
  /// final batteryInfo = await testBattery(deviceId, FactoryBatteryRequest.getBatteryInfo());
  ///
  /// // 危险操作：ADC校准
  /// final calibrationResult = await testBattery(deviceId, FactoryBatteryRequest.adcCalibration());
  ///
  /// // 危险操作：设置充电电流为22mA (Level 0, 默认)
  /// final currentResult = await testBattery(deviceId, FactoryBatteryRequest.setChargingCurrent(FactoryChargingCurrentLevel.level0));
  /// ```
  Future<BatteryTestResponse> testBattery(
    String deviceId, [
    FactoryBatteryRequest? request,
  ]) async {
    // 使用默认请求（获取电量信息）如果未提供
    final batteryRequest = request ?? FactoryBatteryRequest.getInfo();

    try {
      final response = await sendCommand(
        deviceId,
        FactoryTestCommands.batteryTest,
        content: batteryRequest.toBytes(),
        expectedResponseType: FactoryTestCommands.batteryTestResponse,
      );

      final batteryTest = BatteryTestResponse.fromBytes(response.content);

      log('Battery test completed: $batteryTest, request: $batteryRequest');
      return batteryTest;
    } catch (e) {
      // 记录操作失败
      log('Battery test failed: $e, request: $batteryRequest');
      rethrow;
    }
  }

  /// 充放电测试 (0x2B → 0xAB)
  ///
  /// 使用实体类进行类型安全的充放电测试请求
  ///
  /// [request]: 充放电测试请求实体类
  /// - 使用 `FactoryChargeRequest.forceStopCharging()` 强制结束充电
  /// - 使用 `FactoryChargeRequest.forceStartCharging()` 强制启动充电
  /// - 使用 `FactoryChargeRequest.chargeToVoltage(voltage)` 充电至指定电压
  /// - 使用 `FactoryChargeRequest.dischargeToVoltage(voltage)` 放电至指定电压
  /// - 使用 `FactoryChargeRequest.endChargeDischarge()` 结束充放电
  ///
  /// 使用示例：
  /// ```dart
  /// // 强制启动充电
  /// final result = await testCharge(deviceId, FactoryChargeRequest.forceStartCharging());
  ///
  /// // 充电至4.0V
  /// final result = await testCharge(deviceId, FactoryChargeRequest.chargeToVoltage(4000));
  ///
  /// // 放电至3.2V
  /// final result = await testCharge(deviceId, FactoryChargeRequest.dischargeToVoltage(3200));
  ///
  /// // 结束充放电
  /// final result = await testCharge(deviceId, FactoryChargeRequest.endChargeDischarge());
  /// ```
  Future<FactoryCommandResult> testCharge(
    String deviceId,
    FactoryChargeRequest request,
  ) {
    log('Charge/discharge test: $request');

    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.chargeDischargeTest,
      expectedResponse: FactoryTestCommands.chargeDischargeTestResponse,
      content: request.toBytes(),
    );
  }

  /// 温度测试查询 (0x29 → 0xA9)
  Future<FactoryTemperatureResponse> queryTemperature(String deviceId) async {
    final response = await sendCommand(
      deviceId,
      FactoryTestCommands.temperatureTest,
      content: const [0x00],
      expectedResponseType: FactoryTestCommands.temperatureTestResponse,
    );
    return FactoryTemperatureResponse.fromBytes(response.content);
  }

  // ==================== 烧录与校验 ====================

  /// 烧录指令 (0x27 → 0xA7)
  ///
  /// 使用实体类进行类型安全的烧录请求
  ///
  /// [request]: 烧录请求实体类
  /// - 使用 `FactoryBurnRequest.sn(snCode)` 烧录SN码
  /// - 使用 `FactoryBurnRequest.mac(macAddress)` 烧录MAC地址（支持 "AA:BB:CC:DD:EE:FF" 格式）
  /// - 使用 `FactoryBurnRequest.size(sizeCode)` 烧录尺寸码
  /// - 使用 `FactoryBurnRequest.color(colorCode)` 烧录颜色码
  /// - 使用 `FactoryBurnRequest.hardwareVersion(version)` 烧录硬件版本号
  ///
  /// ⚠️ 危险：错误的烧录可能导致设备无法正常工作
  ///
  /// 使用示例：
  /// ```dart
  /// // 烧录SN码
  /// final result = await testBurn(deviceId, FactoryBurnRequest.sn('SN123456789'));
  ///
  /// // 烧录MAC地址
  /// final result = await testBurn(deviceId, FactoryBurnRequest.mac('AA:BB:CC:DD:EE:FF'));
  ///
  /// // 烧录尺寸码
  /// final result = await testBurn(deviceId, FactoryBurnRequest.size('L'));
  ///
  /// // 烧录颜色码
  /// final result = await testBurn(deviceId, FactoryBurnRequest.color('BLACK'));
  ///
  /// // 烧录硬件版本号
  /// final result = await testBurn(deviceId, FactoryBurnRequest.hardwareVersion('V1.0.0'));
  /// ```
  Future<FactoryCommandResult> testBurn(
    String deviceId,
    FactoryBurnRequest request,
  ) {
    log('Burn code test: $request');

    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.burnCode,
      expectedResponse: FactoryTestCommands.burnCodeResponse,
      content: request.toBytes(),
    );
  }

  /// 验证指令 (0x28 → 0xA8)
  Future<FactoryCommandResult> testVerify(
    String deviceId,
    FactoryVerifyRequest request,
  ) {
    log('Verify code test: $request');

    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.verifyCode,
      expectedResponse: FactoryTestCommands.verifyCodeResponse,
      content: [request.cmd],
    );
  }

  // ==================== 载波 ====================

  /// 蓝牙载波测试 (0x2A → 0xAA)
  ///
  /// 使用实体类进行类型安全的蓝牙载波测试请求
  ///
  /// [request]: 蓝牙载波测试请求实体类
  /// - 使用 `FactoryBluetoothCarrierRequest(channel: 37, stayTime: 10)` 测试广告通道37
  /// - 使用 `FactoryBluetoothCarrierRequest.advertisingChannel(channel, stayTime)` 测试广告通道
  /// - 使用 `FactoryBluetoothCarrierRequest.dataChannel(channel, stayTime)` 测试数据通道
  /// - 使用 `FactoryBluetoothCarrierRequest.quickTest(channel)` 快速测试（5秒）
  ///
  /// 通道说明：
  /// - 广告通道：37(2402MHz), 38(2426MHz), 39(2480MHz) - 影响设备发现
  /// - 数据通道：0-36 (2402-2476MHz) - 用于数据传输
  ///
  /// 使用示例：
  /// ```dart
  /// // 测试标准广告通道37，10秒
  /// final result = await testBluetoothCarrier(deviceId, const FactoryBluetoothCarrierRequest.standardAdChannel37());
  ///
  /// // 测试数据通道12，15秒
  /// final result = await testBluetoothCarrier(deviceId, FactoryBluetoothCarrierRequest.dataChannel(12, 15));
  ///
  /// // 快速测试所有广告通道
  /// for (final channel in [37, 38, 39]) {
  ///   final result = await testBluetoothCarrier(deviceId, FactoryBluetoothCarrierRequest.quickTest(channel));
  /// }
  /// ```
  Future<FactoryCommandResult> testBluetoothCarrier(
    String deviceId,
    FactoryBluetoothCarrierRequest request,
  ) {
    log('Bluetooth carrier test: $request');

    return _sendSimpleCommand(
      deviceId,
      FactoryTestCommands.bluetoothCarrierTest,
      expectedResponse: FactoryTestCommands.bluetoothCarrierTestResponse,
      content: request.toBytes(),
    );
  }

  // ==================== 内部辅助 ====================

  Future<FactoryCommandResult> _sendSimpleCommand(
    String deviceId,
    int commandType, {
    required int expectedResponse,
    List<int> content = const [0x00],
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final response = await sendCommand(
      deviceId,
      commandType,
      content: content,
      timeout: timeout,
      expectedResponseType: expectedResponse,
    );
    return FactoryCommandResult.fromBytes(response.content);
  }

  // ==================== 资源释放 ====================

  @override
  void dispose() {
    log('Disposing FactoryTestManager');
    super.dispose();
  }
}
