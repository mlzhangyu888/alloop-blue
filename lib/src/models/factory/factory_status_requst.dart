enum FactoryStatusRequest {
  /// 进入绑定状态
  enterBindingStatus(0x00, '进入绑定状态'),

  /// 进入空闲状态 (0x01)
  enterIdleStatus(0x01, '进入空闲状态'),

  /// 进入佩戴状态 (0x02)
  enterWearingStatus(0x02, '进入佩戴状态'),

  /// 进入测量状态 (0x03)
  enterMeasureStatus(0x03, '进入测量状态'),

  /// 进入在仓状态 (0x04)
  enterInWarehouseStatus(0x04, '进入在仓状态'),

  /// 进入工厂模式 (0x05)
  enterFactoryTestStatus(0x05, '进入工厂模式'),

  /// 进入运动状态 (0x06)
  enterSportStatus(0x06, '进入运动状态'),

  /// 进入睡眠状态 (0x07)
  enterSleepStatus(0x07, '进入睡眠状态'),

  /// 进入功耗状态 (0x08)
  enterPowerStatus(0x08, '进入功耗状态'),

  /// 进入自检状态 (0x09)
  enterSelfTestStatus(0x09, '进入自检状态'),

  /// 进入串口烧录状态 (0x10)
  enterSerialBurnStatus(0x10, '进入串口烧录状态'),

  /// 进入深度睡眠状态 (0x11)
  enterDeepSleepStatus(0x11, '进入深度睡眠状态'),

  /// 进入船运状态 (0x22)
  enterShippingStatus(0x22, '进入船运状态');

  final int cmd;

  final String description;

  const FactoryStatusRequest(this.cmd, this.description);
}
