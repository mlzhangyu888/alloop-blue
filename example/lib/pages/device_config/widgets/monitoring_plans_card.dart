import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 监测计划配置卡片
///
/// 支持查询和设置 OSA 监测计划和自适应运动监测计划
class MonitoringPlansCard extends StatefulWidget {
  final AlloopDevice device;
  final bool isExecutingCommand;
  final VoidCallback onExecutionStart;
  final void Function(String successMessage) onExecutionEnd;
  final void Function(String errorMessage) onError;

  const MonitoringPlansCard({
    super.key,
    required this.device,
    required this.isExecutingCommand,
    required this.onExecutionStart,
    required this.onExecutionEnd,
    required this.onError,
  });

  @override
  State<MonitoringPlansCard> createState() => _MonitoringPlansCardState();
}

class _MonitoringPlansCardState extends State<MonitoringPlansCard> {
  OsaStatus? _osaStatus;
  AdaptiveSportsStatus? _sportsStatus;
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
                Icon(Icons.monitor_heart, color: Colors.teal, size: 20),
                const SizedBox(width: 8),
                const Text(
                  '监测计划配置',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '启动/关闭睡眠呼吸暂停监测和自适应运动监测',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // OSA 监测状态
            if (_osaStatus != null) ...[
              _buildOsaStatusInfo(),
              const SizedBox(height: 12),
            ],

            // 运动监测状态
            if (_sportsStatus != null) ...[
              _buildSportsStatusInfo(),
              const SizedBox(height: 16),
            ],

            // 查询按钮
            OutlinedButton.icon(
              onPressed: widget.isExecutingCommand || _isQuerying
                  ? null
                  : _handleQueryStatus,
              icon: _isQuerying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search, size: 18),
              label: const Text('查询监测状态'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 12),

            // OSA 监测控制
            _buildOsaControls(),
            const SizedBox(height: 12),

            // 运动监测控制
            _buildSportsControls(),
          ],
        ),
      ),
    );
  }

  /// 构建 OSA 状态信息
  Widget _buildOsaStatusInfo() {
    final status = _osaStatus!;
    final isEnabled = status.isMonitoring;
    final color = isEnabled ? Colors.teal : Colors.grey;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        children: [
          Icon(
            isEnabled ? Icons.nights_stay : Icons.cancel,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OSA 监测计划: ${status.getStatusName()}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color.shade900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status == OsaStatus.pendingClose
                      ? '等待用户醒来后自动关闭（睡眠保护）'
                      : isEnabled
                      ? '睡眠呼吸暂停监测已启动'
                      : '未启动',
                  style: TextStyle(color: color.shade700, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建运动监测状态信息
  Widget _buildSportsStatusInfo() {
    final status = _sportsStatus!;
    final isEnabled = status.isEnabled;
    final color = isEnabled ? Colors.orange : Colors.grey;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        children: [
          Icon(
            isEnabled ? Icons.directions_run : Icons.cancel,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '运动监测计划: ${status.getStatusName()}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color.shade900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isEnabled ? '自动识别健走、跑步、骑行等运动' : '未启动',
                  style: TextStyle(color: color.shade700, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建 OSA 监测控制按钮
  Widget _buildOsaControls() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed:
                widget.isExecutingCommand ||
                    (_osaStatus != null && _osaStatus!.isMonitoring)
                ? null
                : () => _handleSetOsaMonitoring(true),
            icon: const Icon(Icons.nights_stay, size: 18),
            label: const Text('启动 OSA 监测'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed:
                widget.isExecutingCommand ||
                    (_osaStatus != null && !_osaStatus!.isMonitoring)
                ? null
                : () => _showCloseOsaDialog(),
            icon: const Icon(Icons.cancel, size: 18),
            label: const Text('关闭 OSA 监测'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建运动监测控制按钮
  Widget _buildSportsControls() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed:
                widget.isExecutingCommand ||
                    (_sportsStatus != null && _sportsStatus!.isEnabled)
                ? null
                : () => _handleSetSportsMonitoring(true),
            icon: const Icon(Icons.directions_run, size: 18),
            label: const Text('启动运动监测'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed:
                widget.isExecutingCommand ||
                    (_sportsStatus != null && !_sportsStatus!.isEnabled)
                ? null
                : () => _handleSetSportsMonitoring(false),
            icon: const Icon(Icons.cancel, size: 18),
            label: const Text('关闭运动监测'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  /// 显示关闭 OSA 对话框
  Future<void> _showCloseOsaDialog() async {
    final forceClose = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.nights_stay, color: Colors.teal),
            SizedBox(width: 8),
            Text('关闭 OSA 监测'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('请选择关闭方式：'),
            SizedBox(height: 12),
            Text('• 安全关闭：等待用户醒来后自动关闭（推荐）'),
            Text('• 立即关闭：立即终止监测（不推荐）'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('安全关闭'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('立即关闭'),
          ),
        ],
      ),
    );

    if (forceClose != null) {
      await _handleSetOsaMonitoring(false, forceClose: forceClose);
    }
  }

  /// 处理查询监测状态
  Future<void> _handleQueryStatus() async {
    setState(() => _isQuerying = true);

    try {
      final osaStatus = await widget.device.getOsaMonitoringStatus();
      final sportsStatus = await widget.device.getSportsMonitoringStatus();

      setState(() {
        _osaStatus = osaStatus;
        _sportsStatus = sportsStatus;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('监测状态查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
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

  /// 处理设置 OSA 监测
  Future<void> _handleSetOsaMonitoring(
    bool enable, {
    bool forceClose = false,
  }) async {
    widget.onExecutionStart();

    try {
      await widget.device.setOsaMonitoring(
        enable: enable,
        forceClose: forceClose,
      );

      // 重新查询状态
      final osaStatus = await widget.device.getOsaMonitoringStatus();
      setState(() => _osaStatus = osaStatus);

      final message = enable
          ? 'OSA 监测已启动'
          : forceClose
          ? 'OSA 监测已立即关闭'
          : 'OSA 监测已设置为安全关闭';
      widget.onExecutionEnd(message);
    } on AlloopProtocolException catch (e) {
      widget.onError('设置失败: ${e.message}');
    } catch (e) {
      widget.onError('设置失败: $e');
    }
  }

  /// 处理设置运动监测
  Future<void> _handleSetSportsMonitoring(bool enable) async {
    widget.onExecutionStart();

    try {
      await widget.device.setSportsMonitoring(enable);

      // 重新查询状态
      final sportsStatus = await widget.device.getSportsMonitoringStatus();
      setState(() => _sportsStatus = sportsStatus);

      final message = enable ? '运动监测已启动' : '运动监测已关闭';
      widget.onExecutionEnd(message);
    } on AlloopProtocolException catch (e) {
      widget.onError('设置失败: ${e.message}');
    } catch (e) {
      widget.onError('设置失败: $e');
    }
  }
}
