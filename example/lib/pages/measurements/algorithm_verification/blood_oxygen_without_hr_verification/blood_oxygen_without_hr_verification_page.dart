import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import 'package:flutter/material.dart';

import '../../common/measurement_control_card.dart';
import 'widgets/blood_oxygen_without_hr_verification_card.dart';

/// 血氧免心率算法验证详情页（工厂模式专用）
///
/// 包含：
/// - 测量控制（开始/停止）
/// - 实时血氧验证数据显示（无需心率）
///
/// 注意：此功能只在工厂模式下有效
class BloodOxygenWithoutHrVerificationPage extends StatefulWidget {
  final AlloopDevice device;

  const BloodOxygenWithoutHrVerificationPage({super.key, required this.device});

  @override
  State<BloodOxygenWithoutHrVerificationPage> createState() =>
      _BloodOxygenWithoutHrVerificationPageState();
}

class _BloodOxygenWithoutHrVerificationPageState
    extends State<BloodOxygenWithoutHrVerificationPage> {
  bool _isMeasuring = false;
  bool _isLoading = false;

  /// 开始血氧免心率算法验证测量
  Future<void> _startMeasurement() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.startFactoryBloodOxygenWithoutHR();
      setState(() => _isMeasuring = true);
      showSuccessSnackBar('血氧免心率验证已启动');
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
      appBar: AppBar(title: const Text('血氧免心率验证'), elevation: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 工厂模式提示
            _buildFactoryModeNotice(),
            const SizedBox(height: 16),

            // 测量控制区域
            MeasurementControlCard(
              title: '测量控制',
              instructions: const [
                '点击"开始测量"启动血氧免心率验证',
                '设备必须处于工厂模式才能启动',
                '此模式测量血氧时不需要心率数据',
                '验证数据用于算法质量保证和校准',
              ],
              isLoading: _isLoading,
              isMeasuring: _isMeasuring,
              onStart: _startMeasurement,
              onStop: _stopMeasurement,
              iconColor: Colors.teal[400],
            ),
            const SizedBox(height: 24),

            // 实时血氧免心率验证数据卡片
            BloodOxygenWithoutHrVerificationCard(device: widget.device),
          ],
        ),
      ),
    );
  }

  /// 构建工厂模式提示
  Widget _buildFactoryModeNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange[700],
            size: 20,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '工厂模式专用功能：此功能仅在设备处于工厂模式时有效',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
