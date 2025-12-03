import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import '../common/measurement_control_card.dart';
import 'widgets/sport_record_card.dart';

/// 运动模式详情页
///
/// 包含：
/// - 运动类型选择
/// - 超时时间设置
/// - 测量控制（开始/停止）
/// - 实时运动数据显示
class SportModePage extends StatefulWidget {
  final AlloopDevice device;

  const SportModePage({super.key, required this.device});

  @override
  State<SportModePage> createState() => _SportModePageState();
}

class _SportModePageState extends State<SportModePage> {
  bool _isMeasuring = false;
  bool _isLoading = false;

  // 运动类型选择
  SportType _selectedSportType = SportType.outdoorRunning;

  // 超时时间（小时）
  double _timeoutHours = 4.0;

  // 运动类型选项
  final Map<SportType, String> _sportTypeNames = {
    SportType.outdoorRunning: '户外跑步',
    SportType.outdoorWalking: '户外步行',
    SportType.indoorRunning: '室内跑步',
    SportType.outdoorCycling: '户外骑行',
    SportType.indoorCycling: '室内动感单车',
  };

  /// 开始运动模式
  Future<void> _startSportMode() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.startSportMode(
        _selectedSportType,
        timeoutHours: _timeoutHours,
      );
      setState(() => _isMeasuring = true);
      showSuccessSnackBar('运动模式已启动: ${_sportTypeNames[_selectedSportType]}');
    } on MeasurementException catch (e) {
      String errorMsg = '启动失败: ${e.message}';
      if (e.statusCode == 0xFC) {
        errorMsg = '启动失败：已经处于运动模式中';
      } else if (e.statusCode == 0xFD) {
        errorMsg = '启动失败：历史数据未上传完成';
      } else if (e.statusCode == 0xFE) {
        errorMsg = '启动失败：指环在仓';
      }
      showErrorSnackBar(errorMsg);
    } catch (e) {
      showErrorSnackBar('启动失败: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 停止运动模式
  Future<void> _stopSportMode() async {
    setState(() => _isLoading = true);

    try {
      await widget.device.stopMeasurement();
      setState(() => _isMeasuring = false);
      showSuccessSnackBar('运动模式已停止');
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
      appBar: AppBar(title: const Text('运动模式'), elevation: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 测量控制区域
            MeasurementControlCard(
              title: '运动模式控制',
              instructions: const [
                '选择运动类型并设置超时时间',
                '点击"开始运动"启动运动监测',
                '运动数据将在下方实时显示',
                '停止测量会退出运动模式',
              ],
              isLoading: _isLoading,
              isMeasuring: _isMeasuring,
              onStart: _startSportMode,
              onStop: _stopSportMode,
              startButtonLabel: '开始运动',
              stopButtonLabel: '停止运动',
              measuringText: '运动中...',
              notMeasuringText: '未运动',
              iconColor: Colors.orange[400],
              customControls: _buildCustomControls(),
            ),
            const SizedBox(height: 24),

            // 实时运动记录卡片
            SportRecordCard(device: widget.device),
          ],
        ),
      ),
    );
  }

  /// 构建自定义控制区域（运动类型选择和超时时间）
  Widget _buildCustomControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 运动类型选择
        const Text('运动类型', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<SportType>(
          value: _selectedSportType,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: _sportTypeNames.entries
              .map(
                (entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                ),
              )
              .toList(),
          onChanged: _isMeasuring
              ? null
              : (value) {
                  if (value != null) {
                    setState(() => _selectedSportType = value);
                  }
                },
        ),
        const SizedBox(height: 16),

        // 超时时间设置
        const Text('断连超时时间（小时）', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _timeoutHours,
                min: 1.0,
                max: 8.0,
                divisions: 14,
                label: '${_timeoutHours.toStringAsFixed(1)} 小时',
                onChanged: _isMeasuring
                    ? null
                    : (value) {
                        setState(() => _timeoutHours = value);
                      },
              ),
            ),
            SizedBox(
              width: 80,
              child: Text(
                '${_timeoutHours.toStringAsFixed(1)} h',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
