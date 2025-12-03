import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 实时测量结果卡片
///
/// 显示设备主动推送的实时心率和血氧测量结果
class MeasurementResultCard extends StatelessWidget {
  final AlloopDevice device;

  const MeasurementResultCard({super.key, required this.device});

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
                Icon(Icons.favorite, color: Colors.red[400]),
                const SizedBox(width: 8),
                const Text(
                  '实时测量结果',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // StreamBuilder 监听实时测量结果
            StreamBuilder<MeasurementResult>(
              stream: device.getMeasurementResultStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        '等待测量数据...\n\n请先点击上方"开始测量"按钮启动心率测量',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                final result = snapshot.data!;

                // 根据测量类型显示不同的UI
                if (result.type == 0x00) {
                  // 心率测量结果
                  return _buildHeartRateResult(result);
                } else if (result.type == 0x01) {
                  // 血氧测量结果
                  return _buildBloodOxygenResult(result);
                } else {
                  return Text('未知测量类型: 0x${result.type.toRadixString(16)}');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 构建心率测量结果
  Widget _buildHeartRateResult(MeasurementResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 心率值
        _buildDataRow(
          icon: Icons.favorite,
          label: '心率',
          value: result.hr != null ? '${result.hr} bpm' : '--',
          valueColor: result.hr != null ? Colors.red : Colors.grey,
        ),
        const SizedBox(height: 8),

        // 测量信息
        _buildDataRow(
          icon: Icons.info_outline,
          label: '测量结果',
          value: result.measurementSuccess == true ? '成功' : '失败',
          valueColor: result.measurementSuccess == true
              ? Colors.green
              : Colors.red,
        ),
        const SizedBox(height: 8),

        // 信号来源
        _buildDataRow(
          icon: Icons.light_mode,
          label: '信号来源',
          value: result.isGreenLight == true ? '绿光' : '红光红外',
        ),
        const SizedBox(height: 8),

        // 置信度
        _buildDataRow(
          icon: Icons.speed,
          label: '置信度',
          value: '${result.confidence}/15',
          valueColor: _getConfidenceColor(result.confidence),
        ),

        // HRV 数据（如果有）
        if (result.hrvVlf != null ||
            result.hrvLf != null ||
            result.hrvHf != null)
          ..._buildHrvData(result),

        // 8Hz 心率数据（如果有）
        if (result.hz8Hr != null) ...[
          const Divider(height: 24),
          const Text('8Hz 心率数据', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildDataRow(
            icon: Icons.graphic_eq,
            label: '8Hz 心率',
            value: '${result.hz8Hr} bpm',
          ),
          if (result.hz8HrConf != null)
            _buildDataRow(
              icon: Icons.check_circle_outline,
              label: '置信度',
              value: '${result.hz8HrConf}',
            ),
        ],
      ],
    );
  }

  /// 构建 HRV 数据
  List<Widget> _buildHrvData(MeasurementResult result) {
    return [
      const Divider(height: 24),
      const Text('HRV 数据', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (result.hrvVlf != null)
        _buildDataRow(
          icon: Icons.show_chart,
          label: 'VLF (极低频)',
          value: result.hrvVlf!.toStringAsFixed(2),
        ),
      if (result.hrvLf != null)
        _buildDataRow(
          icon: Icons.show_chart,
          label: 'LF (低频)',
          value: result.hrvLf!.toStringAsFixed(2),
        ),
      if (result.hrvHf != null)
        _buildDataRow(
          icon: Icons.show_chart,
          label: 'HF (高频)',
          value: result.hrvHf!.toStringAsFixed(2),
        ),
      if (result.hrvRr1 != null)
        _buildDataRow(
          icon: Icons.timeline,
          label: 'RR间期1',
          value: result.hrvRr1!.toStringAsFixed(2),
        ),
      if (result.hrvRr2 != null)
        _buildDataRow(
          icon: Icons.timeline,
          label: 'RR间期2',
          value: result.hrvRr2!.toStringAsFixed(2),
        ),
    ];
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

  /// 根据置信度获取颜色
  Color _getConfidenceColor(int? conf) {
    if (conf == null) return Colors.grey;
    if (conf >= 12) return Colors.green;
    if (conf >= 8) return Colors.orange;
    return Colors.red;
  }
}
