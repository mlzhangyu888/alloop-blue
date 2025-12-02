/// 字节处理工具类
///
/// 提供蓝牙协议中常用的字节操作方法：
/// - 整数与字节数组的相互转换
/// - 大端/小端序支持
/// - BCC 校验计算
/// - MAC 地址解析
/// - 温度值转换
/// - 位操作
class ByteUtils {
  ByteUtils._();

  // ==================== 整数转字节数组 ====================

  /// 整数转字节数组
  ///
  /// [value] 要转换的整数
  /// [length] 字节长度 (1, 2, 3, 4, 8)
  /// [isBigEndian] 是否大端序，默认 true（协议规定大端模式）
  static List<int> intToBytes(
    int value,
    int length, {
    bool isBigEndian = true,
  }) {
    final bytes = <int>[];
    for (int i = 0; i < length; i++) {
      bytes.add((value >> (i * 8)) & 0xFF);
    }
    return isBigEndian ? bytes.reversed.toList() : bytes;
  }

  // ==================== 字节数组转整数 ====================

  /// 字节数组转整数
  ///
  /// [bytes] 字节数组
  /// [isBigEndian] 是否大端序
  /// [unsigned] 是否无符号
  static int bytesToInt(
    List<int> bytes, {
    bool isBigEndian = true,
    bool unsigned = true,
  }) {
    return subBytesToInt(
      bytes,
      0,
      bytes.length,
      isBigEndian: isBigEndian,
      unsigned: unsigned,
    );
  }

  /// 从字节数组的指定位置读取整数
  ///
  /// [bytes] 字节数组
  /// [offset] 起始偏移
  /// [length] 读取长度
  /// [isBigEndian] 是否大端序
  /// [unsigned] 是否无符号
  static int subBytesToInt(
    List<int> bytes,
    int offset,
    int length, {
    bool isBigEndian = true,
    bool unsigned = true,
  }) {
    if (offset < 0 || length < 0 || offset + length > bytes.length) {
      return 0;
    }

    final subBytes = bytes.sublist(offset, offset + length);
    final data = isBigEndian ? subBytes : subBytes.reversed.toList();

    int result = 0;
    for (int i = 0; i < data.length; i++) {
      result = (result << 8) | (data[i] & 0xFF);
    }

    // 处理有符号数
    if (!unsigned && length > 0) {
      final signBit = 1 << (length * 8 - 1);
      if ((result & signBit) != 0) {
        result = result - (1 << (length * 8));
      }
    }

    return result;
  }

  /// 读取 1 字节整数
  static int getUint8(List<int> bytes, int offset) {
    if (offset >= bytes.length) return 0;
    return bytes[offset] & 0xFF;
  }

  /// 读取 2 字节整数
  static int getUint16(List<int> bytes, int offset, {bool isBigEndian = true}) {
    return subBytesToInt(bytes, offset, 2, isBigEndian: isBigEndian);
  }

  /// 读取 3 字节整数
  static int getUint24(List<int> bytes, int offset, {bool isBigEndian = true}) {
    return subBytesToInt(bytes, offset, 3, isBigEndian: isBigEndian);
  }

  /// 读取 4 字节整数
  static int getUint32(List<int> bytes, int offset, {bool isBigEndian = true}) {
    return subBytesToInt(bytes, offset, 4, isBigEndian: isBigEndian);
  }

  // ==================== BCC 校验 ====================

  /// 计算 BCC 异或校验码
  ///
  /// 对所有字节进行异或运算
  static int blockCheckCharacter(List<int> content) {
    int bcc = 0x00;
    for (final data in content) {
      bcc ^= data;
    }
    return bcc;
  }

  /// 验证 BCC 校验码
  ///
  /// [data] 完整数据（包含最后的 BCC 字节）
  /// 返回 true 表示校验通过
  static bool verifyBcc(List<int> data) {
    if (data.isEmpty) return false;
    final content = data.sublist(0, data.length - 1);
    final expectedBcc = data.last;
    return blockCheckCharacter(content) == expectedBcc;
  }

  // ==================== 温度转换 ====================

