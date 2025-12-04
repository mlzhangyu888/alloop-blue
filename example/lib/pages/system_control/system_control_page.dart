import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'widgets/factory_reset_card.dart';
import 'widgets/flight_mode_card.dart';
import 'widgets/reboot_device_card.dart';

/// 系统控制页面
///
/// 提供设备系统级控制功能，包括：
/// - 重启设备
/// - 恢复出厂设置
/// - 进入飞行模式
class SystemControlPage extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const SystemControlPage({super.key, required this.device});

  @override
  State<SystemControlPage> createState() => _SystemControlPageState();
}

class _SystemControlPageState extends State<SystemControlPage> {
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
        title: const Text('系统控制'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '关于系统控制',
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

            // 重启设备卡片
            RebootDeviceCard(
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onReboot: _handleRebootDevice,
            ),
            const SizedBox(height: 12),

            // 恢复出厂设置卡片
            FactoryResetCard(
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onFactoryReset: _handleFactoryReset,
            ),
            const SizedBox(height: 12),

            // 进入飞行模式卡片
            FlightModeCard(
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              onEnterFlightMode: _handleEnterFlightMode,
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
                ] else ...[
                  const SizedBox(height: 4),
                  Text(
                    '⚠️ 系统控制操作可能导致连接断开或数据丢失',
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

  /// 处理重启设备
  Future<void> _handleRebootDevice() async {
    // 显示确认对话框
    final confirmed = await _showConfirmDialog(
      title: '重启设备',
      icon: Icons.restart_alt,
      iconColor: Colors.orange,
      description: '设备将立即重启，蓝牙连接会断开。',
      warnings: ['⚠️ 蓝牙连接会立即断开', '⚠️ 重启后需要重新扫描、连接和授权设备', '✅ 用户数据和配置不会丢失'],
      confirmText: '重启',
    );

    if (!confirmed) return;

    await _executeSystemControl(
      () => widget.device.systemControlManager.rebootDevice(widget.device.id),
      '重启设备',
    );
  }

  /// 处理恢复出厂设置
  Future<void> _handleFactoryReset() async {
    // 显示确认对话框
    final confirmed = await _showConfirmDialog(
      title: '恢复出厂设置',
      icon: Icons.restore,
      iconColor: Colors.red,
      description: '将清除设备中的所有用户数据和配置，恢复到出厂状态。',
      warnings: [
        '⚠️ 所有用户数据将永久丢失',
        '⚠️ 此操作不可逆',
        '⚠️ 建议先同步历史数据到云端',
        '⚠️ 恢复后需要重新绑定用户',
      ],
      confirmText: '确认恢复',
      isDangerous: true,
    );

    if (!confirmed) return;

    await _executeSystemControl(
      () => widget.device.systemControlManager.factoryReset(widget.device.id),
      '恢复出厂设置',
    );
  }

  /// 处理进入飞行模式
  Future<void> _handleEnterFlightMode() async {
    // 显示确认对话框
    final confirmed = await _showConfirmDialog(
      title: '进入飞行模式',
      icon: Icons.flight,
      iconColor: Colors.purple,
      description: '设备将关闭蓝牙和传感器，进入超低功耗模式。',
      warnings: [
        '⚠️ 蓝牙连接会立即断开',
        '⚠️ 需要物理操作才能唤醒（充电仓或USB充电）',
        '⚠️ 飞行模式下无法通过蓝牙唤醒',
      ],
      confirmText: '进入',
    );

    if (!confirmed) return;

    await _executeSystemControl(
      () =>
          widget.device.systemControlManager.enterFlightMode(widget.device.id),
      '进入飞行模式',
    );
  }

  /// 执行系统控制命令
  Future<void> _executeSystemControl(
    Future<void> Function() operation,
    String operationName,
  ) async {
    // 检查设备连接状态
    if (!_isConnected) {
      _handleError('设备未连接，无法执行命令');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('设备未连接，请返回设备详情页重新连接'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // 清除之前的消息
    setState(() {
      _isExecutingCommand = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // 调用 SDK API
      await operation();

      // 更新成功消息
      setState(() {
        _successMessage = '$operationName 命令已发送';
        _isExecutingCommand = false;
      });

      // 成功提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$operationName 成功'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } on AlloopAuthException catch (e) {
      _handleError('设备未授权: ${e.message}');
    } on AlloopProtocolException catch (e) {
      _handleError('协议错误: ${e.message}');
    } on BleTimeoutException catch (e) {
      _handleError('命令超时: ${e.message}');
    } on BleConnectionException catch (e) {
      _handleError('设备连接异常: ${e.message}');
    } catch (e) {
      _handleError('$operationName 失败: $e');
    }
  }

  /// 处理错误
  void _handleError(String message) {
    setState(() {
      _errorMessage = message;
      _successMessage = null;
      _isExecutingCommand = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// 显示确认对话框
  Future<bool> _showConfirmDialog({
    required String title,
    required IconData icon,
    required Color iconColor,
    required String description,
    required List<String> warnings,
    required String confirmText,
    bool isDangerous = false,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(icon, color: iconColor, size: 28),
                const SizedBox(width: 12),
                Text(title),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDangerous
                        ? Colors.red.shade50
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: warnings
                        .map(
                          (warning) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              warning,
                              style: TextStyle(
                                color: isDangerous
                                    ? Colors.red
                                    : Colors.orange.shade900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '确认继续吗？',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: isDangerous ? Colors.red : iconColor,
                ),
                child: Text(confirmText),
              ),
            ],
          ),
        ) ??
        false; // 用户点击对话框外部时返回 false
  }

  /// 显示关于对话框
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('关于系统控制'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '系统控制功能',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text('系统控制功能提供设备系统级别的操作能力，用于设备维护和状态管理。'),
              SizedBox(height: 16),
              Text('功能说明：', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• 重启设备：远程触发设备重启以恢复设备状态'),
              Text('• 恢复出厂：清除所有用户数据，恢复到出厂状态'),
              Text('• 飞行模式：关闭蓝牙和传感器，进入超低功耗模式'),
              SizedBox(height: 16),
              Text('使用场景：', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• 重启：设备卡死或状态异常时'),
              Text('• 恢复出厂：切换用户、设备转让、清除测试数据'),
              Text('• 飞行模式：长途运输、长期存储设备'),
              SizedBox(height: 16),
              Text(
                '⚠️ 安全提示',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '所有系统控制操作都会导致蓝牙连接断开，请在确认操作后果后再执行。',
                style: TextStyle(color: Colors.orange),
              ),
              SizedBox(height: 8),
              Text(
                '恢复出厂设置会永久清除用户数据，建议先同步历史数据到云端。',
                style: TextStyle(color: Colors.red),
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
