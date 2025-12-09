enum FactoryPpgRequest {
  /// 关闭模块（调试）
  closeModule(0x00, '关闭模块（调试）'),

  /// 启动模块，接近检测（调试）
  startModule(0x01, '启动模块，接近检测（调试）'),

  /// 启动模块，全速工作 100HZ（调试）
  startModule100Hz(0x02, '启动模块，全速工作 100HZ（调试）'),

  /// 启动模块，全速工作，数据上传，启动后开始上传实时 PPG 数据 100HZ（调试）
  startModule100HzUpload(0x03, '启动模块，全速工作，数据上传，启动后开始上传实时 PPG 数据 100HZ（调试）'),

  /// 启动模块，全速工作 25HZ 实时计算（调试）
  startModule25HzRealTimeCalc(0x04, '启动模块，全速工作 25HZ 实时计算（调试）'),

  /// 启动模块，全速工作，25HZ 定时5min计算（调试）
  startModule25Hz5minCalc(0x05, '启动模块，全速工作，25HZ 定时5min计算（调试）'),

  /// 启动模块，全速工作，25HZ（调试）
  startModule25Hz(0x06, '启动模块，全速工作，25HZ（调试）'),

  /// 启动模块，全速工作，25HZ 数据上传（调试）
  startModule25HzUpload(0x07, '启动模块，全速工作，25HZ 数据上传（调试）'),

  /// 启动模块，全速工作，25HZ 心率 模式上传（采集）
  startModule25HzHeartRate(0x08, '启动模块，全速工作，25HZ 心率 模式上传（采集）'),

  /// 启动模块，全速工作，25HZ 血氧 模式上传（采集）
  startModule25HzBloodOxygen(0x09, '启动模块，全速工作，25HZ 血氧 模式上传（采集）'),

  /// 启动模块，全速工作，100HZ 心率 模式上传（采集）
  startModule100HzHeartRate(0x0A, '启动模块，全速工作，100HZ 心率 模式上传（采集）'),

  /// 启动模块，全速工作，100HZ 血氧 模式上传（采集）
  startModule100HzBloodOxygen(0x0B, '启动模块，全速工作，100HZ 血氧 模式上传（采集）'),

  /// 自检模式1（100HZ数据上传，led全灭，无idac）
  selfTestMode1(0x0C, '自检模式1（100HZ数据上传，led全灭，无idac）'),

  /// 自检模式2（100HZ数据上传，led全亮，无idac）
  selfTestMode2(0x0D, '自检模式2（100HZ数据上传，led全亮，无idac）'),

  /// PD验证（厂线）
  pdVerification(0x0E, 'PD验证（厂线）'),

  /// 启动模块，全速工作，OSA PPG数据上传（调试 2代 产品 诊断）
  startModuleOsaPpgUpload(0x0F, '启动模块，全速工作，OSA PPG数据上传（调试 2代 产品 诊断）'),

  /// BP采集
  bpCollection(0x10, 'BP采集');

  final int cmd;

  final String description;

  const FactoryPpgRequest(this.cmd, this.description);
}
