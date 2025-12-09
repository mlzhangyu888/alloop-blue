enum FactoryQuaternionRequest {
  /// 关闭模块
  stop(0x00, '关闭模块'),

  /// 启动模块
  start(0x01, '启动模块'),

  /// 数据上传
  dataUpload(0x02, '数据上传');

  final int cmd;

  final String description;

  const FactoryQuaternionRequest(this.cmd, this.description);
}
