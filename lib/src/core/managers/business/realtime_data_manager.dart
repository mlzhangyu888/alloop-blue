import '../../protocol/alloop_protocol_handler.dart';

/// 实时数据管理器
///
/// - 监听实时传感器数据（PPG、加速度、陀螺仪）
/// - 监听实时测量结果（心率、血氧）
/// - 监听实时运动记录
class RealTimeDataManager {
  final AlloopProtocolHandler _protocolHandler;

  RealTimeDataManager(this._protocolHandler);

  // ==================== 传感器数据流 ====================



  // ==================== 统一数据流 ====================

}
