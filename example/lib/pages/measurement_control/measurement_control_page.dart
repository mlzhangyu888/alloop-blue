import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import '../../utils/snack_bar_utils.dart';
import 'widgets/factory_mode_card.dart';
import 'widgets/measurement_status_card.dart';
import 'widgets/normal_mode_card.dart';

/// 测量控制页面
///
/// 提供测量控制功能：
/// - 正常模式：心率、血氧、运动模式、OSAS 监测
/// - 工厂模式：血氧验证、心率验证、血氧免心率验证、OSA 验证
/// - 测量状态：显示当前测量类型、开始时间、持续时间
class MeasurementControlPage extends StatefulWidget {
  final AlloopDevice device;

  const MeasurementControlPage({super.key, required this.device});

  @override
  State<MeasurementControlPage> createState() =>
      _MeasurementControlPageState();
}

class _MeasurementControlPageState extends State<MeasurementControlPage> {
  // ========== 状态变量 ==========

  /// 当前测量类型
  String? _currentMeasurementType;

  /// 测量开始时间
  DateTime? _measurementStartTime;

  /// 是否正在执行测量命令
  bool _isExecutingCommand = false;

  // ========== 生命周期 ==========

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  // ========== 正常模式测量 ==========

  /// 启动心率测量
  Future<void> _startHeartRateMeasurement() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startHeartRateMeasurement(),
      successMessage: '心率测量已启动',
      measurementType: '心率测量',
    );
  }

  /// 启动血氧测量
  Future<void> _startBloodOxygenMeasurement() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startBloodOxygenMeasurement(),
      successMessage: '血氧测量已启动',
      measurementType: '血氧测量',
    );
  }

  /// 启动运动模式
  Future<void> _startSportMode(SportType type, double timeoutHours) async {
    await _executeMeasurementCommand(
      action: () =>
          widget.device.startSportMode(type, timeoutHours: timeoutHours),
      successMessage: '运动模式已启动 (${type.displayName})',
      measurementType: '运动模式 - ${type.displayName}',
    );
  }

  /// 启动 OSAS 监测
  Future<void> _startOsasMonitoring() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startOsasMonitoring(),
      successMessage: 'OSAS 监测已启动',
      measurementType: 'OSAS 监测',
    );
  }

  /// 停止测量
  Future<void> _stopMeasurement() async {
    await _executeMeasurementCommand(
      action: () => widget.device.stopMeasurement(),
      successMessage: '测量已停止',
      measurementType: null, // 清除测量类型
    );
  }

  // ========== 工厂模式测量 ==========

  /// 启动工厂血氧验证
  Future<void> _startFactoryBloodOxygenVerification() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startFactoryBloodOxygenVerification(),
      successMessage: '工厂血氧验证已启动',
      measurementType: '工厂模式 - 血氧验证',
    );
  }

  /// 启动工厂心率验证
  Future<void> _startFactoryHeartRateVerification(
    ActivityType activityType,
  ) async {
    await _executeMeasurementCommand(
      action: () =>
          widget.device.startFactoryHeartRateVerification(activityType),
      successMessage: '工厂心率验证已启动 (${activityType.displayName})',
      measurementType: '工厂模式 - 心率验证 (${activityType.displayName})',
    );
  }

  /// 启动工厂血氧免心率验证
  Future<void> _startFactoryBloodOxygenWithoutHR() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startFactoryBloodOxygenWithoutHR(),
      successMessage: '工厂血氧（免心率）验证已启动',
      measurementType: '工厂模式 - 血氧免心率验证',
    );
  }

  /// 启动工厂 OSA 验证
  Future<void> _startFactoryOsaVerification() async {
    await _executeMeasurementCommand(
      action: () => widget.device.startFactoryOsaVerification(),
      successMessage: '工厂 OSA 验证已启动',
      measurementType: '工厂模式 - OSA 验证',
    );
  }

  // ========== 通用命令执行 ==========

  /// 执行测量命令
  ///
  /// [action] 测量命令执行函数
  /// [successMessage] 成功提示消息
  /// [measurementType] 测量类型（null 表示停止测量）
  Future<void> _executeMeasurementCommand({
    required Future<void> Function() action,
    required String successMessage,
    required String? measurementType,
  }) async {
    setState(() {
      _isExecutingCommand = true;
    });

    try {
      await action();

      setState(() {
        _isExecutingCommand = false;
        _currentMeasurementType = measurementType;
        _measurementStartTime = measurementType != null ? DateTime.now() : null;
      });

      showSuccessSnackBar(successMessage);
    } catch (e) {
      setState(() {
        _isExecutingCommand = false;
      });

      showErrorSnackBar('操作失败: $e');
    }
  }

  // ========== UI 构建 ==========

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('测量控制'),
        actions: [
          // 刷新按钮（预留）
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // TODO: 查询当前测量状态（需要协议支持）
              showSnackBar('测量状态刷新功能待实现');
            },
            tooltip: '刷新状态',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 当前测量状态卡片
            MeasurementStatusCard(
              currentMeasurementType: _currentMeasurementType,
              measurementStartTime: _measurementStartTime,
              isExecutingCommand: _isExecutingCommand,
            ),
            const SizedBox(height: 16),

            // 正常模式测量卡片
            NormalModeCard(
              isExecutingCommand: _isExecutingCommand,
              isMeasuring: _currentMeasurementType != null,
              onStartHeartRate: _startHeartRateMeasurement,
              onStartBloodOxygen: _startBloodOxygenMeasurement,
              onStartSportMode: _startSportMode,
              onStartOsas: _startOsasMonitoring,
              onStopMeasurement: _stopMeasurement,
            ),
            const SizedBox(height: 16),

            // 工厂模式测量卡片（可折叠）
            FactoryModeCard(
              isExecutingCommand: _isExecutingCommand,
              isMeasuring: _currentMeasurementType != null,
              onStartBloodOxygenVerification:
                  _startFactoryBloodOxygenVerification,
              onStartHeartRateVerification: _startFactoryHeartRateVerification,
              onStartBloodOxygenWithoutHR: _startFactoryBloodOxygenWithoutHR,
              onStartOsaVerification: _startFactoryOsaVerification,
            ),
          ],
        ),
      ),
    );
  }
}
