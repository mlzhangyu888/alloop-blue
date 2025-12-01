import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 运动模式配置对话框
///
/// 用于配置运动模式参数：
/// - 运动类型：户外跑步、户外步行、室内跑步、户外骑行、室内动感单车
/// - 超时时间：0.5-8 小时
class SportModeDialog extends StatefulWidget {
  final Function(SportType type, double timeoutHours) onConfirm;

  const SportModeDialog({
    super.key,
    required this.onConfirm,
  });

  @override
  State<SportModeDialog> createState() => _SportModeDialogState();
}

class _SportModeDialogState extends State<SportModeDialog> {
  SportType _selectedType = SportType.outdoorRunning;
  double _timeoutHours = 4.0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.directions_run, color: Colors.orange),
          SizedBox(width: 8),
          Text('配置运动模式'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 运动类型选择
            const Text(
              '运动类型',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildSportTypeOptions(),
            const SizedBox(height: 24),

            // 超时时间设置
            const Text(
              '断连超时时间',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '当蓝牙断开超过此时间，设备会自动退出运动模式',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            _buildTimeoutSlider(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () => widget.onConfirm(_selectedType, _timeoutHours),
          child: const Text('启动'),
        ),
      ],
    );
  }

  /// 构建运动类型选项
  Widget _buildSportTypeOptions() {
    return Column(
      children: SportType.values.map((type) {
        return RadioListTile<SportType>(
          value: type,
          groupValue: _selectedType,
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedType = value;
              });
            }
          },
          title: Text(type.displayName),
          dense: true,
          contentPadding: EdgeInsets.zero,
        );
      }).toList(),
    );
  }

  /// 构建超时时间滑块
  Widget _buildTimeoutSlider() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_timeoutHours.toStringAsFixed(1)} 小时',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            Text(
              '(${(_timeoutHours * 60).toInt()} 分钟)',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        Slider(
          value: _timeoutHours,
          min: 0.5,
          max: 8.0,
          divisions: 15, // 0.5 小时为单位
          label: '${_timeoutHours.toStringAsFixed(1)} 小时',
          onChanged: (value) {
            setState(() {
              _timeoutHours = value;
            });
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0.5 小时',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            Text(
              '8 小时',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
