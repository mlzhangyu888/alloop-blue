import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import '../device_detail/widgets/device_status_card.dart';
import '../../utils/snack_bar_utils.dart';

/// 设备状态监听页面
///
/// 实时监听设备状态变化，包括：
/// - 设备状态流（0x10）：电量、温度、步数等
/// - 事件状态流（0x11）：充电事件、硬件故障、久坐提醒等
class DeviceStatusMonitorPage extends StatefulWidget {
  final AlloopDevice device;

  const DeviceStatusMonitorPage({super.key, required this.device});

  @override
  State<DeviceStatusMonitorPage> createState() => _DeviceStatusMonitorPageState();
}

class _DeviceStatusMonitorPageState extends State<DeviceStatusMonitorPage> {
  DeviceStatus? _latestDeviceStatus;
  bool _isQueryingStatus = false;
  DateTime? _lastStatusUpdateTime;

  @override
  void initState() {
    super.initState();
    // 页面加载时立即查询一次状态
    _queryDeviceStatus();
  }

  /// 主动查询设备状态
  Future<void> _queryDeviceStatus() async {
    setState(() => _isQueryingStatus = true);

    try {
      final status = await widget.device.queryDeviceStatus();
      setState(() {
        _isQueryingStatus = false;
        _latestDeviceStatus = status;
        _lastStatusUpdateTime = DateTime.now();
      });

      showSuccessSnackBar('设备状态查询成功');
    } catch (e) {
      setState(() => _isQueryingStatus = false);
      showErrorSnackBar('查询失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设备状态监听'),
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 说明卡片
            _buildInstructionCard(),
            const SizedBox(height: 16),

            // 实时状态数据（Stream 监听）
            StreamBuilder<DeviceStatus>(
              stream: widget.device.deviceStatusStream,
              builder: (context, snapshot) {
                // 如果流有数据，优先显示流数据
                if (snapshot.hasData) {
                  return DeviceStatusCard(
                    status: snapshot.data!,
                    isMonitoring: true,
                    isQueryingStatus: _isQueryingStatus,
                    lastStatusUpdateTime: DateTime.now(),
                    onRefresh: _queryDeviceStatus,
                  );
                }

                // 如果没有流数据，但有查询数据，显示查询数据
                if (_latestDeviceStatus != null) {
                  return DeviceStatusCard(
                    status: _latestDeviceStatus!,
                    isMonitoring: false,
                    isQueryingStatus: _isQueryingStatus,
                    lastStatusUpdateTime: _lastStatusUpdateTime,
                    onRefresh: _queryDeviceStatus,
                  );
                }

                // 没有任何数据，显示加载中
                return _buildLoadingCard();
              },
            ),
            const SizedBox(height: 16),

            // 事件监听卡片
            _buildEventMonitorCard(),
          ],
        ),
      ),
    );
  }

  /// 说明卡片
  Widget _buildInstructionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700]),
                const SizedBox(width: 8),
                const Text(
                  '功能说明',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildInstructionRow(
              '• 实时监听：设备会主动推送状态变化（协议 0x10）',
            ),
            _buildInstructionRow(
              '• 主动查询：点击刷新按钮立即获取最新状态（协议 0x07）',
            ),
            _buildInstructionRow(
              '• 事件监听：监听充电、硬件故障、久坐提醒等事件（协议 0x11）',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
    );
  }

  /// 加载中卡片
  Widget _buildLoadingCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(48),
        child: Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('正在获取设备状态...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  /// 事件监听卡片
  Widget _buildEventMonitorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active, color: Colors.orange[700]),
                const SizedBox(width: 8),
                const Text(
                  '事件监听',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // 事件流监听
            StreamBuilder<EventStatus>(
              stream: widget.device.eventStatusStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Text(
                    '等待事件...',
                    style: TextStyle(color: Colors.grey[600]),
                  );
                }

                final event = snapshot.data!;
                return _buildEventInfo(event);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 事件信息显示
  Widget _buildEventInfo(EventStatus event) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: event.hasError ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: event.hasError ? Colors.red[200]! : Colors.green[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                event.hasError ? Icons.error : Icons.check_circle,
                color: event.hasError ? Colors.red : Colors.green,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  event.hasError ? '错误事件' : '正常事件',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: event.hasError ? Colors.red : Colors.green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (event.hasError)
            Text(
              event.errorDescription,
              style: TextStyle(fontSize: 14, color: Colors.grey[800]),
            ),
          if (event.hasNotification)
            Text(
              event.notificationDescription,
              style: TextStyle(fontSize: 14, color: Colors.grey[800]),
            ),
          const SizedBox(height: 8),
          Text(
            '当前电量: ${event.powerLevel}%',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
