import 'package:flutter/material.dart';

/// 设备操作卡片
///
/// 显示设备授权状态和提供设备状态查询操作
///
/// 注意：授权已内置在 connect() 方法中，此卡片主要用于状态查询
class AuthorizationCard extends StatelessWidget {
  final bool isAuthorized;
  final bool isAuthorizing;
  final bool isQueryingStatus;
  final VoidCallback? onQueryStatus;

  const AuthorizationCard({
    super.key,
    required this.isAuthorized,
    required this.isAuthorizing,
    required this.isQueryingStatus,
    this.onQueryStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '设备操作',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (isAuthorized)
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text(
                        '就绪',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (isAuthorized)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '设备已就绪，可以查询状态和使用设备功能',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: isQueryingStatus ? null : onQueryStatus,
                    icon: isQueryingStatus
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.query_stats),
                    label: Text(isQueryingStatus ? '查询中...' : '查询设备状态'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
