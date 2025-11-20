import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/alloop_packet.dart';
import 'package:alloop_blue/src/models/auth_response.dart';
import 'package:crypto/crypto.dart';

/// 授权管理器
///
/// 职责：
/// - 执行设备授权流程
/// - 计算公钥和 HashedId3
/// - 管理授权状态
class AuthManager {
  final AlloopProtocolHandler _protocolHandler;

  /// 设备授权状态 (deviceId -> isAuthorized)
  final Map<String, bool> _authStatus = {};

  AuthManager(this._protocolHandler);

  // ==================== 授权流程 ====================

  /// 授权设备
  ///
  /// [deviceId] 设备 ID
  /// [macAddress] 设备 MAC 地址（用于计算公钥）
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
  /// 计算 HashedId3 并发送验证请求
  ///
  /// Content = [0x01, HashedId3[0], HashedId3[1], HashedId3[2]]
  ///
  /// 设备响应：完整的设备状态信息（42 字节）
  Future<AuthResponse> _sendHashedId3(
    String deviceId,
    String macAddress,
    int ks,
  ) async {
    // 1. 计算公钥（MAC 地址后 3 字节）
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
  /// 公钥 = MAC 地址的后 3 字节
  ///
  /// 例如：MAC 地址 = AA:BB:CC:DD:EE:FF
  /// 公钥 = [0xDD, 0xEE, 0xFF]
  List<int> _calculatePublicKey(String macAddress) {
    try {
      // 移除分隔符，转换为字节数组
      final macBytes = macAddress
          .replaceAll(':', '')
          .replaceAll('-', '')
          .toUpperCase()
          .split('')
          .map((char) => char.codeUnitAt(0))
          .toList();

      // 将十六进制字符串转换为字节
      final bytes = <int>[];
      for (int i = 0; i < macBytes.length; i += 2) {
        final hexByte = String.fromCharCodes([macBytes[i], macBytes[i + 1]]);
        bytes.add(int.parse(hexByte, radix: 16));
      }

      if (bytes.length != 6) {
        throw ArgumentError('Invalid MAC address format: $macAddress');
      }

      // 返回后 3 字节
      return bytes.sublist(3, 6);
    } catch (e) {
      throw AlloopAuthException('Failed to calculate public key: $e', e);
    }
  }

  /// 计算 HashedId3
  ///
  /// HashedId3 = SM3(PublicKey XOR KS) 的前 3 字节
  ///
  /// 由于 Dart crypto 库不直接支持 SM3，这里暂时使用 SHA256 作为替代
  /// TODO: 实现或引入 SM3 哈希算法
  ///
  /// [publicKey] 公钥（3 字节）
  /// [ks] 随机密钥（1 字节）
  ///
  /// 返回 HashedId3（3 字节）
  List<int> _calculateHashedId3(List<int> publicKey, int ks) {
    try {
      // 1. 公钥异或 KS
      final xorResult = publicKey.map((byte) => byte ^ ks).toList();

      // 2. 计算 SM3 哈希（暂时使用 SHA256）
      // TODO: 替换为 SM3 算法
      final digest = sha256.convert(xorResult);

      // 3. 取前 3 字节
      return digest.bytes.sublist(0, 3);
    } catch (e) {
      throw AlloopAuthException('Failed to calculate HashedId3: $e', e);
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
