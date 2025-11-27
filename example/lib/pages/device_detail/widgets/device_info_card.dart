import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 设备信息卡片
///
/// 显示设备基本信息：名称、ID、信号强度
class DeviceInfoCard extends StatelessWidget {
  final AlloopDevice device;

  const DeviceInfoCard({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设备信息',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('设备名称', device.name.isEmpty ? '未命名设备' : device.name),
            _buildInfoRow('设备 ID', device.id),
            _buildInfoRow('信号强度', '${device.rssi} dBm'),
          ],
        ),
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
