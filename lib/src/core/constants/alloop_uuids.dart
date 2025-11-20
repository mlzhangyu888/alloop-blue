/// Alloop 蓝牙服务和特征值 UUID 定义
///
/// 根据 Alloop 蓝牙协议规范定义
class AlloopUuids {
  // ==================== 主要服务 UUID ====================

  /// Ring 服务 UUID (主服务)
  static const String ringService = '0000D6E0-0000-1000-8000-00805F9B34FB';

  /// OTA 服务 UUID (固件升级服务)
  static const String otaService = '0000D6EE-0000-1000-8000-00805F9B34FB';

  /// 标准 Device Information Service
  static const String deviceInformationService =
      '0000180A-0000-1000-8000-00805F9B34FB';

  // ==================== Ring 服务特征值 ====================

  /// 写特征值 (APP → 设备)
  static const String writeCharacteristic =
      '0000D6E1-0000-1000-8000-00805F9B34FB';

  /// 通知特征值 (设备 → APP)
  static const String notifyCharacteristic =
      '0000D6E2-0000-1000-8000-00805F9B34FB';

  // ==================== OTA 服务特征值 ====================

  /// OTA Control 特征值
  static const String otaControlCharacteristic =
      '0000D6EF-0000-1000-8000-00805F9B34FB';

  /// OTA Data 特征值
  static const String otaDataCharacteristic =
      '0000D6F0-0000-1000-8000-00805F9B34FB';

  // ==================== Device Information Service 特征值 ====================

  /// 制造商名称
  static const String manufacturerNameCharacteristic =
      '00002A29-0000-1000-8000-00805F9B34FB';

  /// 序列号
  static const String serialNumberCharacteristic =
      '00002A25-0000-1000-8000-00805F9B34FB';

  /// 固件版本
  static const String firmwareVersionCharacteristic =
      '00002A26-0000-1000-8000-00805F9B34FB';

  /// 硬件版本
  static const String hardwareVersionCharacteristic =
      '00002A27-0000-1000-8000-00805F9B34FB';

  /// 系统 ID (MAC 地址)
  static const String systemIdCharacteristic =
      '00002A23-0000-1000-8000-00805F9B34FB';
}
