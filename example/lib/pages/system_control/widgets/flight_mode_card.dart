import 'package:flutter/material.dart';

/// 飞行模式卡片组件
///
/// 用于展示飞行模式功能，关闭设备的蓝牙和传感器，进入超低功耗模式
class FlightModeCard extends StatelessWidget {
  /// 是否正在执行命令
  final bool isExecutingCommand;

  /// 进入飞行模式回调
  final VoidCallback onEnterFlightMode;

  const FlightModeCard({
    super.key,
    required this.isExecutingCommand,
    required this.onEnterFlightMode,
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
                const Icon(Icons.flight, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  '进入飞行模式',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 功能说明
            const Text(
              '关闭设备的蓝牙和所有传感器，使设备进入超低功耗模式。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),

            // 重要提示
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: Colors.purple, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '重要提示',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text('• 蓝牙连接会立即断开', style: TextStyle(fontSize: 11)),
                  Text('• 需要物理操作才能唤醒设备', style: TextStyle(fontSize: 11)),
                  Text('• 飞行模式下无法通过蓝牙唤醒', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 唤醒方式提示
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
                    '唤醒方式',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.charging_station, size: 12),
                      SizedBox(width: 4),
                      Text('方式1: 将设备放入充电仓', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(Icons.usb, size: 12),
                      SizedBox(width: 4),
                      Text('方式2: 连接 USB 充电线', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 使用场景提示
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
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
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text('• 长途海运或空运设备', style: TextStyle(fontSize: 11)),
                  Text('• 长期存储设备', style: TextStyle(fontSize: 11)),
                  Text('• 测试功耗场景', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 操作按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isExecutingCommand ? null : onEnterFlightMode,
                icon: const Icon(Icons.flight),
                label: const Text('进入飞行模式'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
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
