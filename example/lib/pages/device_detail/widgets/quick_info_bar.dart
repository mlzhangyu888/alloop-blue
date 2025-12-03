import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 设备快速信息条
///
/// 显示设备关键状态（电量、状态、温度），点击查看详情
class QuickInfoBar extends StatelessWidget {
  final AlloopDevice device;
  final VoidCallback onTapDetail;

  const QuickInfoBar({
    super.key,
    required this.device,
    required this.onTapDetail,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DeviceStatus>(
      stream: device.deviceStatusStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildPlaceholder();
        }

        final status = snapshot.data!;
        return _buildInfoBar(context, status);
      },
    );
  }

  /// 构建信息条（有数据）
  Widget _buildInfoBar(BuildContext context, DeviceStatus status) {
    return InkWell(
      onTap: onTapDetail,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue[50]!, Colors.blue[100]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue[200]!),
        ),
        child: Row(
          children: [
            // 电量图标和百分比
            _buildBatteryIcon(status.batteryLevel),
            const SizedBox(width: 4),
            Text(
              '${status.batteryLevel}%',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _getBatteryColor(status.batteryLevel),
              ),
            ),
            const SizedBox(width: 16),

            // 设备状态
            _buildStateChip(status.deviceState),
            const SizedBox(width: 16),

            // 温度
            Icon(Icons.thermostat, size: 16, color: Colors.grey[700]),
            const SizedBox(width: 4),
            Text(
              _formatTemperature(status.tempA),
              style: TextStyle(fontSize: 14, color: Colors.grey[800]),
            ),

            const Spacer(),

            // 详情按钮
            Text(
              '详情',
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue[700],
                fontWeight: FontWeight.w500,
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.blue[700], size: 20),
          ],
        ),
      ),
    );
  }

  /// 构建占位符（无数据）
  Widget _buildPlaceholder() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, color: Colors.grey[400], size: 20),
          const SizedBox(width: 8),
          Text(
            '等待设备状态数据...',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  /// 构建电池图标
  Widget _buildBatteryIcon(int batteryLevel) {
    IconData icon;
    Color color;

    if (batteryLevel >= 80) {
      icon = Icons.battery_full;
      color = Colors.green;
    } else if (batteryLevel >= 50) {
      icon = Icons.battery_5_bar;
      color = Colors.green;
    } else if (batteryLevel >= 20) {
      icon = Icons.battery_3_bar;
      color = Colors.orange;
    } else if (batteryLevel >= 10) {
      icon = Icons.battery_2_bar;
      color = Colors.orange;
    } else {
      icon = Icons.battery_alert;
      color = Colors.red;
    }

    return Icon(icon, color: color, size: 20);
  }

  /// 获取电池颜色
  Color _getBatteryColor(int batteryLevel) {
    if (batteryLevel >= 20) return Colors.green;
    if (batteryLevel >= 10) return Colors.orange;
    return Colors.red;
  }

  /// 格式化温度值
  String _formatTemperature(double? temp) {
    if (temp == null) return '--°C';
    return '${temp.toStringAsFixed(1)}°C';
  }

  /// 构建状态芯片
  Widget _buildStateChip(DeviceState state) {
    final stateInfo = _getStateInfo(state);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: stateInfo.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: stateInfo.color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(stateInfo.icon, size: 14, color: stateInfo.color),
          const SizedBox(width: 4),
          Text(
            stateInfo.text,
            style: TextStyle(fontSize: 12, color: stateInfo.color, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  /// 获取状态信息
  _StateInfo _getStateInfo(DeviceState state) {
    switch (state) {
      case DeviceState.idle:
        return _StateInfo(Icons.pause_circle_outline, '空闲', Colors.grey);
      case DeviceState.wearing:
        return _StateInfo(Icons.watch, '佩戴', Colors.blue);
      case DeviceState.measuring:
        return _StateInfo(Icons.favorite, '测量中', Colors.red);
      case DeviceState.inbox:
        return _StateInfo(Icons.home, '在仓', Colors.purple);
      case DeviceState.factory_:
        return _StateInfo(Icons.engineering, '工厂', Colors.orange);
      case DeviceState.sports:
        return _StateInfo(Icons.directions_run, '运动', Colors.green);
      case DeviceState.sleep:
        return _StateInfo(Icons.bedtime, '睡眠', Colors.indigo);
      case DeviceState.bind:
        return _StateInfo(Icons.link, '绑定', Colors.teal);
    }
  }
}

/// 状态信息封装类
class _StateInfo {
  final IconData icon;
  final String text;
  final Color color;

  _StateInfo(this.icon, this.text, this.color);
}
