import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 血氧测量结果卡片
///
/// 显示设备主动推送的实时血氧测量结果
class BloodOxygenResultCard extends StatelessWidget {
  final AlloopDevice device;

  const BloodOxygenResultCard({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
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
                  '实时血氧测量结果',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // StreamBuilder 监听实时测量结果（只显示血氧）
            StreamBuilder<MeasurementResult>(
              stream: device.getMeasurementResultStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        '等待测量数据...\n\n请先点击上方"开始测量"按钮启动血氧测量',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                final result = snapshot.data!;

                // 只显示血氧测量结果（type == 0x01）
                if (result.type == 0x01) {
                  return _buildBloodOxygenResult(result);
                } else {
                  return const Text('当前不是血氧测量数据');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 构建血氧测量结果
  Widget _buildBloodOxygenResult(MeasurementResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 血氧值
        _buildDataRow(
          icon: Icons.air,
          label: '血氧',
          value: result.spo2 != null ? '${result.spo2}%' : '--',
          valueColor: result.spo2 != null ? Colors.blue : Colors.grey,
        ),
        const SizedBox(height: 8),

        // 测量结果
        _buildDataRow(
          icon: Icons.info_outline,
          label: '测量结果',
          value: result.spo2MeasurementSuccess == true ? '成功' : '失败',
          valueColor: result.spo2MeasurementSuccess == true
              ? Colors.green
              : Colors.red,
        ),
        const SizedBox(height: 8),

        // AC/DC 数据
        if (result.acIr != null)
          _buildDataRow(
            icon: Icons.trending_up,
            label: 'AC (红外)',
            value: result.acIr.toString(),
          ),
        if (result.piIr != null)
          _buildDataRow(
            icon: Icons.show_chart,
            label: 'PI (红外)',
            value: result.piIr.toString(),
          ),
        if (result.acRl != null)
          _buildDataRow(
            icon: Icons.trending_up,
            label: 'AC (红光)',
            value: result.acRl.toString(),
          ),
        if (result.piRl != null)
          _buildDataRow(
            icon: Icons.show_chart,
            label: 'PI (红光)',
            value: result.piRl.toString(),
          ),
      ],
    );
  }

  /// 构建数据行
  Widget _buildDataRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(color: Colors.grey)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: valueColor),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
