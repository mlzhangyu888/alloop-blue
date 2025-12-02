import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'widgets/battery_test_card.dart';

/// 工厂测试页面
///
/// 提供设备工厂模式测试功能，包括：
/// - 电量测试（当前实现）
/// - 未来可扩展其他工厂测试功能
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
  /// 是否正在执行命令
  bool _isExecutingCommand = false;

  /// 电量测试结果
  BatteryTestResponse? _batteryTestResult;

  /// 错误消息
  String? _errorMessage;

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
    _connectionStateSubscription = widget.device.connectionStateStream?.listen((state) {
      setState(() {
        _isConnected = state == BleConnectionState.connected;
      });

      // 设备断开时清除测试结果
      if (!_isConnected) {
        setState(() {
          _batteryTestResult = null;
          _errorMessage = '设备已断开连接';
        });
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 设备信息提示
            _buildDeviceInfoBanner(),
            const SizedBox(height: 16),

            // 电量测试模块
            BatteryTestCard(
              isExecutingCommand: _isExecutingCommand || !_isConnected,
              result: _batteryTestResult,
              errorMessage: _errorMessage,
              onGetBatteryInfo: _getBatteryInfo,
              onStartADCCalibration: _startADCCalibration,
              onSetChargingCurrent: _setChargingCurrent,
            ),

            // 未来可添加其他工厂测试模块
            // 例如：PPG 测试、加速度测试、LED 测试等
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
                    style: TextStyle(
                      color: bannerColor.shade700,
                      fontSize: 11,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 4),
                  Text(
                    '工厂测试模式下，请确保设备处于安全环境',
                    style: TextStyle(
                      color: bannerColor.shade700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 获取电量信息（安全操作）
  Future<void> _getBatteryInfo() async {
    await _executeBatteryTest(0x00, '获取电量信息');
  }

  /// 启动 ADC 校准（危险操作）
  Future<void> _startADCCalibration() async {
    final confirmed = await _showDangerousCommandConfirmation(
      'ADC 电压校准',
      '此操作将启动 ADC 电压校准，可能会影响设备的电量检测精度。',
    );

    if (confirmed) {
      await _executeBatteryTest(0x01, 'ADC 校准');
    }
  }

  /// 设置充电电流（危险操作）
  Future<void> _setChargingCurrent() async {
    // 先让用户选择充电电流档位
    final ccLevel = await _showChargingCurrentLevelDialog();
    if (ccLevel == null) {
      return; // 用户取消
    }

    // 显示危险操作确认
    final confirmed = await _showDangerousCommandConfirmation(
      '设置充电电流',
      '此操作将修改设备充电电流设置为 ${_getChargingCurrentName(ccLevel)}，'
          '可能会导致充电异常或设备损坏。',
    );

    if (confirmed) {
      await _executeBatteryTest(0x02, '设置充电电流', ccLevel: ccLevel);
    }
  }

  /// 执行电量测试命令
  ///
  /// [testCommand] 测试指令:
  /// - 0x00: 获取当前电量信息（默认，安全）
  /// - 0x01: 启动 ADC 电压校准（危险）
  /// - 0x02: 设置充电电流（危险）
  /// [operationName] 操作名称（用于日志和错误提示）
  /// [ccLevel] 充电电流档位（仅当 testCommand=0x02 时需要）
  Future<void> _executeBatteryTest(
    int testCommand,
    String operationName, {
    int? ccLevel,
  }) async {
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

    // 清除之前的结果和错误
    setState(() {
      _isExecutingCommand = true;
      _batteryTestResult = null;
      _errorMessage = null;
    });

    try {
      // 调用 SDK API
      final response = await widget.device.factoryTestManager.testBattery(
        widget.device.id,
        testCommand: testCommand,
        ccLevel: ccLevel,
      );

      // 更新结果
      setState(() {
        _batteryTestResult = response;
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

  /// 显示危险操作确认对话框
  Future<bool> _showDangerousCommandConfirmation(
    String commandName,
    String description,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                const SizedBox(width: 12),
                const Text('危险操作警告'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '您即将执行：$commandName',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Text(description),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    '⚠️ 此操作可能损坏设备，请确认设备可丢弃或有备份后再执行。',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                    ),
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
                  foregroundColor: Colors.red,
                ),
                child: const Text('确认执行'),
              ),
            ],
          ),
        ) ??
        false; // 用户点击对话框外部时返回 false
  }

  /// 显示充电电流档位选择对话框
  Future<int?> _showChargingCurrentLevelDialog() async {
    return await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择充电电流档位'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '请选择目标充电电流档位：',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              ..._buildChargingCurrentOptions(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  /// 构建充电电流档位选项
  List<Widget> _buildChargingCurrentOptions() {
    final levels = [
      (0x01, '挡位-4', '14mA'),
      (0x02, '挡位-3', '16mA'),
      (0x03, '挡位-2', '18mA'),
      (0x04, '挡位-1', '20mA'),
      (0x05, '挡位0', '22mA (默认)'),
      (0x06, '挡位1', '24mA'),
      (0x07, '挡位2', '26mA'),
      (0x08, '挡位3', '28mA'),
      (0x09, '挡位4', '30mA'),
    ];

    return levels.map((level) {
      final (value, name, current) = level;
      return ListTile(
        title: Text('$name: $current'),
        onTap: () => Navigator.pop(context, value),
        trailing: value == 0x05
            ? const Chip(
                label: Text('推荐', style: TextStyle(fontSize: 12)),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
              )
            : null,
      );
    }).toList();
  }

  /// 获取充电电流档位名称
  String _getChargingCurrentName(int ccLevel) {
    switch (ccLevel) {
      case 0x01:
        return '挡位-4 (14mA)';
      case 0x02:
        return '挡位-3 (16mA)';
      case 0x03:
        return '挡位-2 (18mA)';
      case 0x04:
        return '挡位-1 (20mA)';
      case 0x05:
        return '挡位0 (22mA, 默认)';
      case 0x06:
        return '挡位1 (24mA)';
      case 0x07:
        return '挡位2 (26mA)';
      case 0x08:
        return '挡位3 (28mA)';
      case 0x09:
        return '挡位4 (30mA)';
      default:
        return '未知档位 (0x${ccLevel.toRadixString(16)})';
    }
  }

  /// 显示关于对话框
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('关于工厂测试'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '工厂测试模式',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '工厂测试模式提供设备硬件测试和校准功能，用于生产线质量控制和设备维护。',
              ),
              SizedBox(height: 16),
              Text(
                '当前功能：',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• 电量测试：查询电池电压、ADC 值、电量等级'),
              Text('• ADC 校准：校准电量检测模块（危险）'),
              Text('• 充电电流设置：调整充电电流参数（危险）'),
              SizedBox(height: 16),
              Text(
                '未来扩展：',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• PPG 传感器测试'),
              Text('• 加速度传感器测试'),
              Text('• LED 灯光测试'),
              Text('• 温度传感器测试'),
              Text('• 蓝牙载波测试'),
              SizedBox(height: 16),
              Text(
                '⚠️ 安全提示',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '危险指令可能导致设备损坏，仅在生产线或实验室环境中使用。务必确认设备可丢弃或有备份后再执行。',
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
