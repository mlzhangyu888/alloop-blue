/// 工厂指令通用结果
///
/// 仅包含状态码与原始数据，供简单状态类指令复用。
class FactoryCommandResult {
  /// 响应状态码，0x00 表示成功
  final int status;

  /// 原始响应数据
  final List<int> rawData;

  const FactoryCommandResult({
    required this.status,
    required this.rawData,
  });

  /// 是否成功（status == 0x00）
  bool get isSuccess => status == 0x00;

  /// 从响应字节构建
  factory FactoryCommandResult.fromBytes(List<int> bytes) {
    final statusByte = bytes.isEmpty ? 0xFF : bytes[0];
    return FactoryCommandResult(
      status: statusByte,
      rawData: List<int>.from(bytes),
    );
  }

  @override
  String toString() {
    return 'FactoryCommandResult(status: 0x${status.toRadixString(16)}, '
        'isSuccess: $isSuccess, len: ${rawData.length})';
  }
}
