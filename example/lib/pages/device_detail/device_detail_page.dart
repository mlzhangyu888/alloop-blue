import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue_example/pages/device_status_monitor/device_status_monitor_page.dart';
import 'package:alloop_blue_example/pages/measurements/measurement_overview_page.dart';
import 'package:flutter/material.dart';

import '../../utils/snack_bar_utils.dart';
import '../device_config/device_config_page.dart';
import '../history_data/history_data_page.dart';
import '../factory_test/factory_test_page.dart';
import '../system_control/system_control_page.dart';
import 'widgets/auth_response_sheet.dart';
import 'widgets/connection_card.dart';
import 'widgets/device_detail_sheet.dart';
import 'widgets/device_info_card.dart';
import 'widgets/function_button.dart';
import 'widgets/function_category_card.dart';
import 'widgets/quick_info_bar.dart';

/// 设备详情页面
///
/// 采用卡片式分类导航设计，包括：
/// - 简要信息条（点击查看详情）
/// - 功能分类卡片（基础/测量/工厂测试/系统控制）
class DeviceDetailPage extends StatefulWidget {
  final AlloopDevice device;

  const DeviceDetailPage({super.key, required this.device});

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage> {
  // 状态变量
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _isAuthorized = false;
  AuthResponse? _authResponse;

  // 流订阅
  StreamSubscription<BleConnectionState>? _connectionStateSubscription;
  StreamSubscription<DeviceStatus>? _deviceStatusSubscription;
  StreamSubscription<EventStatus>? _eventStatusSubscription;

  @override
  void initState() {
    super.initState();
    _initConnectionState();
  }

  @override
  void dispose() {
    _connectionStateSubscription?.cancel();
    _stopStatusMonitoring();
    super.dispose();
  }

  /// 初始化连接状态监听
  void _initConnectionState() {
    // 1. 先检查设备当前连接状态（恢复状态）
    _checkAndRestoreConnectionState();

    // 2. 监听连接状态变化
    _connectionStateSubscription = widget.device.connectionStateStream?.listen((
      state,
    ) {
      setState(() {
        _isConnected = state == BleConnectionState.connected;
        if (!_isConnected) {
          _isAuthorized = false;
          _authResponse = null;
          _stopStatusMonitoring();
        }
      });
    });
  }

  /// 检查并恢复连接状态（页面重新进入时）
  void _checkAndRestoreConnectionState() async {
    final isConnected = widget.device.isConnected;
    final isAuthorized = widget.device.isAuthorized;

    if (isConnected) {
      setState(() {
        _isConnected = true;
        _isAuthorized = isAuthorized;
      });

      // 如果已授权，启动状态监听
      if (isAuthorized) {
        _startStatusMonitoring();
      }

      debugPrint(
        '✅ 恢复设备连接状态: connected=$isConnected, authorized=$isAuthorized',
      );
    }
  }

  /// 连接并初始化设备
  Future<void> _connectAndInitialize() async {
    setState(() {
      _isConnecting = true;
    });

    try {
      final (authResponse, _) = await widget.device.connectAndSetup(
        mode: WorkMode.factory_,
        heartbeatInterval: 0,
      );

      setState(() {
        _isConnecting = false;
        _isConnected = true;
        _isAuthorized = true;
        _authResponse = authResponse;
      });

      // 启动状态和事件监听
      _startStatusMonitoring();

      showSuccessSnackBar('设备初始化成功');
    } catch (e) {
      setState(() => _isConnecting = false);
      showErrorSnackBar('设备初始化失败: $e');
    }
  }

  /// 断开连接
  Future<void> _disconnectDevice() async {
    try {
      await widget.device.disconnect();
      setState(() {
        _isConnected = false;
        _isAuthorized = false;
        _authResponse = null;
      });
      showSuccessSnackBar('已断开连接');
    } catch (e) {
      showErrorSnackBar('断开连接失败: $e');
    }
  }

  /// 启动状态监听
  void _startStatusMonitoring() {
    // 设备状态流
    _deviceStatusSubscription = widget.device.deviceStatusStream.listen((
      status,
    ) {
      // 状态更新会自动刷新 QuickInfoBar
    });

    // 事件流
    _eventStatusSubscription = widget.device.eventStatusStream.listen((event) {
      // 硬件故障 → AlertDialog
      if (event.isHardwareFault && mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.error, color: Colors.red),
                SizedBox(width: 8),
                Text('硬件故障'),
              ],
            ),
            content: Text(event.errorDescription),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('确定'),
              ),
            ],
          ),
        );
      }
      // 普通事件 → SnackBar
      else if (mounted) {
        String message = '';
        if (event.hasError) {
          message = event.errorDescription;
        } else if (event.hasNotification) {
          message = event.notificationDescription;
        }
        if (message.isNotEmpty) {
          showSnackBar(message, duration: const Duration(seconds: 3));
        }
      }
    });
  }

  /// 停止状态监听
  void _stopStatusMonitoring() {
    _deviceStatusSubscription?.cancel();
    _deviceStatusSubscription = null;
    _eventStatusSubscription?.cancel();
    _eventStatusSubscription = null;
  }

  /// 显示设备详情弹窗
  void _showDeviceDetail(DeviceStatus status) {
    DeviceDetailSheet.show(context, widget.device, status);
  }

  /// 显示授权响应详情弹窗
  void _showAuthResponse() {
    if (_authResponse != null) {
      AuthResponseSheet.show(context, _authResponse!);
    } else {
      showErrorSnackBar('请先断开连接，再获取授权响应');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name.isEmpty ? '未命名设备' : widget.device.name),
        actions: [
          if (_isConnected)
            IconButton(
              icon: const Icon(Icons.bluetooth_disabled),
              onPressed: _disconnectDevice,
              tooltip: '断开连接',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 设备基本信息
            DeviceInfoCard(device: widget.device),
            const SizedBox(height: 16),

            // 连接控制（点击查看授权详情）
            ConnectionCard(
              isConnected: _isConnected,
              isConnecting: _isConnecting,
              onConnect: _connectAndInitialize,
              onTapDetail: _showAuthResponse,
            ),
            const SizedBox(height: 16),

            // 简要信息条（连接后显示，点击查看详情）
            if (_isConnected && _isAuthorized)
              StreamBuilder<DeviceStatus>(
                stream: widget.device.deviceStatusStream,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox();
                  }
                  return Column(
                    children: [
                      QuickInfoBar(
                        device: widget.device,
                        onTapDetail: () => _showDeviceDetail(snapshot.data!),
                      ),
                      const SizedBox(height: 24),
                    ],
                  );
                },
              ),

            // 功能分类导航（授权后显示）
            if (_isConnected && _isAuthorized) ...[
              // 基础功能
              FunctionCategoryCard(
                title: '基础功能',
                titleIcon: Icons.dashboard,
                iconColor: Colors.blue,
                children: [
                  FunctionButton(
                    icon: Icons.monitor_heart,
                    label: '设备状态监听',
                    onTap: () => _navigateTo(
                      DeviceStatusMonitorPage(device: widget.device),
                    ),
                    color: Colors.blue,
                  ),
                  FunctionButton(
                    icon: Icons.settings,
                    label: '设备配置',
                    onTap: () => _navigateTo(
                      DeviceConfigPage(device: widget.device),
                    ),
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 测量功能
              FunctionCategoryCard(
                title: '测量功能',
                titleIcon: Icons.favorite,
                iconColor: Colors.red,
                children: [
                  FunctionButton(
                    icon: Icons.favorite,
                    label: '测量控制',
                    onTap: () => _navigateTo(
                      MeasurementOverviewPage(device: widget.device),
                    ),
                    color: Colors.red,
                  ),
                  FunctionButton(
                    icon: Icons.history,
                    label: '历史数据同步',
                    onTap: () => _navigateTo(
                      HistoryDataPage(device: widget.device),
                    ),
                    color: Colors.indigo,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 工厂测试
              FunctionCategoryCard(
                title: '工厂测试',
                titleIcon: Icons.engineering,
                iconColor: Colors.orange,
                children: [
                  FunctionButton(
                    icon: Icons.battery_charging_full,
                    label: '电量测试',
                    onTap: () =>
                        _navigateTo(FactoryTestPage(device: widget.device)),
                    color: Colors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 系统控制
              FunctionCategoryCard(
                title: '系统控制',
                titleIcon: Icons.settings_power,
                iconColor: Colors.purple,
                children: [
                  FunctionButton(
                    icon: Icons.settings_power,
                    label: '系统控制',
                    onTap: () =>
                        _navigateTo(SystemControlPage(device: widget.device)),
                    color: Colors.purple,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 导航到页面
  void _navigateTo(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }
}
