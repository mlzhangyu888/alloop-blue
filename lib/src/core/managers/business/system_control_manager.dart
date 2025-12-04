import '../../constants/alloop_commands.dart';
import '../../protocol/alloop_protocol_handler.dart';
import 'base/base_business_manager.dart';

/// 系统控制管理器
///
/// 提供远程控制 Alloop 设备系统级操作的能力，包括：
/// - 重启设备
/// - 恢复出厂设置
/// - 进入飞行模式
///
/// ## 协议规范
///
/// 所有系统控制指令使用 Alloop 协议指令 0x08/0x88：
/// - 指令 ID: 0x08（下行）
/// - 响应 ID: 0x88（上行）
/// - Control 字段定义不同的控制类型：
///   - `0x02`: 重启设备
///   - `0x03`: 恢复出厂设置
///   - `0x04`: 进入飞行模式
///
/// ## 使用示例
///
/// ```dart
/// final manager = SystemControlManager(protocolHandler);
///
/// // 重启设备
/// await manager.rebootDevice(deviceId);
///
/// // 恢复出厂设置
/// await manager.factoryReset(deviceId);
///
/// // 进入飞行模式
/// await manager.enterFlightMode(deviceId);
/// ```
///
/// ## 错误处理
///
/// 所有方法可能抛出以下异常：
/// - [BleConnectionException] - 设备未连接
/// - [AlloopProtocolException] - 协议超时或响应异常
/// - [BleAdapterDisabledException] - 蓝牙未开启
///
/// ## 协议参考
///
/// - 系统控制指令：Alloop 蓝牙协议02 § 7.8（指令 0x08/0x88）
class SystemControlManager extends BaseBusinessManager {
  /// 构造函数：初始化系统控制管理器
  ///
  /// [protocolHandler] 协议处理器实例
  SystemControlManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'SystemControlManager');

  // ==================== 系统控制 ====================

  /// 重启设备
  ///
  /// 远程触发设备重启以恢复设备状态。设备收到指令后会立即执行重启。
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.8（指令 0x08/0x88，Control=0x02）
  ///
  /// **重要提示**:
  /// - ⚠️ 蓝牙连接会立即断开
  /// - ⚠️ 重启后需要重新扫描、连接和授权设备
  /// - ✅ 用户数据和配置不会丢失
  ///
  /// **使用场景**:
  /// - 设备卡死或状态异常
  /// - 刷新设备状态
  /// - 测试开发
  ///
  /// **参数**:
  /// - [deviceId] 设备 ID
  ///
  /// **异常**:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  ///
  /// **示例**:
  /// ```dart
  /// try {
  ///   await systemControlManager.rebootDevice(deviceId);
  ///   print('设备重启指令已发送');
  /// } on BleConnectionException {
  ///   print('设备未连接，无法重启');
  /// } on AlloopProtocolException catch (e) {
  ///   print('重启指令失败: ${e.message}');
  /// }
  /// ```
  Future<void> rebootDevice(String deviceId) async {
    log('Rebooting device: $deviceId');

    // 发送系统控制指令，Control=0x02（重启设备）
    await sendCommand(
      deviceId,
      AlloopCommand.systemControl,
      content: [0x02],
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    log('Device reboot command sent successfully, connection will drop soon');
  }

  /// 恢复出厂设置
  ///
  /// 清除设备中的所有用户数据和配置，将设备恢复到出厂状态。
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.8（指令 0x08/0x88，Control=0x03）
  ///
  /// **重要提示**:
  /// - ⚠️ 所有用户数据将永久丢失：
  ///   - 用户信息（性别、年龄、体重、身高）
  ///   - 历史记录（测量、活动、运动）
  ///   - 参数配置（测量间隔、监测计划等）
  /// - ⚠️ 此操作不可逆
  /// - ⚠️ 建议先同步历史数据到云端
  /// - ⚠️ 恢复后需要重新绑定用户
  /// - ✅ 蓝牙连接保持，但授权状态失效
  ///
  /// **使用场景**:
  /// - 切换用户
  /// - 设备转让
  /// - 清除测试数据
  ///
  /// **参数**:
  /// - [deviceId] 设备 ID
  ///
  /// **异常**:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  ///
  /// **示例**:
  /// ```dart
  /// // 恢复出厂前同步数据
  /// await historyDataManager.syncAllData(deviceId);
  ///
  /// // 执行恢复出厂
  /// await systemControlManager.factoryReset(deviceId);
  ///
  /// // 重新授权并绑定用户
  /// final authResponse = await sessionManager.authorize(deviceId);
  /// if (authResponse.needBind) {
  ///   await sessionManager.bindUser(deviceId, request: BindingRequest(...));
  /// }
  /// ```
  Future<void> factoryReset(String deviceId) async {
    log('Factory resetting device: $deviceId');

    // 发送系统控制指令，Control=0x03（恢复出厂）
    await sendCommand(
      deviceId,
      AlloopCommand.systemControl,
      content: [0x03],
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    log('Factory reset command sent successfully, device data cleared');
  }

  /// 进入飞行模式
  ///
  /// 关闭设备的蓝牙和所有传感器，使设备进入超低功耗模式。
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.8（指令 0x08/0x88，Control=0x04）
  ///
  /// **重要提示**:
  /// - ⚠️ 蓝牙连接会立即断开
  /// - ⚠️ 设备需要物理操作才能唤醒：
  ///   - 方式1: 将设备放入充电仓
  ///   - 方式2: 连接 USB 充电线
  /// - ⚠️ 飞行模式下无法通过蓝牙唤醒
  ///
  /// **使用场景**:
  /// - 长途海运或空运设备
  /// - 长期存储设备
  /// - 测试功耗场景
  ///
  /// **参数**:
  /// - [deviceId] 设备 ID
  ///
  /// **异常**:
  /// - [BleConnectionException] 设备未连接
  /// - [AlloopProtocolException] 协议超时或响应异常
  ///
  /// **示例**:
  /// ```dart
  /// try {
  ///   // 停止测量并进入飞行模式
  ///   await measurementManager.stopMeasurement(deviceId);
  ///   await systemControlManager.enterFlightMode(deviceId);
  ///   print('设备已进入飞行模式，需要充电唤醒');
  /// } on BleConnectionException {
  ///   print('设备未连接，无法进入飞行模式');
  /// }
  /// ```
  Future<void> enterFlightMode(String deviceId) async {
    log('Entering flight mode: $deviceId');

    // 发送系统控制指令，Control=0x04（进入飞行模式）
    await sendCommand(
      deviceId,
      AlloopCommand.systemControl,
      content: [0x04],
      expectedResponseType: AlloopCommand.systemControlResponse,
    );

    log('Flight mode command sent successfully, device will power down soon');
  }

  // ==================== 资源释放 ====================

  /// 释放资源
  ///
  /// 清理系统控制管理器使用的资源。
  @override
  void dispose() {
    log('Disposing SystemControlManager');
    super.dispose();
  }
}
