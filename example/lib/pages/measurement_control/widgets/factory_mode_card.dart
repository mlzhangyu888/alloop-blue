import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 工厂模式测量卡片
///
/// 提供工厂模式下的测量验证功能（可折叠）：
/// - 血氧算法验证
/// - 心率算法验证（需要选择活动类型）
/// - 血氧免心率验证
/// - OSA 验证
class FactoryModeCard extends StatefulWidget {
  final bool isExecutingCommand;
  final bool isMeasuring;
  final VoidCallback onStartBloodOxygenVerification;
  final Function(ActivityType) onStartHeartRateVerification;
  final VoidCallback onStartBloodOxygenWithoutHR;
  final VoidCallback onStartOsaVerification;

  const FactoryModeCard({
    super.key,
    required this.isExecutingCommand,
    required this.isMeasuring,
    required this.onStartBloodOxygenVerification,
    required this.onStartHeartRateVerification,
    required this.onStartBloodOxygenWithoutHR,
    required this.onStartOsaVerification,
  });

  @override
  State<FactoryModeCard> createState() => _FactoryModeCardState();
}

class _FactoryModeCardState extends State<FactoryModeCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          // 标题栏（可点击折叠/展开）
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.factory, color: Colors.deepOrange),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '工厂模式测量',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),

          // 可折叠内容
          if (_isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 提示信息
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber, color: Colors.orange.shade700),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '工厂模式专用，用于算法验证和调试',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 血氧验证
                  _buildFactoryModeButton(
                    icon: Icons.air,
                    iconColor: Colors.blue,
                    label: '血氧算法验证',
                    description: '实时上传 PPG 和三轴数据',
                    onPressed: widget.isExecutingCommand
                        ? null
                        : widget.onStartBloodOxygenVerification,
                  ),
                  const SizedBox(height: 12),

                  // 心率验证
                  _buildFactoryModeButton(
                    icon: Icons.favorite,
                    iconColor: Colors.red,
                    label: '心率算法验证',
                    description: '需要指定活动类型',
                    onPressed: widget.isExecutingCommand
                        ? null
                        : () => _showActivityTypeDialog(context),
                  ),
                  const SizedBox(height: 12),

                  // 血氧免心率验证
                  _buildFactoryModeButton(
                    icon: Icons.opacity,
                    iconColor: Colors.cyan,
                    label: '血氧免心率验证',
                    description: '不包含心率测量',
                    onPressed: widget.isExecutingCommand
                        ? null
                        : widget.onStartBloodOxygenWithoutHR,
                  ),
                  const SizedBox(height: 12),

                  // OSA 验证
                  _buildFactoryModeButton(
                    icon: Icons.bedtime,
                    iconColor: Colors.purple,
                    label: 'OSA 验证',
                    description: '阻塞性睡眠呼吸暂停验证',
                    onPressed: widget.isExecutingCommand
                        ? null
                        : widget.onStartOsaVerification,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFactoryModeButton({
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
              child: Icon(icon, color: iconColor, size: 20),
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
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: onPressed == null ? Colors.grey : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),

            // 箭头
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: onPressed == null ? Colors.grey.shade300 : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  /// 显示活动类型选择对话框
  void _showActivityTypeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.directions_run, color: Colors.red),
            SizedBox(width: 8),
            Text('选择活动类型'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ActivityType.values.map((type) {
            return RadioListTile<ActivityType>(
              value: type,
              groupValue: null,
              onChanged: (value) {
                if (value != null) {
                  Navigator.of(context).pop();
                  widget.onStartHeartRateVerification(value);
                }
              },
              title: Text(type.displayName),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }
}
