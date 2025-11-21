/// Alloop 蓝牙服务和特征值 UUID 定义
class AlloopUuids {
  // ==================== 标准蓝牙服务 UUID ====================

  /// Generic Access Service (GAP)
  /// 标准蓝牙服务,提供设备基本信息
  static const String genericAccessService =
      '00001800-0000-1000-8000-00805F9B34FB';

  /// Generic Attribute Service (GATT)
  /// 标准蓝牙服务,管理服务变化通知
  static const String genericAttributeService =
      '00001801-0000-1000-8000-00805F9B34FB';

  /// Device Information Service
  /// 标准蓝牙服务,存储设备硬件信息(厂商、序列号、固件版本等)
  static const String deviceInformationService =
      '0000180A-0000-1000-8000-00805F9B34FB';

  // ==================== Alloop 自定义服务 UUID ====================

  /// Ring 服务 UUID (主服务)
  /// 协议文档中的 0xCD99 对应完整 UUID
  /// 用于与 Alloop 智能指环进行数据交互
  static const String ringService = '8327ad99-2d87-4a22-a8ce-6dd7971c0437';

  /// OTA Service UUID
  /// 协议文档中的 0xD6EE
  /// 用于固件远程升级
  static const String otaService = '1D14D6EE-FD63-4FA1-BFA4-8F47B42119F0';

  // ==================== Ring 服务特征值 ====================

  /// 写特征值 (APP → 设备)
  /// 协议文档中的 0xCD98
  /// 属性: Write Without Response
  /// 用途: APP 向指环发送控制命令
  /// 应用场景:
  /// - 开始/停止测量
  /// - 设置设备时间
  /// - 查询历史数据
  /// - 设置震动提醒
  /// - 配置设备参数
  static const String writeCharacteristic =
      '8327ad98-2d87-4a22-a8ce-6dd7971c0437';

  /// 通知特征值 (设备 → APP)
  /// 协议文档中的 0xCD97
  /// 属性: Notify
  /// 用途: 指环向 APP 推送实时数据
  /// 数据类型:
  /// - 实时心率、血氧
  /// - 运动数据(步数、卡路里、距离)
  /// - 睡眠数据
  /// - 电池电量
  /// - 设备状态变化通知
  static const String notifyCharacteristic =
      '8327ad97-2d87-4a22-a8ce-6dd7971c0437';

  // ==================== OTA 服务特征值 ====================

  /// OTA Control 特征值
  /// 当前使用: 0xD6EF (文档中标注为 0x3564,请根据实际设备测试确认)
  /// 属性: Write
  /// 用途: 控制 OTA 升级流程(开始、暂停、取消等)
  static const String otaControlCharacteristic =
      'F7BF3564-FD63-4E53-88A4-5E37E0326063';

  /// OTA Data 特征值
  /// 当前使用: 0xD6F0 (文档中标注为 0x27F3,请根据实际设备测试确认)
  /// 属性: Write, Write Without Response
  /// 用途: 传输固件数据包
  static const String otaDataCharacteristic =
      '984227F3-34FC-4045-A5D0-2C581F81A153';

  // ==================== Device Information Service 特征值 ====================

  /// 制造商名称
  /// 协议文档中的 0x2A29
  /// 属性: Read
  /// 格式: utf8s
  /// 说明: 产品型号
  /// 用途: 识别设备品牌和型号
  static const String manufacturerNameCharacteristic =
      '00002A29-0000-1000-8000-00805F9B34FB';

  /// 序列号
  /// 协议文档中的 0x2A25
  /// 属性: Read
  /// 格式: utf8s
  /// 说明: 设备唯一标识 SN 码
  /// 用途: 用于售后追踪和设备识别
  static const String serialNumberCharacteristic =
      '00002A25-0000-1000-8000-00805F9B34FB';

  /// 固件版本
  /// 协议文档中的 0x2A26
  /// 属性: Read
  /// 格式: utf8s
  /// 说明: 当前固件版本号
  /// 用途: 判断是否需要进行 OTA 升级
  static const String firmwareVersionCharacteristic =
      '00002A26-0000-1000-8000-00805F9B34FB';

  /// 硬件版本
  /// 协议文档中的 0x2A27
  /// 属性: Read
  /// 说明: 硬件版本信息
  /// 用途: 用于兼容性判断和功能适配
  static const String hardwareVersionCharacteristic =
      '00002A27-0000-1000-8000-00805F9B34FB';

  /// 系统 ID (MAC 地址)
  /// 协议文档中的 0x2A23
  /// 属性: Read
  /// 格式: utf8s
  /// 说明: 设备 MAC 地址
  /// 用途: 设备网络身份标识
  static const String systemIdCharacteristic =
      '00002A23-0000-1000-8000-00805F9B34FB';
}
