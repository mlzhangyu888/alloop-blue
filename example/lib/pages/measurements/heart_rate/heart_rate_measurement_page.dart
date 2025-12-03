import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import '../common/measurement_control_card.dart';
import 'widgets/measurement_result_card.dart';

/// 心率测量详情页
///
/// 包含：
/// - 测量控制（开始/停止）
/// - 实时心率数据显示
/// - 未来可扩展图表展示
class HeartRateMeasurementPage extends StatefulWidget {
  final AlloopDevice device;

  const HeartRateMeasurementPage({super.key, required this.device});

  @override
  State<HeartRateMeasurementPage> createState() =>
      _HeartRateMeasurementPageState();
}

class _HeartRateMeasurementPageState extends State<HeartRateMeasurementPage> {
  bool _isMeasuring = false;
  bool _isLoading = false;

  /// 开始心率测量
  Future<void> _startMeasurement() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.startHeartRateMeasurement();
      setState(() => _isMeasuring = true);
      showSuccessSnackBar('心率测量已启动');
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
      appBar: AppBar(title: const Text('心率测量'), elevation: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 测量控制区域
            MeasurementControlCard(
              title: '测量控制',
              instructions: const [
                '点击"开始测量"启动实时心率监测',
                '测量结果将在下方实时显示',
                '如果当前处于运动模式，点测不会生效',
                '点击"停止测量"结束监测',
              ],
              isLoading: _isLoading,
              isMeasuring: _isMeasuring,
              onStart: _startMeasurement,
              onStop: _stopMeasurement,
              iconColor: Colors.red[400],
            ),
            const SizedBox(height: 24),

            // 实时测量结果卡片
            MeasurementResultCard(device: widget.device),
          ],
        ),
      ),
    );
  }
}
