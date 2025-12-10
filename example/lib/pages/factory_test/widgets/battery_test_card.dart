import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 电量测试卡片组件
///
/// 用于展示电量测试功能，包含三种测试模式：
/// - 获取当前电量信息（安全）
/// - ADC 电压校准（危险）
/// - 设置充电电流（危险）
class BatteryTestCard extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const BatteryTestCard({
    super.key,
    required this.device,
  });

  @override
  State<BatteryTestCard> createState() => _BatteryTestCardState();
}

class _BatteryTestCardState extends State<BatteryTestCard> {
  /// 是否正在执行命令
  bool _isExecuting = false;

  /// 电量测试结果
  BatteryTestResponse? _result;

  /// 错误消息
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            _buildTitleRow(),
            const SizedBox(height: 16),

            // 测试按钮组
            _buildActionButtons(),
            const SizedBox(height: 16),

            // 结果展示区
            if (_result != null) _buildResultSection(),

            // 错误消息展示
            if (_errorMessage != null) _buildErrorSection(),

            // 加载状态提示
            if (_isExecuting) _buildLoadingSection(),
          ],
        ),
      ),
    );
  }

  /// 构建标题行
  Widget _buildTitleRow() {
    return Row(
      children: [
        const Icon(Icons.battery_charging_full, color: Colors.green),
        const SizedBox(width: 8),
        Text(
          '电量测试',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  /// 构建测试按钮组
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 安全按钮：获取电量信息
        ElevatedButton.icon(
          onPressed: _isExecuting ? null : _getBatteryInfo,
          icon: const Icon(Icons.info_outline),
          label: const Text('获取电量信息'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),

        // 危险按钮：ADC 校准
        OutlinedButton.icon(
          onPressed: _isExecuting ? null : _startADCCalibration,
          icon: const Icon(Icons.warning_amber, color: Colors.orange),
          label: const Text('ADC 校准 ⚠️'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: const BorderSide(color: Colors.orange),
          ),
        ),
        const SizedBox(height: 8),

        // 危险按钮：设置充电电流
        OutlinedButton.icon(
          onPressed: _isExecuting ? null : _setChargingCurrent,
          icon: const Icon(Icons.warning_amber, color: Colors.deepOrange),
          label: const Text('设置充电电流 ⚠️'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.deepOrange,
            side: const BorderSide(color: Colors.deepOrange),
          ),
        ),
      ],
    );
  }

  /// 构建结果展示区
  Widget _buildResultSection() {
    final res = _result!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: res.isSuccess ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: res.isSuccess ? Colors.green : Colors.red,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 状态指示器
          Row(
            children: [
              Icon(
                res.isSuccess ? Icons.check_circle : Icons.error,
                color: res.isSuccess ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                res.isSuccess ? '测试成功' : '测试失败',
                style: TextStyle(
                  color: res.isSuccess ? Colors.green.shade900 : Colors.red.shade900,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                'Status: 0x${res.status.toRadixString(16).padLeft(2, '0').toUpperCase()}',
                style: TextStyle(
                  color: res.isSuccess ? Colors.green.shade700 : Colors.red.shade700,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const Divider(height: 16),

          // 电量信息
          if (res.isSuccess) ...[
            _buildInfoRow('ADC 值', res.adData.toString(), Icons.analytics),
            const SizedBox(height: 8),
            _buildInfoRow(
              '电池电压',
              '${res.voltage} mV (${res.voltageInVolts.toStringAsFixed(2)} V)',
              Icons.bolt,
            ),
            const SizedBox(height: 8),

            // 电量等级 + 进度条
            Row(
              children: [
                const Icon(Icons.battery_std, size: 20, color: Colors.grey),
                const SizedBox(width: 8),
                const Text(
                  '电量等级',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Text(
                  '${res.batteryLevel}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: res.batteryLevel / 100.0,
              backgroundColor: Colors.grey.shade300,
              color: _getBatteryLevelColor(res.batteryLevel),
              minHeight: 8,
            ),
            const SizedBox(height: 12),

            // 原始数据（可展开）
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Raw Data (Debug)',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    res.rawData.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ').toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontFamily: 'monospace'),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// 构建错误消息区
  Widget _buildErrorSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: Colors.red.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建加载状态区
  Widget _buildLoadingSection() {
    return const Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: 12),
        Text(
          '正在执行命令...',
          style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// 获取电量等级对应的颜色
  Color _getBatteryLevelColor(int level) {
    if (level > 20) {
      return Colors.green;
    } else if (level > 10) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  // ==================== 命令执行逻辑 ====================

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
  Future<void> _executeBatteryTest(
    FactoryBatteryRequest request,
    String operationName,
  ) async {
    // 清除之前的结果和错误
    setState(() {
      _isExecuting = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      // 调用 SDK API
      final response = await widget.device.factoryTestBattery(request);

      // 更新结果
      setState(() {
        _result = response;
        _isExecuting = false;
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
      _isExecuting = false;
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
        false;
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
}
