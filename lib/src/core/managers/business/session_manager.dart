import 'dart:typed_data';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:pointycastle/digests/sm3.dart';

/// 会话（授权）管理器
///
/// 管理设备会话生命周期，包括：
/// - 设备授权（建立会话）
/// - 设备绑定（关联用户）
/// - 工作模式设置（会话配置）
///
/// ## 架构说明
///
/// - 继承 [BaseBusinessManager] 获得通用命令发送能力
/// - 复用基类的响应验证、异常处理、日志记录
///
/// ## 授权流程
///
/// 根据协议 7.1 节，授权流程分为两步：
/// - Step 0: APP 请求随机密钥 KS
/// - Step 1: APP 发送 HashedId3 验证身份
///
/// 授权成功后，设备会一次性返回完整的设备状态信息。
class SessionManager extends BaseBusinessManager {
  /// 设备授权状态 (deviceId -> isAuthorized)
  final Map<String, bool> _authStatus = {};

  SessionManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'SessionManager');

  // ==================== 授权流程 ====================

  /// 授权设备
  ///
  /// [deviceId] 设备 ID
  /// [macAddress] 设备 MAC 地址（用于计算授权密钥）
  ///
  /// 根据协议 7.1 节，授权流程分为两步：
  /// - Step 0: APP 请求随机密钥 KS
  /// - Step 1: APP 发送 HashedId3 验证身份
  ///
  /// 授权成功后，设备会一次性返回完整的设备状态信息
  ///
  /// 返回 [AuthResponse] 包含完整设备信息
  ///
  /// 抛出异常：
  /// - [AlloopAuthException] 授权失败
  Future<AuthResponse> authorize(String deviceId, String macAddress) async {
    try {
      // Step 0: 请求随机密钥 KS
      final ks = await _requestRandomKey(deviceId);

      // Step 1: 发送 HashedId3 验证
      final authResponse = await _sendHashedId3(deviceId, macAddress, ks);

      // 检查授权结果
      if (!authResponse.isSuccess) {
        throw AlloopAuthException(
          'Authorization failed: result code = 0x${authResponse.result.toRadixString(16)}',
        );
      }

      // 标记为已授权
      _authStatus[deviceId] = true;

      log('Device authorized successfully: $deviceId');

      return authResponse;
    } on AlloopAuthException {
      _authStatus[deviceId] = false;
      rethrow;
    } catch (e) {
      _authStatus[deviceId] = false;
      throw AlloopAuthException('Authorization error: $e', e);
    }
  }

  /// Step 0: 请求随机密钥 KS
  ///
  /// 发送授权请求指令，Content = [0x00]
  ///
  /// 设备响应：[0x81, 0x00, KS]
  /// - 0x81: 响应类型
  /// - 0x00: Step 0 标志
  /// - KS: 随机密钥（1 字节）
  ///
  /// 返回随机密钥 KS（1 字节）
  Future<int> _requestRandomKey(String deviceId) async {
    final response = await sendCommand(
      deviceId,
      AlloopCommand.authorization,
      content: [0x00], // Step 0
      expectedResponseType: AlloopCommand.authorizationResponse,
    );

    // 验证响应内容
    if (response.content.length < 2) {
      throw AlloopAuthException('Invalid response: KS not found');
    }

    // 验证 Step 标志
    if (response.content[0] != 0x00) {
      throw AlloopAuthException(
        'Invalid response: expected Step 0, got 0x${response.content[0].toRadixString(16)}',
      );
    }

    // 返回随机密钥 KS
    final ks = response.content[1];
    log('Random key received: KS = 0x${ks.toRadixString(16)}');

    return ks;
  }

  /// Step 1: 发送 HashedId3 验证
  ///
  /// 根据协议 7.1 节，计算 HashedId3 并发送验证请求：
  /// 1. 计算公钥 = MAC[3] ^ MAC[4] ^ MAC[5]
  /// 2. 计算 HashedId3 = SM3([publicKey, ks]) 的最后 3 字节
  /// 3. 发送 Content = [0x01, HashedId3[0], HashedId3[1], HashedId3[2]]
  ///
  /// 设备响应：完整的设备状态信息
  ///
  /// 返回 [AuthResponse] 授权响应，包含完整设备信息
  Future<AuthResponse> _sendHashedId3(
    String deviceId,
    String macAddress,
    int ks,
  ) async {
    // 1. 计算公钥（MAC 地址后 3 字节的异或和，1 字节）
    final publicKey = _calculatePublicKey(macAddress);

    // 2. 计算 HashedId3
    final hashedId3 = _calculateHashedId3(publicKey, ks);

    log(
      'Sending HashedId3: publicKey=0x${publicKey.toRadixString(16)}, '
      'hashedId3=[${hashedId3.map((b) => '0x${b.toRadixString(16)}').join(', ')}]',
    );

    // 3. 使用基类的 sendCommand 方法
    final response = await sendCommand(
      deviceId,
      AlloopCommand.authorization,
      content: [0x01, ...hashedId3], // Step 1 + HashedId3(3 bytes)
      expectedResponseType: AlloopCommand.authorizationResponse,
    );

    // 4. 解析授权响应（包含完整设备状态）
    return AuthResponse.fromBytes(response.content);
  }

  // ==================== 密钥计算 ====================

  /// 计算公钥（Public Key）
  ///
  /// 根据协议规范，公钥 = MAC 地址后 3 字节的异或和（1 字节）
  ///
  /// 例如：MAC 地址 = AA:BB:CC:DD:EE:FF
  /// 公钥 = 0xDD ^ 0xEE ^ 0xFF
  ///
  /// [macAddress] MAC 地址字符串，格式：AA:BB:CC:DD:EE:FF 或 AABBCCDDEEFF
  ///
  /// 返回公钥（1 字节）
  int _calculatePublicKey(String macAddress) {
    try {
      // 解析 MAC 地址为字节数组
      final macBytes = ByteUtils.parseMacAddress(macAddress);

      if (macBytes.length != 6) {
        throw ArgumentError('Invalid MAC address format: $macAddress');
      }

      // 公钥 = MAC 地址后 3 字节的异或和
      // MAC[3] ^ MAC[4] ^ MAC[5]
      final publicKey = macBytes[3] ^ macBytes[4] ^ macBytes[5];

      return publicKey;
    } catch (e) {
      if (e is AlloopAuthException) rethrow;
      throw AlloopAuthException('Failed to calculate public key: $e', e);
    }
  }

  /// 计算 HashedId3
  ///
  /// 根据协议规范（参考 Alloop 蓝牙协议 7.1 节）：
  /// 1. 输入 = [publicKey, ks]（2 字节）
  /// 2. 使用 SM3 哈希算法计算
  /// 3. 取哈希结果的最后 3 字节
  ///
  /// [publicKey] 公钥（1 字节，MAC 后 3 字节的异或和）
  /// [ks] 随机密钥（1 字节，设备返回）
  ///
  /// 返回 HashedId3（3 字节）
  List<int> _calculateHashedId3(int publicKey, int ks) {
    try {
      // 1. 准备 SM3 输入数据：[publicKey, ks]（2 字节）
      final input = Uint8List.fromList([publicKey, ks]);

      // 2. 使用 SM3 算法计算哈希
      final sm3 = SM3Digest();
      final output = Uint8List(sm3.digestSize); // 32 bytes

      sm3.update(input, 0, input.length);
      sm3.doFinal(output, 0);

      // 3. 取哈希结果的最后 3 字节：[hash[29], hash[30], hash[31]]
      return [output[29], output[30], output[31]];
    } catch (e) {
      throw AlloopAuthException('Failed to calculate HashedId3: $e', e);
    }
  }

  // ==================== 设备绑定 ====================

  /// 绑定用户信息到设备（协议层 0x03）
  ///
  /// ⚠️ 注意区分:
  /// - **蓝牙配对 (createBond)**: 系统级加密连接，永久保存
  /// - **用户绑定 (bindUser)**: 应用级用户信息绑定（此方法）
  ///
  /// 根据协议 § 7.3，设备连接并授权后，如果设备状态为"待绑定"，
  /// 需要发送绑定请求上传用户信息到设备固件。
  ///
  /// 用户信息包括：
  /// - UserID: 用户ID或账号ID
  /// - Gender: 性别（男/女/其他）
  /// - Age: 年龄
  /// - Weight: 体重（单位 kg）
  /// - Height: 身高（单位 cm）
  ///
  /// [deviceId] 设备 ID
  /// [request] 用户信息绑定请求参数
  ///
  /// 返回绑定结果：true 成功，false 失败
  ///
  /// 抛出异常：
  /// - [AlloopAuthException] 绑定失败
  Future<bool> bindUser(
    String deviceId, {
    required BindingRequest request,
  }) async {
    try {
      // 参数验证
      if (!request.validate()) {
        throw AlloopAuthException('Invalid user binding parameters: $request');
      }

      // 构建请求内容
      final content = request.build();

      // 使用基类的 sendCommand 方法
      final response = await sendCommand(
        deviceId,
        AlloopCommand.userBinding,
        content: content,
        expectedResponseType: AlloopCommand.userBindingResponse,
      );

      // 检查响应结果
      final success =
          response.content.isNotEmpty && response.content[0] == 0x00;

      if (success) {
        log('User bound successfully: $deviceId');
      } else {
        log('User binding failed: $deviceId, status=${response.content[0]}');
      }

      return success;
    } catch (e) {
      throw AlloopAuthException('Failed to bind user: $e', e);
    }
  }

  // ==================== 工作模式设置 ====================

  /// 设置工作模式
  ///
  /// 根据协议 7.2 节，授权成功后应设置工作模式以同步时间
  ///
  /// [deviceId] 设备 ID
  /// [mode] 工作模式，默认正常模式
  /// [heartbeatInterval] 心跳间隔（单位 30 秒），0 表示无心跳
  ///
  /// 返回工作模式设置响应
  ///
  /// 抛出异常：
  /// - [AlloopAuthException] 设置失败
  Future<WorkModeResponse> setWorkMode(
    String deviceId, {
    WorkMode mode = WorkMode.normal,
    int heartbeatInterval = 0,
  }) async {
    try {
      // 构建请求内容
      final content = WorkModeRequest.build(
        mode: mode,
        heartbeatInterval: heartbeatInterval,
      );

      final response = await sendCommand(
        deviceId,
        AlloopCommand.workModeSet,
        content: content,
        expectedResponseType: AlloopCommand.workModeSetResponse,
      );

      // 解析响应
      final workModeResponse = WorkModeResponse.fromBytes(response.content);

      log('Work mode set successfully: mode=$mode, response=$workModeResponse');

      return workModeResponse;
    } catch (e) {
      throw AlloopAuthException('Failed to set work mode: $e', e);
    }
  }

  // ==================== 授权状态管理 ====================

  /// 检查设备是否已授权
  bool isAuthorized(String deviceId) {
    return _authStatus[deviceId] ?? false;
  }

  /// 清除设备授权状态
  ///
  /// 设备断开连接后，需要清除授权状态
  void clearAuthStatus(String deviceId) {
    _authStatus.remove(deviceId);
    log('Auth status cleared for device: $deviceId');
  }

  // ==================== 资源释放 ====================

  @override
  void dispose() {
    log('Disposing SessionManager');
    _authStatus.clear();
    super.dispose();
  }
}
