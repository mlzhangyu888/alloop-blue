import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 设备状态卡片
///
/// 显示设备状态查询结果和实时监听数据
class DeviceStatusCard extends StatelessWidget {
  final DeviceStatus status;
  final bool isMonitoring;
  final bool isQueryingStatus;
  final DateTime? lastStatusUpdateTime;
  final VoidCallback? onRefresh;

  const DeviceStatusCard({
    super.key,
    required this.status,
    required this.isMonitoring,
    required this.isQueryingStatus,
    this.lastStatusUpdateTime,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '设备状态',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                // 实时监听指示器
                if (isMonitoring)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fiber_manual_record,
                          color: Colors.green,
                          size: 8,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '实时监听',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: isQueryingStatus ? null : onRefresh,
                  tooltip: '刷新',
                ),
              ],
            ),
            // 最后更新时间
            if (lastStatusUpdateTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  '最后更新: ${_formatUpdateTime(lastStatusUpdateTime!)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),

            // 基础状态
            _buildInfoRow('电池电量', '${status.batteryLevel}%'),
            _buildInfoRow('设备状态', _getDeviceStateText(status.deviceState)),
            _buildInfoRow('电池电压', '${status.voltage} mV'),

            const Divider(height: 24),
            const Text(
              '运动与温度',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('当日步数', '${status.steps} 步'),
            _buildInfoRow(
              '体温 A',
              status.tempA != null
                  ? '${status.tempA!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 B',
              status.tempB != null
                  ? '${status.tempB!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 C',
              status.tempC != null
                  ? '${status.tempC!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 D',
              status.tempD != null
                  ? '${status.tempD!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),

            const Divider(height: 24),
            const Text(
              '历史数据标志',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('心率血氧', status.hasHeartRateHistory ? '有待同步数据' : '无'),
            _buildInfoRow('活动数据', status.hasActivityHistory ? '有待同步数据' : '无'),
            _buildInfoRow('运动数据', status.hasSportsHistory ? '有待同步数据' : '无'),
            _buildInfoRow('离线 OSA', status.hasOfflineOsa ? '有待同步数据' : '无'),

            ...[
              const Divider(height: 24),
              const Text(
                '充电仓状态',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildInfoRow('充电仓电量', '${status.chargerStatus.batteryLevel}%'),
              _buildInfoRow(
                '充电仓状态',
                (status.chargerStatus.isCharging) ? '充电中' : '未充电',
              ),
            ],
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

  /// 获取设备状态文本
  String _getDeviceStateText(DeviceState state) {
    switch (state) {
      case DeviceState.bind:
        return '待绑定';
      case DeviceState.idle:
        return '空闲';
      case DeviceState.wearing:
        return '佩戴中';
      case DeviceState.measuring:
        return '测量中';
      case DeviceState.inbox:
        return '在充电仓';
      case DeviceState.factory_:
        return '工厂模式';
      case DeviceState.sports:
        return '运动模式';
      case DeviceState.sleep:
        return '睡眠状态';
    }
  }

  /// 格式化更新时间
  String _formatUpdateTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}秒前';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}小时前';
    } else {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }
}