  /// 将原始温度值转换为摄氏度
  ///
  /// [value] 原始温度值（单位 0.1°C）
  /// 范围: -30°C ~ 70°C
  /// 无效值 0xFFFF 返回 null
  static double? rawToTemperature(int value) {
    if (value == 0xFFFF || value == 0x7FFF) return null;
    // 处理有符号数
    if (value > 0x7FFF) {
      value = value - 0x10000;
    }
    return value / 10.0;
  }

  /// 将摄氏度转换为原始温度值
  ///
  /// [celsius] 温度（°C）
  /// 返回原始值（单位 0.1°C）
  static int temperatureToRaw(double celsius) {
    return (celsius * 10).round();
  }

  // ==================== MAC 地址 ====================

  /// 检查是否为 iOS UUID 格式
  ///
  /// iOS 的 remoteId 格式为：xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx (36字符)
  /// Android 的 remoteId 就是 MAC 地址：XX:XX:XX:XX:XX:XX (17字符)
  static bool isIosUuidFormat(String deviceId) {
    return deviceId.length == 36 &&
        deviceId[8] == '-' &&
        deviceId[13] == '-' &&
        deviceId[18] == '-' &&
        deviceId[23] == '-';
  }

  /// 解析 MAC 地址字符串为字节数组
  ///
  /// 支持格式：
  /// - AA:BB:CC:DD:EE:FF
  /// - AA-BB-CC-DD-EE-FF
  /// - AABBCCDDEEFF
  static List<int> parseMacAddress(String macAddress) {
    final cleanMac = macAddress
        .replaceAll(':', '')
        .replaceAll('-', '')
        .toUpperCase();

    if (cleanMac.length != 12) {
      throw ArgumentError('Invalid MAC address format: $macAddress');
    }

    final bytes = <int>[];
    for (int i = 0; i < cleanMac.length; i += 2) {
      final hexByte = cleanMac.substring(i, i + 2);
      bytes.add(int.parse(hexByte, radix: 16));
    }

    return bytes;
  }

  /// 字节数组转 MAC 地址字符串
  ///
  /// [bytes] 6 字节的 MAC 地址
  /// [separator] 分隔符，默认 ':'
  static String bytesToMacAddress(List<int> bytes, {String separator = ':'}) {
    if (bytes.length != 6) {
      throw ArgumentError('MAC address must be 6 bytes');
    }
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(separator);
  }

  // ==================== 位操作 ====================

  /// 获取指定位的值
  ///
  /// [value] 原始值
  /// [bitIndex] 位索引（从 0 开始，低位到高位）
  /// 返回 0 或 1
  static int getBit(int? value, int bitIndex) {
    if (value == null || bitIndex < 0) return 0;
    return (value >> bitIndex) & 0x01;
  }

  /// 检查指定位是否为 1
  static bool isBitSet(int? value, int bitIndex) {
    return getBit(value, bitIndex) == 1;
  }

  /// 设置指定位为 1
  static int setBit(int value, int bitIndex) {
    return value | (1 << bitIndex);
  }

  /// 清除指定位（设为 0）
  static int clearBit(int value, int bitIndex) {
    return value & ~(1 << bitIndex);
  }

  // ==================== 十六进制转换 ====================

  /// 字节数组转十六进制字符串
  ///
  /// [bytes] 字节数组
  /// [separator] 分隔符，默认空格
  static String bytesToHex(List<int> bytes, {String separator = ' '}) {
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(separator);
  }

