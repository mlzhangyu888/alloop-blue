import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'widgets/battery_test_card.dart';
import '../../widgets/device_info_banner.dart';
import '../../widgets/page_info_dialog.dart';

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
    return DeviceInfoBanner(
      device: widget.device,
      warningMessage: _isConnected
        ? '工厂测试模式下，请确保设备处于安全环境'
        : '请返回设备详情页重新连接设备',
    );
  }

  /// 获取电量信息（安全操作）
  Future<void> _getBatteryInfo() async {
    await _executeBatteryTest(FactoryBatteryRequest.getInfo(), '获取电量信息');
  }

  /// 启动 ADC 校准（危险操作）
  Future<void> _startADCCalibration() async {
    final confirmed = await _showDangerousCommandConfirmation(
      'ADC 电压校准',
      '此操作将启动 ADC 电压校准，可能会影响设备的电量检测精度。',
    );

    if (confirmed) {
      await _executeBatteryTest(FactoryBatteryRequest.adcCalibration(), 'ADC 校准');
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
      final request = FactoryBatteryRequest.setChargingCurrent(ccLevel);
      await _executeBatteryTest(request, '设置充电电流');
    }
  }

  /// 执行电量测试命令
  ///
  /// [request] 电量测试请求实体类
  /// [operationName] 操作名称（用于日志和错误提示）
  Future<void> _executeBatteryTest(
    FactoryBatteryRequest request,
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
        request,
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
  Future<FactoryChargingCurrentLevel?> _showChargingCurrentLevelDialog() async {
    return await showDialog<FactoryChargingCurrentLevel>(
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
      FactoryChargingCurrentLevel.levelMinus4,
      FactoryChargingCurrentLevel.levelMinus3,
      FactoryChargingCurrentLevel.levelMinus2,
      FactoryChargingCurrentLevel.levelMinus1,
      FactoryChargingCurrentLevel.level0,
      FactoryChargingCurrentLevel.level1,
      FactoryChargingCurrentLevel.level2,
      FactoryChargingCurrentLevel.level3,
      FactoryChargingCurrentLevel.level4,
    ];

    return levels.map((level) {
      return ListTile(
        title: Text('${level.description}: ${level.currentMa}mA'),
        onTap: () => Navigator.pop(context, level),
        trailing: level == FactoryChargingCurrentLevel.level0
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
  String _getChargingCurrentName(FactoryChargingCurrentLevel ccLevel) {
    return '${ccLevel.description} (${ccLevel.currentMa}mA)';
  }

  /// 显示关于对话框
  void _showAboutDialog() {
    PageInfoDialog.show(
      context: context,
      title: '关于工厂测试',
      description: '工厂测试模式提供设备硬件测试和校准功能，用于生产线质量控制和设备维护。',
      sections: [
        PageInfoSection(
          title: '当前功能',
          items: [
            '• 电量测试：查询电池电压、ADC 值、电量等级',
            '• ADC 校准：校准电量检测模块（危险）',
            '• 充电电流设置：调整充电电流参数（危险）',
          ],
        ),
        PageInfoSection(
          title: '未来扩展',
          items: [
            '• PPG 传感器测试',
            '• 加速度传感器测试',
            '• LED 灯光测试',
            '• 温度传感器测试',
            '• 蓝牙载波测试',
          ],
        ),
        PageInfoSection(
          title: '使用说明',
          items: [
            '• 安全操作：查询电量信息（推荐）',
            '• 危险操作：ADC 校准、充电电流设置（谨慎）',
            '• 危险操作需要用户确认后才能执行',
            '• 建议在生产线或实验室环境中使用',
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
