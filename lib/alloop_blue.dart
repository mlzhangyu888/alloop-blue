/// alloop_blue - 基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK
///
/// 专门针对 Alloop 蓝牙协议优化
library alloop_blue;

// ==================== 外部 API ====================
export 'src/api/alloop_blue.dart';
export 'src/api/alloop_device.dart';

// ==================== 数据模型 ====================
export 'src/models/config.dart';
export 'src/models/auth_response.dart';

// ==================== 异常 ====================
export 'src/core/exceptions/alloop_blue_exception.dart';

// ==================== 接口（供高级用户使用）====================
export 'src/core/interfaces/ble_adapter.dart';

// ==================== 常量 ====================
export 'src/core/constants/alloop_uuids.dart';
export 'src/core/constants/alloop_commands.dart';
