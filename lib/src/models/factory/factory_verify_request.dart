/// 验码类型枚举
enum FactoryVerifyRequest {
  /// SN 码验证 (0x00)
  sn(0x00, 'SN码'),

  /// MAC码验证 (0x01)
  mac(0x01, 'MAC码'),

  /// 尺寸码验证 (0x02)
  size(0x02, '尺寸码'),

  /// 颜色码验证 (0x03)
  color(0x03, '颜色码'),

  /// 硬件版本号验证 (0x04)
  hardwareVersion(0x04, '硬件版本号');

  const FactoryVerifyRequest(this.cmd, this.description);

  final int cmd;
  final String description;
}
