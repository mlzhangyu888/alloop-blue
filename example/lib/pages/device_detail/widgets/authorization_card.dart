import 'package:flutter/material.dart';

/// 授权卡片
///
/// 显示设备授权状态和提供授权/查询操作按钮
class AuthorizationCard extends StatelessWidget {
  final bool isAuthorized;
  final bool isAuthorizing;
  final bool isQueryingStatus;
  final VoidCallback? onAuthorize;
  final VoidCallback? onQueryStatus;

  const AuthorizationCard({
    super.key,
    required this.isAuthorized,
    required this.isAuthorizing,
    required this.isQueryingStatus,
    this.onAuthorize,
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
                  '设备授权',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (isAuthorized)
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text(
                        '已授权',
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
            if (!isAuthorized)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isAuthorizing ? null : onAuthorize,
                  icon: isAuthorizing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.vpn_key),
                  label: Text(isAuthorizing ? '授权中...' : '授权设备'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            if (isAuthorized)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '设备已完成授权，可以开始使用设备功能',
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
