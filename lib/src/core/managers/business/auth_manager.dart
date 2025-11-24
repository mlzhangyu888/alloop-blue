import 'dart:typed_data';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/protocol/packet.dart';
import 'package:pointycastle/digests/sm3.dart';

/// 授权管理器
///
/// 管理设备会话生命周期，包括：
/// - 设备授权（建立会话）
/// - 设备绑定（关联用户）
/// - 工作模式设置（会话配置）
///
/// 这是业务层组件，依赖协议层
class AuthManager {
  final AlloopProtocolHandler _protocolHandler;

  /// 设备授权状态 (deviceId -> isAuthorized)
  final Map<String, bool> _authStatus = {};

  AuthManager(this._protocolHandler);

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
  /// 设备响应：[0x00, KS]
  /// - 0x00: 结果码（成功）
  /// - KS: 随机密钥（1 字节）
  Future<int> _requestRandomKey(String deviceId) async {
    // 构建请求数据包
    final packet = AlloopPacket(
      type: AlloopCommand.authorization,
      content: [0x00], // Step 0
    );

    // 发送并等待响应
    final response = await _protocolHandler.sendCommand(
      deviceId,
      packet,
      timeout: const Duration(seconds: 5),
    );

    // 验证响应
    if (!response.isSuccess) {
      throw AlloopAuthException(
        'Failed to request random key: result code = 0x${response.resultCode?.toRadixString(16)}',
      );
    }

    if (response.data.isEmpty) {
      throw AlloopAuthException('Invalid response: KS not found');
    }

    // 返回随机密钥 KS
    return response.data[0];
  }

  /// Step 1: 发送 HashedId3 验证
  ///
  /// 根据协议 7.1 节，计算 HashedId3 并发送验证请求：
  /// 1. 计算公钥 = MAC[3] ^ MAC[4] ^ MAC[5]
  /// 2. 计算 HashedId3 = SM3([publicKey, ks]) 的最后 3 字节
  /// 3. 发送 Content = [0x01, HashedId3[0], HashedId3[1], HashedId3[2]]
  ///
  /// 设备响应：完整的设备状态信息
  Future<AuthResponse> _sendHashedId3(
    String deviceId,
    String macAddress,
    int ks,
  ) async {
    // 1. 计算公钥（MAC 地址后 3 字节的异或和，1 字节）
    final publicKey = _calculatePublicKey(macAddress);

    // 2. 计算 HashedId3
    final hashedId3 = _calculateHashedId3(publicKey, ks);

    // 3. 构建请求数据包
    final packet = AlloopPacket(
      type: AlloopCommand.authorization,
      content: [0x01, ...hashedId3], // Step 1 + HashedId3(3 bytes)
    );

    // 4. 发送并等待响应
    final response = await _protocolHandler.sendCommand(
      deviceId,
      packet,
      timeout: const Duration(seconds: 5),
    );

    // 5. 解析授权响应（包含完整设备状态）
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

  /// 绑定设备
  ///
  /// 根据协议规范，设备连接并授权后，如果设备状态为"待绑定"，
  /// 需要发送绑定请求上传用户信息。
  ///
  /// [deviceId] 设备 ID
  /// [userId] 用户 ID（通常是服务器分配的用户标识）
  /// [gender] 性别：1=男, 2=女, 3=其他
  /// [age] 年龄
  /// [weight] 体重（kg），会自动乘以 10 发送
  /// [height] 身高（cm）
  ///
  /// 返回绑定结果：true 成功，false 失败
  Future<bool> bindDevice(
    String deviceId, {
    required int userId,
    required int gender,
    required int age,
    required double weight,
    required int height,
  }) async {
    try {
      // 构建绑定数据
      // userId: 4字节
      final userIdBytes = _intToBytes(userId, 4);

      // weight: 2字节 (weight * 10)
      final weightValue = (weight * 10).toInt().clamp(0, 65535);
      final weightBytes = _intToBytes(weightValue, 2);

      // 构建请求数据包
      final packet = AlloopPacket(
        type: AlloopCommand.binding,
        content: [
          ...userIdBytes, // userId (4 bytes)
          gender.clamp(1, 3), // sex (1 byte)
          age.clamp(0, 255), // age (1 byte)
          ...weightBytes, // weight (2 bytes)
          height.clamp(0, 255), // height (1 byte)
        ],
      );

      // 发送绑定请求
      final response = await _protocolHandler.sendCommand(
        deviceId,
        packet,
        timeout: const Duration(seconds: 5),
      );

      // 检查响应结果
      return response.isSuccess;
    } catch (e) {
      throw AlloopAuthException('Failed to bind device: $e', e);
    }
  }

  /// 整数转字节数组（大端序）
  List<int> _intToBytes(int value, int length) {
    final bytes = <int>[];
    for (int i = length - 1; i >= 0; i--) {
      bytes.add((value >> (i * 8)) & 0xFF);
    }
    return bytes;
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

      // 构建请求数据包
      final packet = AlloopPacket(
        type: AlloopCommand.workModeSet,
        content: content,
      );

      // 发送请求
      final response = await _protocolHandler.sendCommand(
        deviceId,
        packet,
        timeout: const Duration(seconds: 5),
      );

      // 解析响应
      return WorkModeResponse.fromBytes(response.content);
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
  }

  /// 清除所有授权状态
  void clearAllAuthStatus() {
    _authStatus.clear();
  }

  // ==================== 资源释放 ====================

  void dispose() {
    _authStatus.clear();
  }
}
