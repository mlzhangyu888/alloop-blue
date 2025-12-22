// ignore_for_file: unnecessary_library_name
/// alloop_blue - 基于 flutter_blue_plus 封装的企业级低功耗蓝牙 SDK
///
/// 专门针对 Alloop 蓝牙协议优化
library alloop_blue;

// ==================== 外部 API ====================
export 'src/api/alloop_blue.dart';
export 'src/api/alloop_device.dart';

// ==================== 配置 ====================
export 'src/config/alloop_blue_config.dart';
export 'src/config/ble_connect_config.dart';
export 'src/config/ble_scan_config.dart';
export 'src/config/ble_logger_config.dart';
export 'src/config/priority_queue_config.dart';

// ==================== 数据模型 ====================
export 'src/models/device/device_info.dart';
export 'src/models/session/auth.dart';
export 'src/models/session/binding.dart';
export 'src/models/status/device_status.dart';
export 'src/models/status/event_status.dart';
export 'src/models/session/work_mode.dart';
export 'src/models/measurement/measurement.dart';

// 丢帧检测
export 'src/core/managers/business/frame_loss_tracker.dart';

// 工厂测试实体类
export 'src/models/factory/factory_command_result.dart';
export 'src/models/factory/factory_battery.dart';
export 'src/models/factory/factory_charge_request.dart';
export 'src/models/factory/factory_burn_request.dart';
export 'src/models/factory/factory_verify_request.dart';
export 'src/models/factory/factory_bluetooth_carrier_request.dart';
export 'src/models/factory/factory_led_request.dart';
export 'src/models/factory/factory_ppg_request.dart';
export 'src/models/factory/factory_acc_request.dart';
export 'src/models/factory/factory_gyro_reqeust.dart';
export 'src/models/factory/factory_quaternion_reqeust.dart';
export 'src/models/factory/factory_status_requst.dart';
export 'src/models/factory/factory_temperature_response.dart';

// 配置参数模型 - 日常使用
export 'src/models/config/parameter_type.dart';
export 'src/models/config/measurement_interval.dart';
export 'src/models/config/user_info.dart';
export 'src/models/config/osa_status.dart';
export 'src/models/config/adaptive_sports_status.dart';

// 配置参数模型 - 硬件校准（生产线/工程师）
export 'src/models/config/idac_config.dart';
export 'src/models/config/led_idac.dart';
export 'src/models/config/led_current.dart';
export 'src/models/config/tia_config.dart';

// 实时数据模型
export 'src/models/realtime/measurement_result.dart';
export 'src/models/realtime/sport_record.dart';
export 'src/models/realtime/ppg_data.dart';
export 'src/models/realtime/acc_data.dart';
export 'src/models/realtime/verification_data.dart';
export 'src/models/realtime/gyro_data.dart';
export 'src/models/realtime/sflp_data.dart';
export 'src/models/realtime/offline_osa_data.dart';

// 历史数据模型
export 'src/models/history/history_measurement.dart';
export 'src/models/history/history_sport.dart';
export 'src/models/history/history_activity.dart';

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
