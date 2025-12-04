import 'package:flutter/material.dart';

/// 重启设备卡片组件
///
/// 用于展示设备重启功能，远程触发设备重启以恢复设备状态
class RebootDeviceCard extends StatelessWidget {
  /// 是否正在执行命令
  final bool isExecutingCommand;

  /// 重启设备回调
  final VoidCallback onReboot;

  const RebootDeviceCard({
    super.key,
    required this.isExecutingCommand,
    required this.onReboot,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                const Icon(Icons.restart_alt, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  '重启设备',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 功能说明
            const Text(
              '远程触发设备重启以恢复设备状态。设备收到指令后会立即执行重启。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),

            // 重要提示
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '重要提示',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text('• 蓝牙连接会立即断开', style: TextStyle(fontSize: 11)),
                  Text('• 重启后需要重新扫描、连接和授权设备', style: TextStyle(fontSize: 11)),
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 12),
                      SizedBox(width: 4),
                      Text(
                        '用户数据和配置不会丢失',
                        style: TextStyle(fontSize: 11, color: Colors.green),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 操作按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isExecutingCommand ? null : onReboot,
                icon: const Icon(Icons.restart_alt),
                label: const Text('重启设备'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
