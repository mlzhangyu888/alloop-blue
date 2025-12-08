import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 设备信息横幅
class DeviceInfoBanner extends StatelessWidget {
  final AlloopDevice device;
  final String? warningMessage;

  const DeviceInfoBanner({
    super.key,
    required this.device,
    this.warningMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = device.isConnected;
    final bannerColor = isConnected ? Colors.blue : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bannerColor.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bannerColor.shade200),
      ),
      child: Row(
        children: [
          Icon(
            isConnected ? Icons.devices : Icons.warning_amber,
            color: bannerColor.shade700,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '当前设备: ${device.id}',
                  style: TextStyle(
                    color: bannerColor.shade900,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isConnected ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isConnected ? '已连接' : '未连接',
                      style: TextStyle(
                        color: bannerColor.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (warningMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    warningMessage!,
                    style: TextStyle(color: bannerColor.shade700, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}