import 'package:flutter/material.dart';

/// 连接状态卡片
///
/// 显示设备连接状态和提供连接操作按钮
/// 连接成功后，卡片可点击查看授权响应详情
class ConnectionCard extends StatelessWidget {
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback? onConnect;
  final VoidCallback? onTapDetail;

  const ConnectionCard({
    super.key,
    required this.isConnected,
    required this.isConnecting,
    this.onConnect,
    this.onTapDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: isConnected ? onTapDetail : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    '连接状态',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Icon(
                    isConnected
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_disabled,
                    color: isConnected ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isConnected ? '已连接' : '未连接',
                    style: TextStyle(
                      color: isConnected ? Colors.green : Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 未连接状态：显示连接按钮
              if (!isConnected)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '点击连接按钮开始：\n• BLE 连接\n• 设备授权\n• 工作模式设置\n• 状态监听',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: isConnecting ? null : onConnect,
                      icon: isConnecting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.flash_on),
                      label: Text(isConnecting ? '初始化中...' : '连接并初始化设备'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),

              // 已连接状态：显示点击查看详情提示
              if (isConnected)
                Row(
                  children: [
                    Icon(Icons.verified_user, color: Colors.green[700], size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      '授权成功',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(
                          '点击查看详情',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: Colors.blue[700],
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
