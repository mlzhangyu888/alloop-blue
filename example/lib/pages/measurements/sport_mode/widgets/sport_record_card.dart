import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 实时运动记录卡片
///
/// 显示设备在运动模式下主动推送的实时运动数据
class SportRecordCard extends StatefulWidget {
  final AlloopDevice device;

  const SportRecordCard({super.key, required this.device});

  @override
  State<SportRecordCard> createState() => _SportRecordCardState();
}

class _SportRecordCardState extends State<SportRecordCard> {
  // 记录历史数据用于显示趋势
  final List<SportRecord> _recentRecords = [];
  static const int _maxRecords = 10; // 保留最近10条记录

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
                Icon(Icons.directions_run, color: Colors.orange[400]),
                const SizedBox(width: 8),
                const Text(
                  '实时运动记录',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // StreamBuilder 监听实时运动记录
            StreamBuilder<SportRecord>(
              stream: widget.device.getSportRecordStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        '等待运动数据...\n\n请先点击上方"开始运动"按钮启动运动模式',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                final record = snapshot.data!;

                // 添加到历史记录
                _addToHistory(record);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 当前数据
                    _buildCurrentData(record),
                    const Divider(height: 24),

                    // 历史趋势（简单列表）
                    _buildHistoryList(),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 添加到历史记录
  void _addToHistory(SportRecord record) {
    setState(() {
      _recentRecords.insert(0, record);
      if (_recentRecords.length > _maxRecords) {
        _recentRecords.removeLast();
      }
    });
  }

  /// 构建当前数据
  Widget _buildCurrentData(SportRecord record) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '最新数据',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // 心率
        _buildDataRow(
          icon: Icons.favorite,
          label: '心率',
          value: '${record.hr} bpm',
          valueColor: Colors.red,
        ),
        const SizedBox(height: 8),

        // 步数
        _buildDataRow(
          icon: Icons.directions_walk,
          label: '步数',
          value: record.steps.toString(),
          valueColor: Colors.blue,
        ),
        const SizedBox(height: 8),

        // 活动当量
        _buildDataRow(
          icon: Icons.local_fire_department,
          label: '活动当量',
          value: record.actiCount.toString(),
          valueColor: Colors.orange,
        ),
        const SizedBox(height: 8),

        // 心率置信度
        _buildDataRow(
          icon: Icons.speed,
          label: '心率置信度',
          value: '${record.confidence}',
          valueColor: _getConfidenceColor(record.confidence),
        ),
        const SizedBox(height: 8),

        // 心率类型
        _buildDataRow(
          icon: Icons.info_outline,
          label: '心率类型',
          value: record.isPpgHr ? 'PPG 心率' : 'ACC 心率',
        ),

        // 时间戳
        const SizedBox(height: 8),
        _buildDataRow(
          icon: Icons.access_time,
          label: '时间',
          value: _formatTimestamp(record.utc),
        ),
      ],
    );
  }

  /// 构建历史记录列表
  Widget _buildHistoryList() {
    if (_recentRecords.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '最近记录',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: ListView.builder(
            itemCount: _recentRecords.length,
            itemBuilder: (context, index) {
              final record = _recentRecords[index];
              return ListTile(
                dense: true,
                leading: Icon(Icons.circle, size: 8, color: Colors.grey[400]),
                title: Text(
                  '心率 ${record.hr} bpm  |  步数 ${record.steps}',
                  style: const TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  _formatTimestamp(record.utc),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                trailing: Text(
                  record.isPpgHr ? 'PPG' : 'ACC',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              );
            },
          ),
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
  Color _getConfidenceColor(int conf) {
    if (conf >= 200) return Colors.green;
    if (conf >= 100) return Colors.orange;
    return Colors.red;
  }

  /// 格式化时间戳
  String _formatTimestamp(int utc) {
    final baseDate = DateTime(2020, 1, 1); // 协议基础时间
    final dateTime = baseDate.add(Duration(seconds: utc));
    return '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}:'
        '${dateTime.second.toString().padLeft(2, '0')}';
  }
}
