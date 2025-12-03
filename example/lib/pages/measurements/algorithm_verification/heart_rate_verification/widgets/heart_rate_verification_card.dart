import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 心率算法验证数据卡片（工厂模式专用）
///
/// 显示设备在工厂模式下上传的心率算法验证数据
class HeartRateVerificationCard extends StatelessWidget {
  final AlloopDevice device;

  const HeartRateVerificationCard({super.key, required this.device});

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
                Icon(Icons.favorite, color: Colors.red[400]),
                const SizedBox(width: 8),
                const Text(
                  '心率验证数据',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // 心率验证数据
            StreamBuilder<VerificationHrData>(
              stream: device.getVerificationHrStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text(
                        '等待心率验证数据...\n请启动心率算法验证测量',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                return _buildHeartRateData(data);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 构建心率验证数据详情
  Widget _buildHeartRateData(VerificationHrData data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Column(
        children: [
          _buildDataRow(
            icon: Icons.favorite,
            label: '心率',
            value: '${data.hr} bpm',
            valueColor: Colors.red,
          ),
          _buildDataRow(
            icon: Icons.show_chart,
            label: 'HRV',
            value: data.hrv.toString(),
          ),
          _buildDataRow(
            icon: Icons.air,
            label: '呼吸率',
            value: '${data.resprate}/min',
          ),
          _buildDataRow(
            icon: Icons.directions_walk,
            label: '活动当量',
            value: data.actiCount.toString(),
          ),
          _buildDataRow(
            icon: Icons.category,
            label: '活动类型',
            value: data.item2p5.toString(),
          ),
          const Divider(height: 16),
          _buildDataRow(
            icon: Icons.info_outline,
            label: '测量结果',
            value: data.measurementSuccess ? '成功' : '失败',
            valueColor: data.measurementSuccess ? Colors.green : Colors.red,
          ),
          _buildDataRow(
            icon: Icons.light_mode,
            label: '信号来源',
            value: data.isGreenLight ? '绿光' : '红光红外',
          ),
          _buildDataRow(
            icon: Icons.speed,
            label: '置信度',
            value: '${data.confidence}/15',
            valueColor: _getConfidenceColor(data.confidence),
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

  /// 根据置信度获取颜色
  Color _getConfidenceColor(int conf) {
    if (conf >= 12) return Colors.green;
    if (conf >= 8) return Colors.orange;
    return Colors.red;
  }
}
