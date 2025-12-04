import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 测量间隔配置卡片
///
/// 支持查询和切换测量间隔模式（正常模式 vs 节能模式）
class MeasurementIntervalCard extends StatefulWidget {
  final AlloopDevice device;
  final bool isExecutingCommand;
  final VoidCallback onExecutionStart;
  final void Function(String successMessage) onExecutionEnd;
  final void Function(String errorMessage) onError;

  const MeasurementIntervalCard({
    super.key,
    required this.device,
    required this.isExecutingCommand,
    required this.onExecutionStart,
    required this.onExecutionEnd,
    required this.onError,
  });

  @override
  State<MeasurementIntervalCard> createState() =>
      _MeasurementIntervalCardState();
}

class _MeasurementIntervalCardState extends State<MeasurementIntervalCard> {
  MeasurementInterval? _currentInterval;
  bool _isQuerying = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 卡片标题
            Row(
              children: [
                Icon(Icons.timer, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                const Text(
                  '测量间隔配置',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '切换测量间隔模式，在数据密度和续航时间之间做出权衡',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // 当前间隔显示
            if (_currentInterval != null) ...[
              _buildCurrentIntervalInfo(),
              const SizedBox(height: 16),
            ],

            // 操作按钮
            Row(
              children: [
                // 查询按钮
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.isExecutingCommand || _isQuerying
                        ? null
                        : _handleQueryInterval,
                    icon: _isQuerying
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search, size: 18),
                    label: const Text('查询当前'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // 切换到正常模式按钮
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.isExecutingCommand ||
                            _currentInterval == MeasurementInterval.normal
                        ? null
                        : () => _handleSetInterval(MeasurementInterval.normal),
                    icon: const Icon(Icons.speed, size: 18),
                    label: const Text('正常模式'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // 切换到节能模式按钮
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.isExecutingCommand ||
                            _currentInterval == MeasurementInterval.eco
                        ? null
                        : () => _handleSetInterval(MeasurementInterval.eco),
                    icon: const Icon(Icons.eco, size: 18),
                    label: const Text('节能模式'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),

            // 模式对比说明
            const SizedBox(height: 16),
            _buildModeComparison(),
          ],
        ),
      ),
    );
  }

  /// 构建当前间隔信息
  Widget _buildCurrentIntervalInfo() {
    final isNormal = _currentInterval == MeasurementInterval.normal;
    final color = isNormal ? Colors.blue : Colors.green;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        children: [
          Icon(isNormal ? Icons.speed : Icons.eco, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '当前模式: ${isNormal ? "正常模式" : "节能模式"}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color.shade900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isNormal
                      ? '2.5min心率 + 5min血氧，续航 3-5 天'
                      : '15min心率 + 30min血氧，续航 7-10 天',
                  style: TextStyle(color: color.shade700, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建模式对比说明
  Widget _buildModeComparison() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '模式对比',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          _buildComparisonRow('正常模式', '2.5min心率 + 5min血氧', '3-5天',
              Colors.blue),
          const SizedBox(height: 4),
          _buildComparisonRow('节能模式', '15min心率 + 30min血氧', '7-10天',
              Colors.green),
        ],
      ),
    );
  }

  /// 构建对比行
  Widget _buildComparisonRow(
    String mode,
    String interval,
    String battery,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '$mode: $interval，续航 $battery',
            style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
          ),
        ),
      ],
    );
  }

  /// 处理查询间隔
  Future<void> _handleQueryInterval() async {
    setState(() => _isQuerying = true);

    try {
      final interval = await widget.device.getMeasurementInterval();

      setState(() {
        _currentInterval = interval;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '当前模式: ${interval == MeasurementInterval.normal ? "正常模式" : "节能模式"}',
            ),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('查询失败: $e');
    }
  }

  /// 处理设置间隔
  Future<void> _handleSetInterval(MeasurementInterval interval) async {
    widget.onExecutionStart();

    try {
      await widget.device.setMeasurementInterval(interval);

      setState(() => _currentInterval = interval);

      final modeName = interval == MeasurementInterval.normal ? '正常模式' : '节能模式';
      widget.onExecutionEnd('已切换到$modeName');
    } on AlloopProtocolException catch (e) {
      widget.onError('设置失败: ${e.message}');
    } catch (e) {
      widget.onError('设置失败: $e');
    }
  }
}
