import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 设备详情 BottomSheet
///
/// 以弹窗形式展示完整的设备信息
class DeviceDetailSheet extends StatelessWidget {
  final AlloopDevice device;
  final DeviceStatus status;

  const DeviceDetailSheet({
    super.key,
    required this.device,
    required this.status,
  });

  /// 显示设备详情弹窗
  static void show(
    BuildContext context,
    AlloopDevice device,
    DeviceStatus status,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DeviceDetailSheet(device: device, status: status),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // 拖拽指示器
              _buildDragHandle(),
              // 内容区域
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    const SizedBox(height: 8),
                    _buildTitle(),
                    const SizedBox(height: 24),
                    _buildBasicInfoCard(),
                    const SizedBox(height: 16),
                    _buildBatteryInfoCard(),
                    const SizedBox(height: 16),
                    _buildTemperatureInfoCard(),
                    const SizedBox(height: 16),
                    _buildActivityInfoCard(),
                    const SizedBox(height: 16),
                    _buildHistoryDataCard(),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 拖拽指示器
  Widget _buildDragHandle() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  /// 标题
  Widget _buildTitle() {
    return Row(
      children: [
        Icon(Icons.info_outline, color: Colors.blue[700], size: 28),
        const SizedBox(width: 12),
        const Text(
          '设备详细信息',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  /// 基本信息卡片
  Widget _buildBasicInfoCard() {
    return _buildInfoCard(
      title: '基本信息',
      icon: Icons.smartphone,
      iconColor: Colors.blue,
      children: [
        _buildInfoRow(
          icon: Icons.fingerprint,
          label: 'MAC 地址',
          value: device.id,
        ),
        _buildInfoRow(
          icon: Icons.label,
          label: '设备名称',
          value: device.name.isEmpty ? '未命名设备' : device.name,
        ),
        _buildInfoRow(
          icon: Icons.circle,
          label: '设备状态',
          value: _getStateName(status.deviceState),
          valueColor: _getStateColor(status.deviceState),
        ),
      ],
    );
  }

  /// 电量信息卡片
  Widget _buildBatteryInfoCard() {
    return _buildInfoCard(
      title: '电量信息',
      icon: Icons.battery_charging_full,
      iconColor: Colors.green,
      children: [
        _buildInfoRow(
          icon: Icons.battery_full,
          label: '电量',
          value: '${status.batteryLevel}%',
          valueColor: _getBatteryColor(status.batteryLevel),
        ),
        _buildInfoRow(
          icon: Icons.bolt,
          label: '电压',
          value: '${status.voltage} mV',
        ),
        if (status.isCharging)
          _buildInfoRow(
            icon: Icons.power,
            label: '设备充电状态',
            value: '设备在充电仓中',
            valueColor: Colors.green,
          ),
        if (status.isChargerStatusValid)
          _buildInfoRow(
            icon: Icons.home,
            label: '充电仓状态',
            value: status.chargerStatus.isCharging ? '充电仓充电中' : '充电仓未充电',
            valueColor: status.chargerStatus.isCharging ? Colors.orange : null,
          ),
        _buildInfoRow(
          icon: Icons.battery_saver,
          label: '充电仓电量',
          value: '${status.chargerStatus.batteryLevel}%',
        ),
      ],
    );
  }

  /// 温度信息卡片
  Widget _buildTemperatureInfoCard() {
    return _buildInfoCard(
      title: '温度信息',
      icon: Icons.thermostat,
      iconColor: Colors.orange,
      children: [
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '温度 A',
          value: _formatTemperature(status.tempA),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '温度 B',
          value: _formatTemperature(status.tempB),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '温度 C',
          value: _formatTemperature(status.tempC),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '温度 D',
          value: _formatTemperature(status.tempD),
        ),
      ],
    );
  }

  /// 活动信息卡片
  Widget _buildActivityInfoCard() {
    return _buildInfoCard(
      title: '活动信息',
      icon: Icons.directions_walk,
      iconColor: Colors.purple,
      children: [
        _buildInfoRow(
          icon: Icons.directions_walk,
          label: '步数',
          value: '${status.steps} 步',
        ),
      ],
    );
  }

  /// 历史数据卡片
  Widget _buildHistoryDataCard() {
    return _buildInfoCard(
      title: '历史数据',
      icon: Icons.history,
      iconColor: Colors.indigo,
      children: [
        _buildInfoRow(
          icon: Icons.favorite,
          label: '心率测量',
          value: status.hasHeartRateHistory ? '有数据' : '无数据',
          valueColor: status.hasHeartRateHistory ? Colors.green : Colors.grey,
        ),
        _buildInfoRow(
          icon: Icons.local_activity,
          label: '活动记录',
          value: status.hasActivityHistory ? '有数据' : '无数据',
          valueColor: status.hasActivityHistory ? Colors.green : Colors.grey,
        ),
        _buildInfoRow(
          icon: Icons.sports,
          label: '运动记录',
          value: status.hasSportsHistory ? '有数据' : '无数据',
          valueColor: status.hasSportsHistory ? Colors.green : Colors.grey,
        ),
      ],
    );
  }

  /// 信息卡片容器
  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  /// 信息行
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.grey[900],
            ),
          ),
        ],
      ),
    );
  }

  /// 获取状态名称
  String _getStateName(DeviceState state) {
    switch (state) {
      case DeviceState.idle:
        return '空闲';
      case DeviceState.wearing:
        return '佩戴';
      case DeviceState.measuring:
        return '测量中';
      case DeviceState.inbox:
        return '在仓';
      case DeviceState.factory_:
        return '工厂模式';
      case DeviceState.sports:
        return '运动模式';
      case DeviceState.sleep:
        return '睡眠';
      case DeviceState.bind:
        return '绑定';
    }
  }

  /// 获取状态颜色
  Color _getStateColor(DeviceState state) {
    switch (state) {
      case DeviceState.idle:
        return Colors.grey;
      case DeviceState.wearing:
        return Colors.blue;
      case DeviceState.measuring:
        return Colors.red;
      case DeviceState.inbox:
        return Colors.purple;
      case DeviceState.factory_:
        return Colors.orange;
      case DeviceState.sports:
        return Colors.green;
      case DeviceState.sleep:
        return Colors.indigo;
      case DeviceState.bind:
        return Colors.teal;
    }
  }

  /// 获取电池颜色
  Color _getBatteryColor(int level) {
    if (level >= 20) return Colors.green;
    if (level >= 10) return Colors.orange;
    return Colors.red;
  }

  /// 格式化温度值
  String _formatTemperature(double? temp) {
    if (temp == null) return '未测量';
    return '${temp.toStringAsFixed(1)}°C';
  }
}
