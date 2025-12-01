/// SDK 基础异常
class AlloopBlueException implements Exception {
  final String message;
  final dynamic originalError;

  AlloopBlueException(this.message, [this.originalError]);

  @override
  String toString() => 'AlloopBlueException: $message';
}

/// 蓝牙权限异常
class BlePermissionException extends AlloopBlueException {
  /// 缺失的权限列表
  final List<String> missingPermissions;

  BlePermissionException(super.message, this.missingPermissions);

  @override
  String toString() =>
      'BlePermissionException: $message\n'
      'Missing permissions: ${missingPermissions.join(", ")}';
}

/// 蓝牙适配器未开启异常
class BleAdapterDisabledException extends AlloopBlueException {
  BleAdapterDisabledException() : super('Bluetooth adapter is disabled');

  @override
  String toString() => 'BleAdapterDisabledException: Bluetooth is turned off';
}

/// 设备连接异常
class BleConnectionException extends AlloopBlueException {
  final String deviceId;

  BleConnectionException(super.message, this.deviceId, [super.originalError]);

  @override
  String toString() => 'BleConnectionException: $message (deviceId: $deviceId)';
}

/// 特征值未找到异常
class BleCharacteristicNotFoundException extends AlloopBlueException {
  final String characteristicUuid;

  BleCharacteristicNotFoundException(this.characteristicUuid)
    : super('Characteristic not found: $characteristicUuid');
}

/// 超时异常
class BleTimeoutException extends AlloopBlueException {
  final Duration timeout;

  BleTimeoutException(String operation, this.timeout)
    : super('$operation timeout after ${timeout.inSeconds}s');
}

/// Alloop 协议异常
class AlloopProtocolException extends AlloopBlueException {
  final int? commandType;

  AlloopProtocolException(
    String message, {
    this.commandType,
    dynamic originalError,
  }) : super(message, originalError);

  @override
  String toString() => commandType != null
      ? 'AlloopProtocolException: $message (Command: 0x${commandType!.toRadixString(16)})'
      : 'AlloopProtocolException: $message';
}

/// Alloop 授权异常
class AlloopAuthException extends AlloopBlueException {
  AlloopAuthException(super.message, [super.originalError]);

  @override
  String toString() => 'AlloopAuthException: $message';
}

/// 测量控制异常
class MeasurementException extends AlloopBlueException {
  /// 响应状态码（如 0xFC, 0xFD, 0xFE）
  final int? statusCode;

  MeasurementException(String message, {this.statusCode, dynamic originalError})
      : super(message, originalError);

  @override
  String toString() => statusCode != null
      ? 'MeasurementException: $message (Status: 0x${statusCode!.toRadixString(16)})'
      : 'MeasurementException: $message';
}
