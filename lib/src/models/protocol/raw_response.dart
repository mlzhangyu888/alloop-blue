import 'package:alloop_blue/src/models/protocol/packet.dart';

/// 协议层原始响应
///
/// 封装从设备接收到的原始响应数据，供协议层内部使用。
/// 具体的业务响应请使用 AuthResponse、DeviceStatus 等模型。
class RawResponse {
  /// 命令类型
  final int type;

  /// 响应内容（原始字节）
  final List<int> content;

  /// 接收时间戳
  final DateTime timestamp;

  const RawResponse({
    required this.type,
    required this.content,
    required this.timestamp,
  });

  /// 从数据包创建响应
  factory RawResponse.fromPacket(AlloopPacket packet) {
    return RawResponse(
      type: packet.type,
      content: packet.content,
      timestamp: DateTime.now(),
    );
  }

  /// 判断响应是否成功
  ///
  /// 某些指令的响应格式：[Result, ...]
  /// Result = 0x00 表示成功
  bool get isSuccess {
    if (content.isEmpty) {
      return false;
    }
    return content[0] == 0x00;
  }

  /// 获取响应结果码
  ///
  /// 返回第一个字节作为结果码，如果没有内容则返回 null
  int? get resultCode {
    if (content.isEmpty) {
      return null;
    }
    return content[0];
  }

  /// 获取响应数据（去除结果码）
  ///
  /// 对于格式为 [Result, Data...] 的响应，返回 Data 部分
  List<int> get data {
    if (content.length <= 1) {
      return [];
    }
    return content.sublist(1);
  }

  @override
  String toString() {
    return 'RawResponse('
        'type: 0x${type.toRadixString(16)}, '
        'contentLength: ${content.length}, '
        'isSuccess: $isSuccess, '
        'timestamp: $timestamp'
        ')';
  }
}