  /// 十六进制字符串转字节数组
  static List<int> hexToBytes(String hex) {
    final cleanHex = hex.replaceAll(' ', '').replaceAll(':', '');
    if (cleanHex.length % 2 != 0) {
      throw ArgumentError('Invalid hex string length');
    }

    final bytes = <int>[];
    for (int i = 0; i < cleanHex.length; i += 2) {
      bytes.add(int.parse(cleanHex.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }

  // ==================== 类型转换辅助 ====================

  static int toInt8(
    List<int> list, {
    int index = 0,
    bool unsigned = true,
    bool littleEndian = false,
  }) {
    return subBytesToInt(
      list,
      index,
      1,
      isBigEndian: !littleEndian,
      unsigned: unsigned,
    );
  }

  static int toInt16(
    List<int> list, {
    int index = 0,
    bool unsigned = true,
    bool littleEndian = false,
  }) {
    return subBytesToInt(
      list,
      index,
      2,
      isBigEndian: !littleEndian,
      unsigned: unsigned,
    );
  }

  static int toInt32(
    List<int> list, {
    int index = 0,
    bool unsigned = true,
    bool littleEndian = false,
  }) {
    return subBytesToInt(
      list,
      index,
      4,
      isBigEndian: !littleEndian,
      unsigned: unsigned,
    );
  }

  static int toInt64(
    List<int> list, {
    int index = 0,
    bool unsigned = true,
    bool littleEndian = false,
  }) {
    return subBytesToInt(
      list,
      index,
      8,
      isBigEndian: !littleEndian,
      unsigned: unsigned,
    );
  }

  // ==================== 浮点数转换 ====================

  /// 读取 4 字节单精度浮点数（小端序）
  ///
  /// 协议中 HRV 数据使用小端序浮点数
  static double bytesToFloat32LE(List<int> bytes, int offset) {
    if (offset + 4 > bytes.length) {
      throw RangeError('Insufficient bytes for Float32 at offset $offset');
    }

    // 小端序：低位在前
    final intValue = bytes[offset] |
        (bytes[offset + 1] << 8) |
        (bytes[offset + 2] << 16) |
        (bytes[offset + 3] << 24);

    // 将整数位模式转换为浮点数
    return _intBitsToFloat(intValue);
  }

  /// 读取 4 字节单精度浮点数（大端序）
  static double bytesToFloat32BE(List<int> bytes, int offset) {
    if (offset + 4 > bytes.length) {
      throw RangeError('Insufficient bytes for Float32 at offset $offset');
    }

    // 大端序：高位在前
    final intValue = (bytes[offset] << 24) |
        (bytes[offset + 1] << 16) |
        (bytes[offset + 2] << 8) |
        bytes[offset + 3];

    return _intBitsToFloat(intValue);
  }

  /// 将 32 位整数的位模式转换为单精度浮点数
  ///
  /// IEEE 754 单精度浮点数格式：
  /// - 符号位 (1 bit): bit 31
  /// - 指数 (8 bits): bits 30-23
  /// - 尾数 (23 bits): bits 22-0
  static double _intBitsToFloat(int bits) {
    // 提取符号、指数、尾数
    final sign = (bits >> 31) == 0 ? 1 : -1;
    final exponent = ((bits >> 23) & 0xFF);
    final mantissa = (bits & 0x7FFFFF);

    // 特殊值处理
    if (exponent == 0xFF) {
      if (mantissa == 0) {
        return sign * double.infinity; // 无穷大
      } else {
        return double.nan; // NaN
      }
    }

    // 零值
    if (exponent == 0 && mantissa == 0) {
      return sign * 0.0;
    }

    // 正常值和非正规值
    double result;
    if (exponent == 0) {
      // 非正规值
      result = mantissa * _pow2(-126 - 23);
    } else {
      // 正规值：隐含的 1 + 尾数
      final normalizedMantissa = mantissa | (1 << 23);
      result = normalizedMantissa * _pow2(exponent - 127 - 23);
    }

    return sign * result;
  }

  /// 计算 2 的幂次（避免使用 dart:math）
  static double _pow2(int exponent) {
    if (exponent >= 0) {
      return (1 << exponent).toDouble();
    } else {
      return 1.0 / (1 << -exponent);
    }
  }
}

/// [List] of [int] 扩展方法
extension ListIntExtension on List<int> {
  /// 转换为十六进制字符串列表
  String toHexString({String separator = ' '}) {
    return ByteUtils.bytesToHex(this, separator: separator);
  }

  /// 转换为 MAC 地址格式
  String toMacAddress({String separator = ':'}) {
    if (length != 6) return '';
    return ByteUtils.bytesToMacAddress(this, separator: separator);
  }

  /// 获取响应码（通常是第2个字节，位置1）
  int? get responseCode => length > 1 ? this[1] : null;
}
