import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'sport_mode_dialog.dart';

/// 正常模式测量卡片
///
/// 提供正常模式下的测量控制功能：
/// - 启动心率测量
/// - 启动血氧测量
/// - 启动运动模式（需要配置运动类型和超时时间）
/// - 启动 OSAS 监测
/// - 停止测量
class NormalModeCard extends StatelessWidget {
  final bool isExecutingCommand;
  final bool isMeasuring;
  final VoidCallback onStartHeartRate;
  final VoidCallback onStartBloodOxygen;
  final Function(SportType type, double timeoutHours) onStartSportMode;
  final VoidCallback onStartOsas;
  final VoidCallback onStopMeasurement;

  const NormalModeCard({
    super.key,
    required this.isExecutingCommand,
    required this.isMeasuring,
    required this.onStartHeartRate,
    required this.onStartBloodOxygen,
    required this.onStartSportMode,
    required this.onStartOsas,
    required this.onStopMeasurement,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            const Row(
              children: [
                Icon(Icons.health_and_safety, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  '正常模式测量',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // 心率测量
            _buildMeasurementButton(
              icon: Icons.favorite,
              iconColor: Colors.red,
              label: '心率测量',
              description: '实时监测心率数据',
              onPressed: isExecutingCommand ? null : onStartHeartRate,
            ),
            const SizedBox(height: 12),

            // 血氧测量
            _buildMeasurementButton(
              icon: Icons.air,
              iconColor: Colors.blue,
              label: '血氧测量',
              description: '实时监测血氧饱和度',
              onPressed: isExecutingCommand ? null : onStartBloodOxygen,
            ),
            const SizedBox(height: 12),

            // 运动模式
            _buildMeasurementButton(
              icon: Icons.directions_run,
              iconColor: Colors.orange,
              label: '运动模式',
              description: '支持跑步、步行、骑行等',
              onPressed: isExecutingCommand
                  ? null
                  : () => _showSportModeDialog(context),
            ),
            const SizedBox(height: 12),

            // OSAS 监测
            _buildMeasurementButton(
              icon: Icons.bedtime,
              iconColor: Colors.purple,
              label: 'OSAS 监测',
              description: '睡眠呼吸暂停综合症监测',
              onPressed: isExecutingCommand ? null : onStartOsas,
            ),
            const SizedBox(height: 16),

            // 停止测量按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isExecutingCommand || !isMeasuring
                    ? null
                    : onStopMeasurement,
                icon: const Icon(Icons.stop_circle),
                label: const Text('停止测量'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade400,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  disabledBackgroundColor: Colors.grey.shade300,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeasurementButton({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String description,
    required VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
          color: onPressed == null ? Colors.grey.shade50 : Colors.white,
        ),
        child: Row(
          children: [
            // 图标
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),

            // 标签和描述
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: onPressed == null ? Colors.grey : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),

            // 箭头
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: onPressed == null ? Colors.grey.shade300 : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  /// 显示运动模式配置对话框
  void _showSportModeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => SportModeDialog(
        onConfirm: (type, timeoutHours) {
          Navigator.of(context).pop();
          onStartSportMode(type, timeoutHours);
        },
      ),
    );
  }
}
