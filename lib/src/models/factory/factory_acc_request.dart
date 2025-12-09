enum FactoryAccRequest {
  /// 关闭模块
  close(0x00, '关闭模块'),

  /// 启动模块，动作检测
  startDetect(0x01, '启动模块，动作检测'),

  /// 启动模块
  start(0x02, '启动模块'),

  /// 启动模块，数据上传，启动后开始上传实时加速度数据（采集速率为25HZ）
  startUpload25Hz(0x03, '启动模块，数据上传，启动后开始上传实时加速度数据（采集速率为25HZ）'),

  /// 启动模块，数据上传，启动后开始上传实时加速度数据（采集速率为30HZ）
  startUpload30Hz(0x04, '启动模块，数据上传，启动后开始上传实时加速度数据（采集速率为30HZ）'),

  /// 校准参数写入
  calibrate(0x10, '校准参数写入');

  final int cmd;

  final String description;

  const FactoryAccRequest(this.cmd, this.description);
}
