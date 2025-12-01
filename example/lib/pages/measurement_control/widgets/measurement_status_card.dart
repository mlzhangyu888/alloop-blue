import 'package:flutter/material.dart';

/// 测量状态卡片
///
/// 显示当前测量状态，包括：
/// - 测量类型
/// - 开始时间
/// - 持续时间（实时更新）
class MeasurementStatusCard extends StatefulWidget {
  final String? currentMeasurementType;
  final DateTime? measurementStartTime;
  final bool isExecutingCommand;

  const MeasurementStatusCard({
    super.key,
    required this.currentMeasurementType,
    required this.measurementStartTime,
    required this.isExecutingCommand,
  });

  @override
  State<MeasurementStatusCard> createState() => _MeasurementStatusCardState();
}

class _MeasurementStatusCardState extends State<MeasurementStatusCard> {
  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMeasuring = widget.currentMeasurementType != null;
    final startTime = widget.measurementStartTime;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Row(
              children: [
                Icon(
                  isMeasuring ? Icons.play_circle : Icons.info_outline,
                  color: isMeasuring ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                const Text(
                  '当前测量状态',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // 测量类型
            _buildInfoRow(
              icon: Icons.medical_services,
              label: '测量类型',
              value: widget.currentMeasurementType ?? '无',
              valueColor: isMeasuring ? Colors.green : Colors.grey,
            ),
            const SizedBox(height: 12),

            // 开始时间
            if (isMeasuring && startTime != null) ...[
              _buildInfoRow(
                icon: Icons.access_time,
                label: '开始时间',
                value: '${startTime.hour.toString().padLeft(2, '0')}:'
                    '${startTime.minute.toString().padLeft(2, '0')}:'
                    '${startTime.second.toString().padLeft(2, '0')}',
              ),
              const SizedBox(height: 12),

              // 持续时间（实时更新）
              StreamBuilder(
                stream: Stream.periodic(const Duration(seconds: 1)),
                builder: (context, snapshot) {
                  final duration = DateTime.now().difference(startTime);
                  return _buildInfoRow(
                    icon: Icons.timer,
                    label: '持续时间',
                    value: _formatDuration(duration),
                    valueColor: Colors.blue,
                  );
                },
              ),
            ],

            // 命令执行中提示
            if (widget.isExecutingCommand) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '正在执行命令...',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}
