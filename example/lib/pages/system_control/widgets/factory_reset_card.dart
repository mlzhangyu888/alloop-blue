import 'package:flutter/material.dart';

/// 恢复出厂设置卡片组件
///
/// 用于展示恢复出厂设置功能，清除设备中的所有用户数据和配置
class FactoryResetCard extends StatelessWidget {
  /// 是否正在执行命令
  final bool isExecutingCommand;

  /// 恢复出厂设置回调
  final VoidCallback onFactoryReset;

  const FactoryResetCard({
    super.key,
    required this.isExecutingCommand,
    required this.onFactoryReset,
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
                const Icon(Icons.restore, color: Colors.red),
                const SizedBox(width: 8),
                Text(
                  '恢复出厂设置',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 功能说明
            const Text(
              '清除设备中的所有用户数据和配置，将设备恢复到出厂状态。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),

            // 危险警告
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '危险操作警告',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    '• 所有用户数据将永久丢失',
                    style: TextStyle(fontSize: 11, color: Colors.red),
                  ),
                  Text(
                    '• 此操作不可逆',
                    style: TextStyle(fontSize: 11, color: Colors.red),
                  ),
                  Text(
                    '• 建议先同步历史数据到云端',
                    style: TextStyle(fontSize: 11, color: Colors.red),
                  ),
                  Text(
                    '• 恢复后需要重新绑定用户',
                    style: TextStyle(fontSize: 11, color: Colors.red),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 使用场景提示
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '适用场景',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text('• 切换用户使用', style: TextStyle(fontSize: 11)),
                  Text('• 设备转让给他人', style: TextStyle(fontSize: 11)),
                  Text('• 清除测试数据', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 操作按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isExecutingCommand ? null : onFactoryReset,
                icon: const Icon(Icons.restore),
                label: const Text('恢复出厂设置'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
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
