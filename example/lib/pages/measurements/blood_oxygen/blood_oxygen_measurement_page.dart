import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import '../common/measurement_control_card.dart';
import 'widgets/blood_oxygen_result_card.dart';

/// 血氧测量详情页
///
/// 包含：
/// - 测量控制（开始/停止）
/// - 实时血氧数据显示
/// - 未来可扩展图表展示
class BloodOxygenMeasurementPage extends StatefulWidget {
  final AlloopDevice device;

  const BloodOxygenMeasurementPage({super.key, required this.device});

  @override
  State<BloodOxygenMeasurementPage> createState() =>
      _BloodOxygenMeasurementPageState();
}

class _BloodOxygenMeasurementPageState
    extends State<BloodOxygenMeasurementPage> {
  bool _isMeasuring = false;
  bool _isLoading = false;

  /// 开始血氧测量
  Future<void> _startMeasurement() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.startBloodOxygenMeasurement();
      setState(() => _isMeasuring = true);
      showSuccessSnackBar('血氧测量已启动');
    } on MeasurementException catch (e) {
      showErrorSnackBar('启动失败: ${e.message}');
    } catch (e) {
      showErrorSnackBar('启动失败: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 停止测量
  Future<void> _stopMeasurement() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.stopMeasurement();
      setState(() => _isMeasuring = false);
      showSuccessSnackBar('测量已停止');
    } catch (e) {
      showErrorSnackBar('停止失败: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('血氧测量'), elevation: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 测量控制区域
            MeasurementControlCard(
              title: '测量控制',
              instructions: const [
                '点击"开始测量"启动实时血氧监测',
                '测量结果将在下方实时显示',
                '如果当前处于运动模式，点测不会生效',
                '点击"停止测量"结束监测',
              ],
              isLoading: _isLoading,
              isMeasuring: _isMeasuring,
              onStart: _startMeasurement,
              onStop: _stopMeasurement,
              iconColor: Colors.blue[400],
            ),
            const SizedBox(height: 24),

            // 实时血氧测量结果卡片
            BloodOxygenResultCard(device: widget.device),
          ],
        ),
      ),
    );
  }
}
