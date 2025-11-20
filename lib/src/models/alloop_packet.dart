import 'package:alloop_blue/src/core/constants/alloop_commands.dart';

/// Alloop 协议数据包
///
/// 数据帧格式：Type(1byte) + Content + BCC(1byte)
///
/// 根据协议规范 4.1 节定义
class AlloopPacket {
  /// 命令类型 (Type)
  final int type;

  /// 内容数据 (Content)
  final List<int> content;

  const AlloopPacket({
    required this.type,
    required this.content,
  });

  /// 将数据包编码为字节数组
  ///
  /// 格式：[Type, Content..., BCC]
  List<int> toBytes() {
    final bytes = <int>[];
    bytes.add(type); // Type
    bytes.addAll(content); // Content
    bytes.add(_calculateBCC(bytes)); // BCC 校验
    return bytes;
  }

  /// 从字节数组解码数据包
  ///
  /// 返回 null 表示解码失败（BCC 校验失败或数据不完整）
  static AlloopPacket? fromBytes(List<int> bytes) {
    if (bytes.length < 2) {
      // 至少需要 Type + BCC
      return null;
    }

    final type = bytes[0];
    final bcc = bytes[bytes.length - 1];
    final content = bytes.sublist(1, bytes.length - 1);

    // 验证 BCC 校验
    final expectedBCC = _calculateBCC(bytes.sublist(0, bytes.length - 1));
    if (bcc != expectedBCC) {
      return null; // BCC 校验失败
    }

    return AlloopPacket(
      type: type,
      content: content,
    );
  }

  /// 计算 BCC 校验值
  ///
  /// BCC 算法：对所有字节进行异或运算
  static int _calculateBCC(List<int> data) {
    int bcc = 0;
    for (final byte in data) {
      bcc ^= byte;
    }
    return bcc;
  }

  /// 验证 BCC 校验
  static bool verifyBCC(List<int> bytes) {
    if (bytes.length < 2) {
      return false;
    }

    final bcc = bytes[bytes.length - 1];
    final expectedBCC = _calculateBCC(bytes.sublist(0, bytes.length - 1));
    return bcc == expectedBCC;
  }

  @override
  String toString() {
    final commandName = AlloopCommand.getCommandName(type);
    return 'AlloopPacket(type: 0x${type.toRadixString(16)} ($commandName), content: ${content.length} bytes)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AlloopPacket) return false;

    if (type != other.type) return false;
    if (content.length != other.content.length) return false;

    for (int i = 0; i < content.length; i++) {
      if (content[i] != other.content[i]) return false;
    }

    return true;
  }

  @override
  int get hashCode => Object.hash(type, Object.hashAll(content));
}
