import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import 'package:flutter/material.dart';

import 'widgets/hardware_parameters_card.dart';
import 'widgets/measurement_interval_card.dart';
import 'widgets/monitoring_plans_card.dart';
import 'widgets/user_info_card.dart';

/// 设备配置页面
///
/// 提供设备参数配置功能，包括：
///
/// **日常使用功能（用户级）**:
/// - 测量间隔配置（正常模式 vs 节能模式）
/// - 用户信息配置（性别、年龄、体重、身高）
/// - OSA 监测计划（启动/关闭睡眠呼吸暂停监测）
/// - 自适应运动监测计划（启动/关闭自动运动识别）
///
/// **硬件参数（工程师级）**:
/// - IDAC 配置查询
/// - LED IDAC 偏置查询
/// - LED 电流查询
/// - TIA 配置查询
class DeviceConfigPage extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const DeviceConfigPage({super.key, required this.device});

  @override
  State<DeviceConfigPage> createState() => _DeviceConfigPageState();
}

class _DeviceConfigPageState extends State<DeviceConfigPage> {
  /// 是否正在执行命令
  bool _isExecutingCommand = false;

  /// 错误消息
  String? _errorMessage;

  /// 成功消息
  String? _successMessage;

  /// 设备是否已连接
  bool _isConnected = false;

  /// 连接状态订阅
  StreamSubscription<BleConnectionState>? _connectionStateSubscription;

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
    _connectionStateSubscription = widget.device.connectionStateStream?.listen((
      state,
    ) {
      setState(() {
        _isConnected = state == BleConnectionState.connected;
      });

      // 设备断开时清除消息
      if (!_isConnected) {
        setState(() {
          _errorMessage = '设备已断开连接';
          _successMessage = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设备配置'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '关于设备配置',
            onPressed: _showAboutDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 设备信息提示
            _buildDeviceInfoBanner(),
            const SizedBox(height: 16),

            // 分类标题：日常使用功能
            _buildCategoryTitle('日常使用功能', Icons.tune, Colors.blue),
            const SizedBox(height: 12),

            // 测量间隔配置卡片
            MeasurementIntervalCard(
              device: widget.device,
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onExecutionStart: _onExecutionStart,
              onExecutionEnd: _onExecutionEnd,
              onError: _handleError,
            ),
            const SizedBox(height: 12),

            // 用户信息配置卡片
            UserInfoCard(
              device: widget.device,
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onExecutionStart: _onExecutionStart,
              onExecutionEnd: _onExecutionEnd,
              onError: _handleError,
            ),
            const SizedBox(height: 12),

            // 监测计划配置卡片
            MonitoringPlansCard(
              device: widget.device,
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onExecutionStart: _onExecutionStart,
              onExecutionEnd: _onExecutionEnd,
              onError: _handleError,
            ),
            const SizedBox(height: 24),

            // 分类标题：硬件参数
            _buildCategoryTitle('硬件参数查询', Icons.engineering, Colors.orange),
            const SizedBox(height: 8),
            _buildHardwareWarning(),
            const SizedBox(height: 12),

            // 硬件参数查询卡片
            HardwareParametersCard(
              device: widget.device,
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onExecutionStart: _onExecutionStart,
              onExecutionEnd: _onExecutionEnd,
              onError: _handleError,
            ),

            // 状态消息显示
            if (_errorMessage != null || _successMessage != null) ...[
              const SizedBox(height: 16),
              _buildStatusMessage(),
            ],
          ],
        ),
      ),
    );
  }

  /// 构建分类标题
  Widget _buildCategoryTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  /// 构建硬件参数警告
  Widget _buildHardwareWarning() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber, color: Colors.orange.shade700, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '⚠️ 硬件参数仅供生产线/工程师使用，普通用户不应修改',
              style: TextStyle(color: Colors.orange.shade900, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建设备信息横幅
  Widget _buildDeviceInfoBanner() {
    final isConnected = _isConnected;
    final bannerColor = isConnected ? Colors.blue : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bannerColor.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bannerColor.shade200),
      ),
      child: Row(
        children: [
          Icon(
            isConnected ? Icons.devices : Icons.warning_amber,
            color: bannerColor.shade700,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '当前设备: ${widget.device.id}',
                  style: TextStyle(
                    color: bannerColor.shade900,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isConnected ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isConnected ? '已连接' : '未连接',
                      style: TextStyle(
                        color: bannerColor.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (!isConnected) ...[
                  const SizedBox(height: 4),
                  Text(
                    '请返回设备详情页重新连接设备',
                    style: TextStyle(color: bannerColor.shade700, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建状态消息
  Widget _buildStatusMessage() {
    final hasError = _errorMessage != null;
    final color = hasError ? Colors.red : Colors.green;
    final message = hasError ? _errorMessage! : _successMessage!;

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
            hasError ? Icons.error : Icons.check_circle,
            color: color.shade700,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color.shade900, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  /// 处理命令开始执行
  void _onExecutionStart() {
    setState(() {
      _isExecutingCommand = true;
      _errorMessage = null;
      _successMessage = null;
    });
  }

  /// 处理命令执行结束
  void _onExecutionEnd(String successMessage) {
    setState(() {
      _isExecutingCommand = false;
      _successMessage = successMessage;
      _errorMessage = null;
    });

    showSuccessSnackBar(successMessage);
  }

  /// 处理错误
  void _handleError(String message) {
    setState(() {
      _errorMessage = message;
      _successMessage = null;
      _isExecutingCommand = false;
    });

    showErrorSnackBar(message);
  }

  /// 显示关于对话框
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('关于设备配置'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '设备配置功能',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text('设备配置功能提供参数查询和设置能力，用于优化设备性能和用户体验。'),
              SizedBox(height: 16),
              Text('日常使用功能：', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• 测量间隔：切换正常模式/节能模式（影响续航）'),
              Text('• 用户信息：设置性别、年龄、体重、身高（影响算法精度）'),
              Text('• OSA 监测：启动/关闭睡眠呼吸暂停监测'),
              Text('• 运动监测：启动/关闭自动运动识别'),
              SizedBox(height: 16),
              Text('硬件参数：', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• IDAC/LED/TIA 参数：用于传感器校准'),
              Text('• ⚠️ 仅供生产线/工程师使用，普通用户不应修改'),
              SizedBox(height: 16),
              Text(
                '💡 使用建议',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
              ),
              SizedBox(height: 8),
              Text(
                '• 用户信息越准确，算法精度越高',
                style: TextStyle(color: Colors.blue),
              ),
              Text(
                '• 节能模式适合日常佩戴，正常模式适合密集监测',
                style: TextStyle(color: Colors.blue),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}
