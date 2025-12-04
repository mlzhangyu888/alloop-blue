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

/// 设备参数未设置异常
///
/// 当查询设备参数时，设备正常响应但参数尚未配置时抛出此异常。
///
/// **使用场景**:
/// - 查询用户信息时，设备未绑定用户
/// - 查询其他参数时，参数使用默认值或未初始化
///
/// **与 AlloopProtocolException 的区别**:
/// - AlloopProtocolException: 真正的协议错误（通信失败、数据格式错误等）
/// - ParameterNotSetException: 设备正常响应，但参数未设置（用户体验优化）
///
/// 示例:
/// ```dart
/// try {
///   final userInfo = await device.getUserInfo();
/// } on ParameterNotSetException catch (e) {
///   // 友好提示：参数未设置
///   showMessage('设备尚未绑定用户信息，请先设置');
/// } on AlloopProtocolException catch (e) {
///   // 协议错误
///   showError('查询失败: ${e.message}');
/// }
/// ```
class ParameterNotSetException extends AlloopProtocolException {
  /// 参数名称（如 "用户信息", "测量间隔"）
  final String parameterName;

  ParameterNotSetException(this.parameterName)
      : super('Parameter not set: $parameterName');

  @override
  String toString() => 'ParameterNotSetException: $parameterName 尚未设置';
}
