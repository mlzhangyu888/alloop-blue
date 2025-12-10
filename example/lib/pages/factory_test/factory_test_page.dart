import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'widgets/battery_test_card.dart';
import 'widgets/led_test_card.dart';
import 'widgets/temperature_test_card.dart';
import 'widgets/sensor_test_card.dart';
import 'widgets/charge_discharge_test_card.dart';
import 'widgets/burn_verify_card.dart';
import 'widgets/bluetooth_carrier_test_card.dart';
import '../../widgets/device_info_banner.dart';
import '../../widgets/page_info_dialog.dart';

/// 工厂测试页面
///
/// 提供设备工厂模式全部测试功能，包括：
/// - 电量测试
/// - LED 测试
/// - 温度测试
/// - 传感器测试（PPG、ACC、Gyro、Quaternion）
/// - 充放电测试
/// - 烧录与校验
/// - 蓝牙载波测试
class FactoryTestPage extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const FactoryTestPage({
    super.key,
    required this.device,
  });

  @override
  State<FactoryTestPage> createState() => _FactoryTestPageState();
}

class _FactoryTestPageState extends State<FactoryTestPage> {
  /// 设备是否已连接
  bool _isConnected = false;

  /// 连接状态订阅
  StreamSubscription<BleConnectionState>? _connectionStateSubscription;

  /// 当前选中的测试分类索引
  int _selectedCategoryIndex = 0;

  @override
  void initState() {
    super.initState();
    _initConnectionState();
  }

  @override
  void dispose() {
    _connectionStateSubscription?.cancel();
    super.dispose();
  }

  /// 初始化连接状态监听
  void _initConnectionState() {
    // 获取初始连接状态
    setState(() {
      _isConnected = widget.device.isConnected;
    });

    // 监听设备连接状态变化
    _connectionStateSubscription = widget.device.connectionStateStream?.listen((state) {
      setState(() {
        _isConnected = state == BleConnectionState.connected;
      });

      // 设备断开时显示提示
      if (!_isConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('设备已断开，请返回重新连接'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('工厂测试'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '关于工厂测试',
            onPressed: _showAboutDialog,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _buildCategoryTabs(),
        ),
      ),
      body: Column(
        children: [
          // 设备信息横幅
          _buildDeviceInfoBanner(),

          // 测试内容区
          Expanded(
            child: _buildTestContent(),
          ),
        ],
      ),
    );
  }

  /// 构建分类标签栏
  Widget _buildCategoryTabs() {
    final categories = [
      _CategoryTab(icon: Icons.battery_charging_full, label: '电源'),
      _CategoryTab(icon: Icons.lightbulb_outline, label: '光学'),
      _CategoryTab(icon: Icons.sensors, label: '传感器'),
      _CategoryTab(icon: Icons.wifi_tethering, label: '载波'),
      _CategoryTab(icon: Icons.memory, label: '烧录'),
    ];

    return Container(
      color: Theme.of(context).primaryColor,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories.asMap().entries.map((entry) {
            final index = entry.key;
            final category = entry.value;
            final isSelected = index == _selectedCategoryIndex;

            return InkWell(
              onTap: () => setState(() => _selectedCategoryIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? Colors.white : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category.icon,
                      size: 20,
                      color: isSelected ? Colors.white : Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      category.label,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// 构建设备信息横幅
  Widget _buildDeviceInfoBanner() {
    return DeviceInfoBanner(
      device: widget.device,
      warningMessage: _isConnected
          ? '工厂测试模式下，请确保设备处于安全环境'
          : '请返回设备详情页重新连接设备',
    );
  }

  /// 构建测试内容区
  Widget _buildTestContent() {
    if (!_isConnected) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bluetooth_disabled,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              '设备未连接',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '请返回设备详情页重新连接设备',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildCategoryContent(),
    );
  }

  /// 构建分类内容
  Widget _buildCategoryContent() {
    switch (_selectedCategoryIndex) {
      case 0: // 电源
        return Column(
          children: [
            BatteryTestCard(device: widget.device),
            const SizedBox(height: 16),
            ChargeDischargeTestCard(device: widget.device),
          ],
        );
      case 1: // 光学
        return Column(
          children: [
            LedTestCard(device: widget.device),
            const SizedBox(height: 16),
            TemperatureTestCard(device: widget.device),
          ],
        );
      case 2: // 传感器
        return SensorTestCard(device: widget.device);
      case 3: // 载波
        return BluetoothCarrierTestCard(device: widget.device);
      case 4: // 烧录
        return BurnVerifyCard(device: widget.device);
      default:
        return const SizedBox.shrink();
    }
  }

  /// 显示关于对话框
  void _showAboutDialog() {
    PageInfoDialog.show(
      context: context,
      title: '关于工厂测试',
      description: '工厂测试模式提供设备硬件测试和校准功能，用于生产线质量控制和设备维护。',
      sections: [
        PageInfoSection(
          title: '电源测试',
          items: [
            '• 电量测试：查询电池电压、ADC 值、电量等级',
            '• ADC 校准：校准电量检测模块（危险）',
            '• 充电电流设置：调整充电电流参数（危险）',
            '• 充放电测试：强制充放电至指定电压（危险）',
          ],
        ),
        PageInfoSection(
          title: '光学测试',
          items: [
            '• LED 测试：控制 LED 灯光状态（常亮/关闭）',
            '• 温度测试：查询多个温度传感器数据',
          ],
        ),
        PageInfoSection(
          title: '传感器测试',
          items: [
            '• PPG 传感器测试：心率血氧传感器测试',
            '• 加速度传感器测试：动作检测、校准',
            '• 陀螺仪测试：角速度传感器测试',
            '• 四元数测试：姿态传感器测试',
          ],
        ),
        PageInfoSection(
          title: '载波测试',
          items: [
            '• 蓝牙载波测试：广告通道和数据通道测试',
            '• 支持自定义频段和测试时长',
          ],
        ),
        PageInfoSection(
          title: '烧录与校验',
          items: [
            '• 烧录：SN码、MAC地址、尺寸码、颜色码、硬件版本',
            '• 验证：验证已烧录的数据是否正确',
          ],
        ),
      ],
      warnings: [
        '危险指令可能导致设备永久损坏',
        '仅在生产线或实验室环境中使用危险功能',
        '执行危险操作前请确认设备可丢弃或有备份',
        '危险操作无法撤销，请谨慎使用',
      ],
      footerNote: '更多协议详情请参考 Alloop 蓝牙协议文档第3部分。',
    );
  }
}

/// 分类标签数据类
class _CategoryTab {
  final IconData icon;
  final String label;

  const _CategoryTab({required this.icon, required this.label});
}
