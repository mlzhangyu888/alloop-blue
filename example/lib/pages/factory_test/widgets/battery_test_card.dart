import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 电量测试卡片组件
///
/// 用于展示电量测试功能，包含三种测试模式：
/// - 获取当前电量信息（安全）
/// - ADC 电压校准（危险）
/// - 设置充电电流（危险）
class BatteryTestCard extends StatelessWidget {
  /// 是否正在执行命令
  final bool isExecutingCommand;

  /// 电量测试结果
  final BatteryTestResponse? result;

  /// 错误消息
  final String? errorMessage;

  /// 获取电量信息回调
  final VoidCallback onGetBatteryInfo;

  /// 启动 ADC 校准回调
  final VoidCallback onStartADCCalibration;

  /// 设置充电电流回调
  final VoidCallback onSetChargingCurrent;

  const BatteryTestCard({
    super.key,
    required this.isExecutingCommand,
    this.result,
    this.errorMessage,
    required this.onGetBatteryInfo,
    required this.onStartADCCalibration,
    required this.onSetChargingCurrent,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                const Icon(Icons.battery_charging_full, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  '电量测试',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 测试按钮组
            _buildActionButtons(),
            const SizedBox(height: 16),

            // 结果展示区
            if (result != null) _buildResultSection(context),

            // 错误消息展示
            if (errorMessage != null) _buildErrorSection(),

            // 加载状态提示
            if (isExecutingCommand) _buildLoadingSection(),
          ],
        ),
      ),
    );
  }

  /// 构建测试按钮组
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 安全按钮：获取电量信息
        ElevatedButton.icon(
          onPressed: isExecutingCommand ? null : onGetBatteryInfo,
          icon: const Icon(Icons.info_outline),
          label: const Text('获取电量信息'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),

        // 危险按钮：ADC 校准
        OutlinedButton.icon(
          onPressed: isExecutingCommand ? null : onStartADCCalibration,
          icon: const Icon(Icons.warning_amber, color: Colors.orange),
          label: const Text('ADC 校准 ⚠️'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: const BorderSide(color: Colors.orange),
          ),
        ),
        const SizedBox(height: 8),

        // 危险按钮：设置充电电流
        OutlinedButton.icon(
          onPressed: isExecutingCommand ? null : onSetChargingCurrent,
          icon: const Icon(Icons.warning_amber, color: Colors.deepOrange),
          label: const Text('设置充电电流 ⚠️'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.deepOrange,
            side: const BorderSide(color: Colors.deepOrange),
          ),
        ),
      ],
    );
  }

  /// 构建结果展示区
  Widget _buildResultSection(BuildContext context) {
    final res = result!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: res.isSuccess ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: res.isSuccess ? Colors.green : Colors.red,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 状态指示器
          Row(
            children: [
              Icon(
                res.isSuccess ? Icons.check_circle : Icons.error,
                color: res.isSuccess ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                res.isSuccess ? '测试成功' : '测试失败',
                style: TextStyle(
                  color: res.isSuccess ? Colors.green.shade900 : Colors.red.shade900,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                'Status: 0x${res.status.toRadixString(16).padLeft(2, '0').toUpperCase()}',
                style: TextStyle(
                  color: res.isSuccess ? Colors.green.shade700 : Colors.red.shade700,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const Divider(height: 16),

          // 电量信息
          if (res.isSuccess) ...[
            _buildInfoRow('ADC 值', res.adData.toString(), Icons.analytics),
            const SizedBox(height: 8),
            _buildInfoRow(
              '电池电压',
              '${res.voltage} mV (${res.voltageInVolts.toStringAsFixed(2)} V)',
              Icons.bolt,
            ),
            const SizedBox(height: 8),

            // 电量等级 + 进度条
            Row(
              children: [
                const Icon(Icons.battery_std, size: 20, color: Colors.grey),
                const SizedBox(width: 8),
                const Text(
                  '电量等级',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Text(
                  '${res.batteryLevel}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: res.batteryLevel / 100.0,
              backgroundColor: Colors.grey.shade300,
              color: _getBatteryLevelColor(res.batteryLevel),
              minHeight: 8,
            ),
            const SizedBox(height: 12),

            // 原始数据（可展开）
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Raw Data (Debug)',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    res.rawData.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ').toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontFamily: 'monospace'),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// 构建错误消息区
  Widget _buildErrorSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              errorMessage!,
              style: TextStyle(
                color: Colors.red.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建加载状态区
  Widget _buildLoadingSection() {
    return const Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: 12),
        Text(
          '正在执行命令...',
          style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// 获取电量等级对应的颜色
  Color _getBatteryLevelColor(int level) {
    if (level > 20) {
      return Colors.green;
    } else if (level > 10) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }
}
