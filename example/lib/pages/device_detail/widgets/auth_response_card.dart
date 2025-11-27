import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 授权响应数据卡片
///
/// 显示授权成功后返回的完整设备信息
class AuthResponseCard extends StatelessWidget {
  final AuthResponse response;

  const AuthResponseCard({super.key, required this.response});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设备状态数据',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // 基础状态
            _buildInfoRow('电池电量', '${response.batteryLevel}%'),
            _buildInfoRow('设备状态', _getDeviceStateText(response.deviceState)),
            _buildInfoRow('电压', '${response.voltage} mV'),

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
            _buildInfoRow('当日步数', '${response.steps} 步'),
            _buildInfoRow(
              '体温 A',
              response.tempA != null
                  ? '${response.tempA!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 B',
              response.tempB != null
                  ? '${response.tempB!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 C',
              response.tempC != null
                  ? '${response.tempC!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 D',
              response.tempD != null
                  ? '${response.tempD!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),

            const Divider(height: 24),
            const Text(
              '硬件信息',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('指环尺寸', '${response.ringSize}'),
            _buildInfoRow('MTU', '${response.mtu}'),
            _buildInfoRow('节能模式', response.isEcoMode ? '开启' : '关闭'),
            _buildInfoRow('OSA 监测', response.isOsaMonitoring ? '进行中' : '未开启'),
            _buildInfoRow(
              '运动监测',
              response.isSportsMonitorEnabled ? '开启' : '关闭',
            ),

            const Divider(height: 24),
            const Text(
              '用户信息',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('性别', response.genderText),
            _buildInfoRow('年龄', '${response.age} 岁'),
            _buildInfoRow('身高', '${response.height} cm'),
            _buildInfoRow('体重', '${response.weight} kg'),

            const Divider(height: 24),
            const Text(
              '历史数据',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              '心率血氧',
              response.hasHeartRateHistory ? '有待同步数据' : '无',
            ),
            _buildInfoRow('运动数据', response.hasSportsHistory ? '有待同步数据' : '无'),
            _buildInfoRow('活动数据', response.hasActivityHistory ? '有待同步数据' : '无'),
            _buildInfoRow('离线 OSA', response.hasOfflineOsa ? '有待同步数据' : '无'),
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
}
