import '../../utils/byte_utils.dart';

/// 烧码类型枚举
enum FactoryBurnCmd {
  /// SN 码 (0x00)
  sn(0x00, 'SN码'),

  /// MAC 码 (0x01)
  mac(0x01, 'MAC码'),

  /// 尺寸码 (0x02)
  size(0x02, '尺寸码'),

  /// 颜色码 (0x03)
  color(0x03, '颜色码'),

  /// 硬件版本号 (0x04)
  hardwareVersion(0x04, '硬件版本号');

  const FactoryBurnCmd(this.cmd, this.description);

  final int cmd;
  final String description;
}

/// 工厂烧码请求实体类
///
/// 根据协议 Alloop蓝牙协议03 § 7.36（烧码指令 0x27）定义
class FactoryBurnRequest {
  /// 烧码类型
  final FactoryBurnCmd burnCmd;

  /// 烧码数据
  final List<int> code;

  /// 构造函数
  const FactoryBurnRequest({required this.burnCmd, required this.code})
    : assert(code.length <= 255, 'code 长度不能超过 255 字节');

  /// 创建SN码烧录请求
  FactoryBurnRequest.sn(String snCode)
    : burnCmd = FactoryBurnCmd.sn,
      code = snCode.codeUnits;

  /// 创建MAC码烧录请求
  FactoryBurnRequest.mac(String macAddress)
    : burnCmd = FactoryBurnCmd.mac,
      code = ByteUtils.parseMacAddress(macAddress);

  /// 创建尺寸码烧录请求
  FactoryBurnRequest.size(String sizeCode)
    : burnCmd = FactoryBurnCmd.size,
      code = sizeCode.codeUnits;

  /// 创建颜色码烧录请求
  FactoryBurnRequest.color(String colorCode)
    : burnCmd = FactoryBurnCmd.color,
      code = colorCode.codeUnits;

  /// 创建硬件版本号烧录请求
  FactoryBurnRequest.hardwareVersion(String version)
    : burnCmd = FactoryBurnCmd.hardwareVersion,
      code = version.codeUnits;

  /// 获取烧码类型的字节值
  int get cmd => burnCmd.cmd;

  /// 获取烧码数据长度
  int get codeLength => code.length;

  /// 获取烧码数据的十六进制字符串
  String get codeHexString {
    return code
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
  }

  /// 获取烧码数据的可读字符串
  String get codeReadableString {
    switch (burnCmd) {
      case FactoryBurnCmd.sn:
      case FactoryBurnCmd.size:
      case FactoryBurnCmd.color:
      case FactoryBurnCmd.hardwareVersion:
        return String.fromCharCodes(code);
      case FactoryBurnCmd.mac:
        return code
            .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
            .join(':');
    }
  }

  /// 获取烧码类型描述
  String get cmdDescription => burnCmd.description;

  /// 转换为字节列表
  /// 格式: [codeType, length, ...code]
  List<int> toBytes() {
    final bytes = <int>[];

    // 添加烧码类型
    bytes.add(cmd);

    // 添加数据长度
    bytes.add(codeLength);

    // 添加烧码数据
    bytes.addAll(code);

    return bytes;
  }

  @override
  String toString() {
    return 'FactoryBurnRequest{'
        'codeType: ${burnCmd.name} (0x${cmd.toRadixString(16).padLeft(2, '0')}), '
        'codeDescription: $cmdDescription, '
        'codeData: "$codeReadableString", '
        'codeHex: "$codeHexString", '
        'length: $codeLength'
        '}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FactoryBurnRequest &&
        other.burnCmd == burnCmd &&
        _listEquals(other.code, code);
  }

  @override
  int get hashCode => burnCmd.hashCode ^ code.hashCode;

  /// 比较两个列表是否相等
  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
