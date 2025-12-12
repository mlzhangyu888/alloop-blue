/// 设备信息（来自标准 Device Information Service 0x180A）
class DeviceInfo {
  /// 制造商名称 / 产品型号 (0x2A29)
  final String? manufacturerName;

  /// 序列号 (0x2A25)
  final String? serialNumber;

  /// 固件版本 (0x2A26)
  final String? firmwareVersion;

  /// 硬件版本 (0x2A27)
  final String? hardwareVersion;

  /// MAC 地址（System ID 0x2A23）
  final String? macAddress;

  const DeviceInfo({
    this.manufacturerName,
    this.serialNumber,
    this.firmwareVersion,
    this.hardwareVersion,
    this.macAddress,
  });

  DeviceInfo copyWith({
    String? manufacturerName,
    String? serialNumber,
    String? firmwareVersion,
    String? hardwareVersion,
    String? macAddress,
  }) {
    return DeviceInfo(
      manufacturerName: manufacturerName ?? this.manufacturerName,
      serialNumber: serialNumber ?? this.serialNumber,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      hardwareVersion: hardwareVersion ?? this.hardwareVersion,
      macAddress: macAddress ?? this.macAddress,
    );
  }

  @override
  String toString() {
    return 'DeviceInfo(manufacturer: $manufacturerName, '
        'serial: $serialNumber, '
        'firmware: $firmwareVersion, '
        'hardware: $hardwareVersion, '
        'mac: $macAddress)';
  }
}
