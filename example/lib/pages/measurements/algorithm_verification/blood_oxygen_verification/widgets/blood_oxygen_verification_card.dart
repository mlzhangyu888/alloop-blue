import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 血氧算法验证数据卡片（工厂模式专用）
///
/// 显示设备在工厂模式下上传的血氧算法验证数据
class BloodOxygenVerificationCard extends StatelessWidget {
  final AlloopDevice device;

  const BloodOxygenVerificationCard({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Row(
              children: [
                Icon(Icons.air, color: Colors.blue[400]),
                const SizedBox(width: 8),
                const Text(
                  '血氧验证数据',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // 血氧验证数据
            StreamBuilder<VerificationSpo2Data>(
              stream: device.getVerificationSpo2Stream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text(
                        '等待血氧验证数据...\n请启动血氧算法验证测量',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                return _buildBloodOxygenData(data);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 构建血氧验证数据详情
  Widget _buildBloodOxygenData(VerificationSpo2Data data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        children: [
          _buildDataRow(
            icon: Icons.air,
            label: '血氧',
            value: '${data.spo2}%',
            valueColor: Colors.blue,
          ),
          const Divider(height: 16),
          _buildDataRow(
            icon: Icons.info_outline,
            label: '测量结果',
            value: data.measurementSuccess ? '成功' : '失败',
            valueColor: data.measurementSuccess ? Colors.green : Colors.red,
          ),
          _buildDataRow(
            icon: Icons.sync,
            label: '时间同步',
            value: data.timeSync ? '已同步' : '未同步',
            valueColor: data.timeSync ? Colors.green : Colors.orange,
          ),
        ],
      ),
    );
  }

  /// 构建数据行
  Widget _buildDataRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: valueColor,
                fontSize: 14,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
