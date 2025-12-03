import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 授权响应详情 BottomSheet
///
/// 以弹窗形式展示完整的授权响应数据
class AuthResponseSheet extends StatelessWidget {
  final AuthResponse response;

  const AuthResponseSheet({
    super.key,
    required this.response,
  });

  /// 显示授权响应详情弹窗
  static void show(BuildContext context, AuthResponse response) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AuthResponseSheet(response: response),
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
                    _buildBasicStatusCard(),
                    const SizedBox(height: 16),
                    _buildActivityTemperatureCard(),
                    const SizedBox(height: 16),
                    _buildHardwareInfoCard(),
                    const SizedBox(height: 16),
                    _buildUserInfoCard(),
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
        Icon(Icons.verified_user, color: Colors.green[700], size: 28),
        const SizedBox(width: 12),
        const Text(
          '授权响应数据',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  /// 基础状态卡片
  Widget _buildBasicStatusCard() {
    return _buildInfoCard(
      title: '基础状态',
      icon: Icons.info_outline,
      iconColor: Colors.blue,
      children: [
        _buildInfoRow(
          icon: Icons.circle,
          label: '设备状态',
          value: _getDeviceStateText(response.deviceState),
          valueColor: _getStateColor(response.deviceState),
        ),
        _buildInfoRow(
          icon: Icons.battery_full,
          label: '电池电量',
          value: '${response.batteryLevel}%',
          valueColor: _getBatteryColor(response.batteryLevel),
        ),
        _buildInfoRow(
          icon: Icons.bolt,
          label: '电压',
          value: '${response.voltage} mV',
        ),
      ],
    );
  }

  /// 运动与温度卡片
  Widget _buildActivityTemperatureCard() {
    return _buildInfoCard(
      title: '运动与温度',
      icon: Icons.directions_walk,
      iconColor: Colors.purple,
      children: [
        _buildInfoRow(
          icon: Icons.directions_walk,
          label: '当日步数',
          value: '${response.steps} 步',
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '体温 A',
          value: _formatTemperature(response.tempA),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '体温 B',
          value: _formatTemperature(response.tempB),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '体温 C',
          value: _formatTemperature(response.tempC),
        ),
        _buildInfoRow(
          icon: Icons.thermostat,
          label: '体温 D',
          value: _formatTemperature(response.tempD),
        ),
      ],
    );
  }

  /// 硬件信息卡片
  Widget _buildHardwareInfoCard() {
    return _buildInfoCard(
      title: '硬件信息',
      icon: Icons.hardware,
      iconColor: Colors.orange,
      children: [
        _buildInfoRow(
          icon: Icons.straighten,
          label: '指环尺寸',
          value: '${response.ringSize}',
        ),
        _buildInfoRow(
          icon: Icons.settings_ethernet,
          label: 'MTU',
          value: '${response.mtu}',
        ),
        _buildInfoRow(
          icon: Icons.eco,
          label: '节能模式',
          value: response.isEcoMode ? '开启' : '关闭',
          valueColor: response.isEcoMode ? Colors.green : null,
        ),
        _buildInfoRow(
          icon: Icons.nightlight,
          label: 'OSA 监测',
          value: response.isOsaMonitoring ? '进行中' : '未开启',
          valueColor: response.isOsaMonitoring ? Colors.blue : null,
        ),
        _buildInfoRow(
          icon: Icons.sports,
          label: '运动监测',
          value: response.isSportsMonitorEnabled ? '开启' : '关闭',
          valueColor: response.isSportsMonitorEnabled ? Colors.green : null,
        ),
      ],
    );
  }

  /// 用户信息卡片
  Widget _buildUserInfoCard() {
    return _buildInfoCard(
      title: '用户信息',
      icon: Icons.person,
      iconColor: Colors.teal,
      children: [
        _buildInfoRow(
          icon: Icons.wc,
          label: '性别',
          value: response.genderText,
        ),
        _buildInfoRow(
          icon: Icons.cake,
          label: '年龄',
          value: '${response.age} 岁',
        ),
        _buildInfoRow(
          icon: Icons.height,
          label: '身高',
          value: '${response.height} cm',
        ),
        _buildInfoRow(
          icon: Icons.monitor_weight,
          label: '体重',
          value: '${response.weight} kg',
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
          label: '心率血氧',
          value: response.hasHeartRateHistory ? '有待同步数据' : '无',
          valueColor: response.hasHeartRateHistory ? Colors.green : Colors.grey,
        ),
        _buildInfoRow(
          icon: Icons.local_activity,
          label: '活动数据',
          value: response.hasActivityHistory ? '有待同步数据' : '无',
          valueColor: response.hasActivityHistory ? Colors.green : Colors.grey,
        ),
        _buildInfoRow(
          icon: Icons.sports,
          label: '运动数据',
          value: response.hasSportsHistory ? '有待同步数据' : '无',
          valueColor: response.hasSportsHistory ? Colors.green : Colors.grey,
        ),
        _buildInfoRow(
          icon: Icons.nights_stay,
          label: '离线 OSA',
          value: response.hasOfflineOsa ? '有待同步数据' : '无',
          valueColor: response.hasOfflineOsa ? Colors.green : Colors.grey,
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
          Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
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
