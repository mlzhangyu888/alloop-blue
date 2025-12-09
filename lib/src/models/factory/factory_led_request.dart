/// LED 状态枚举
enum FactoryLedState {
  /// 关闭 (0x00)
  off(0x00),

  /// 常亮 (0x01)
  on(0x01);

  const FactoryLedState(this.value);

  final int value;
}

/// LED 测试请求实体类
///
/// 根据协议 Alloop蓝牙协议03 § 7.34（LED测试指令 0x24）定义
class FactoryLedRequest {
  /// LED 索引 (0-15)
  final int ledIndex;

  /// LED 状态
  final FactoryLedState state;

  /// 构造函数
  const FactoryLedRequest({required this.ledIndex, required this.state})
    : assert(ledIndex >= 0 && ledIndex <= 15, 'LED index must be 0-15');

  /// 从原始字节创建请求
  ///
  /// [cmdByte]: 命令字节，高4位为LED索引，低4位为LED状态
  factory FactoryLedRequest.fromByte(int cmdByte) {
    final ledIndex = (cmdByte >> 4) & 0x0F;
    final stateValue = cmdByte & 0x0F;

    final state = stateValue == 0x01 ? FactoryLedState.on : FactoryLedState.off;

    return FactoryLedRequest(ledIndex: ledIndex, state: state);
  }

  /// 转换为命令字节
  ///
  /// 格式：高4位为LED索引，低4位为LED状态
  int toCommandByte() {
    return ((ledIndex & 0x0F) << 4) | (state.value & 0x0F);
  }

  /// 获取LED索引的人类可读描述
  String get ledIndexDescription {
    if (ledIndex < 4) {
      return 'LED $ledIndex (Main PPG)';
    } else if (ledIndex < 8) {
      return 'LED $ledIndex (Secondary)';
    } else {
      return 'LED $ledIndex (Other)';
    }
  }

  /// 获取状态描述
  String get stateDescription {
    switch (state) {
      case FactoryLedState.off:
        return '关闭';
      case FactoryLedState.on:
        return '常亮';
    }
  }

  @override
  String toString() {
    return 'FactoryLedRequest('
        'ledIndex=$ledIndex ($ledIndexDescription), '
        'state=${state.name} ($stateDescription), '
        'commandByte=0x${toCommandByte().toRadixString(16).padLeft(2, '0')}'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FactoryLedRequest &&
        other.ledIndex == ledIndex &&
        other.state == state;
  }

  @override
  int get hashCode => ledIndex.hashCode ^ state.hashCode;

  /// 便捷工厂方法：关闭LED
  factory FactoryLedRequest.off(int ledIndex) {
    return FactoryLedRequest(ledIndex: ledIndex, state: FactoryLedState.off);
  }

  /// 便捷工厂方法：开启LED
  factory FactoryLedRequest.on(int ledIndex) {
    return FactoryLedRequest(ledIndex: ledIndex, state: FactoryLedState.on);
  }
}
