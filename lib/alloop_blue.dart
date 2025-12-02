// ignore_for_file: unnecessary_library_name
/// alloop_blue - 基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK
///
/// 专门针对 Alloop 蓝牙协议优化
library alloop_blue;

// ==================== 外部 API ====================
export 'src/api/alloop_blue.dart';
export 'src/api/alloop_device.dart';

// ==================== 数据模型 ====================
export 'src/models/config.dart';
export 'src/models/auth.dart';
export 'src/models/binding.dart';
export 'src/models/device_status.dart';
export 'src/models/event_status.dart';
export 'src/models/work_mode.dart';
export 'src/models/measurement.dart';
export 'src/models/battery_test_response.dart';

// 实时数据模型
export 'src/models/realtime/measurement_result.dart';
export 'src/models/realtime/sport_record.dart';
export 'src/models/realtime/ppg_data.dart';
export 'src/models/realtime/acc_data.dart';
export 'src/models/realtime/verification_data.dart';
export 'src/models/realtime/gyro_data.dart';
export 'src/models/realtime/sflp_data.dart';

// ==================== 工具类 ====================
export 'src/utils/byte_utils.dart';
export 'src/utils/ble_logger.dart';

// ==================== 异常 ====================
export 'src/core/exceptions/alloop_blue_exception.dart';

// ==================== 接口 ====================
export 'src/core/interfaces/ble_adapter.dart';

// ==================== 常量 ====================
export 'src/core/constants/alloop_uuids.dart';
export 'src/core/constants/alloop_commands.dart';
