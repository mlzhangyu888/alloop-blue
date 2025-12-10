import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 充放电测试卡片组件
///
/// ⚠️ 警告：所有充放电操作都是危险操作，可能损坏设备
///
/// 功能包括：
/// - 强制启动/停止充电
/// - 充电至指定电压
/// - 放电至指定电压
/// - 结束充放电测试
class ChargeDischargeTestCard extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const ChargeDischargeTestCard({
    super.key,
    required this.device,
  });

  @override
  State<ChargeDischargeTestCard> createState() =>
      _ChargeDischargeTestCardState();
}

class _ChargeDischargeTestCardState extends State<ChargeDischargeTestCard> {
  /// 是否正在执行命令
  bool _isExecuting = false;

  /// 测试结果
  FactoryCommandResult? _result;

  /// 错误消息
  String? _errorMessage;

  /// 当前操作描述
  String? _currentOperation;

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
            const SizedBox(height: 8),

            // 危险警告横幅
            _buildWarningBanner(),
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
        const Icon(Icons.power, color: Colors.orange),
        const SizedBox(width: 8),
        Text(
          '充放电测试',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.warning_amber, color: Colors.red, size: 20),
      ],
    );
  }

  /// 构建危险警告横幅
  Widget _buildWarningBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.dangerous, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '⚠️ 所有操作均为危险操作，可能损坏设备电池或充电电路',
              style: TextStyle(
                color: Colors.red.shade900,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建测试按钮组
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 强制启动充电
        _buildDangerousButton(
          label: '强制启动充电',
          icon: Icons.battery_charging_full,
          color: Colors.orange,
          onPressed: _forceStartCharging,
        ),
        const SizedBox(height: 8),

        // 强制停止充电
        _buildDangerousButton(
          label: '强制停止充电',
          icon: Icons.battery_alert,
          color: Colors.deepOrange,
          onPressed: _forceStopCharging,
        ),
        const SizedBox(height: 8),

        // 充电至指定电压
        _buildDangerousButton(
          label: '充电至指定电压',
          icon: Icons.trending_up,
          color: Colors.red,
          onPressed: _chargeToVoltage,
        ),
        const SizedBox(height: 8),

        // 放电至指定电压
        _buildDangerousButton(
          label: '放电至指定电压',
          icon: Icons.trending_down,
          color: Colors.red,
          onPressed: _dischargeToVoltage,
        ),
        const SizedBox(height: 8),

        // 结束充放电
        ElevatedButton.icon(
          onPressed: _isExecuting ? null : _endChargeDischarge,
          icon: const Icon(Icons.stop),
          label: const Text('结束充放电'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  /// 构建危险操作按钮
  Widget _buildDangerousButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: _isExecuting ? null : onPressed,
      icon: Icon(Icons.warning_amber, color: color),
      label: Text('$label ⚠️'),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color, width: 2),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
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
                res.isSuccess ? '操作成功' : '操作失败',
                style: TextStyle(
                  color: res.isSuccess
                      ? Colors.green.shade900
                      : Colors.red.shade900,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                'Status: 0x${res.status.toRadixString(16).padLeft(2, '0').toUpperCase()}',
                style: TextStyle(
                  color: res.isSuccess
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),

          if (_currentOperation != null) ...[
            const Divider(height: 16),
            Text(
              '操作: $_currentOperation',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],

          // 状态码说明
          if (!res.isSuccess) ...[
            const Divider(height: 16),
            _buildStatusCodeExplanation(res.status),
          ],
        ],
      ),
    );
  }

  /// 构建状态码说明
  Widget _buildStatusCodeExplanation(int statusCode) {
    String explanation;
    switch (statusCode) {
      case 0x01:
        explanation = '强制启动充电失败：设备未处于充电状态或充电电路异常';
        break;
      case 0x02:
        explanation = '强制结束充电失败：设备未处于非充电状态或充电电路异常';
        break;
      case 0x03:
        explanation = '已达到充放电指定电压，无需再进行充放电';
        break;
      default:
        explanation = '未知错误状态码';
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              explanation,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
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
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _currentOperation != null
                ? '正在执行: $_currentOperation...'
                : '正在执行命令...',
            style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  // ==================== 命令执行逻辑 ====================

  /// 强制启动充电
  Future<void> _forceStartCharging() async {
    final request = const FactoryChargeRequest.forceStartCharging();

    final confirmed = await _showDangerousCommandConfirmation(
      request.commandName,
      request.operationNote,
      '设备将强制进入充电状态，可能损坏充电电路。',
    );

    if (confirmed) {
      await _executeChargeTest(request);
    }
  }

  /// 强制停止充电
  Future<void> _forceStopCharging() async {
    final request = const FactoryChargeRequest.forceStopCharging();

    final confirmed = await _showDangerousCommandConfirmation(
      request.commandName,
      request.operationNote,
      '设备将强制停止充电，可能影响电池健康。',
    );

    if (confirmed) {
      await _executeChargeTest(request);
    }
  }

  /// 充电至指定电压
  Future<void> _chargeToVoltage() async {
    // 先让用户输入目标电压
    final targetVoltage = await _showVoltageInputDialog(
      '充电至指定电压',
      '请输入目标电压（2000-4200 mV）:',
    );

    if (targetVoltage == null) {
      return; // 用户取消
    }

    try {
      final request = FactoryChargeRequest.chargeToVoltage(targetVoltage);

      final confirmed = await _showDangerousCommandConfirmation(
        request.commandName,
        request.operationNote,
        '设备将持续充电至 ${request.targetVoltageString}，可能损坏电池或充电电路。',
      );

      if (confirmed) {
        await _executeChargeTest(request);
      }
    } on ArgumentError catch (e) {
      _handleError('参数错误: ${e.message}');
    }
  }

  /// 放电至指定电压
  Future<void> _dischargeToVoltage() async {
    // 先让用户输入目标电压
    final targetVoltage = await _showVoltageInputDialog(
      '放电至指定电压',
      '请输入目标电压（2000-4200 mV）:',
    );

    if (targetVoltage == null) {
      return; // 用户取消
    }

    try {
      final request = FactoryChargeRequest.dischargeToVoltage(targetVoltage);

      final confirmed = await _showDangerousCommandConfirmation(
        request.commandName,
        request.operationNote,
        '设备将持续放电至 ${request.targetVoltageString}，可能损坏电池。',
      );

      if (confirmed) {
        await _executeChargeTest(request);
      }
    } on ArgumentError catch (e) {
      _handleError('参数错误: ${e.message}');
    }
  }

  /// 结束充放电
  Future<void> _endChargeDischarge() async {
    final request = const FactoryChargeRequest.endChargeDischarge();
    await _executeChargeTest(request);
  }

  /// 执行充放电测试命令
  Future<void> _executeChargeTest(FactoryChargeRequest request) async {
    // 清除之前的结果和错误
    setState(() {
      _isExecuting = true;
      _result = null;
      _errorMessage = null;
      _currentOperation = request.commandName;
    });

    try {
      // 调用 SDK API
      final response = await widget.device.factoryTestCharge(request);

      // 更新结果
      setState(() {
        _result = response;
        _isExecuting = false;
      });

      // 成功提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${request.commandName} ${response.isSuccess ? '成功' : '失败'}'),
            backgroundColor: response.isSuccess ? Colors.green : Colors.orange,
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
      _handleError('${request.commandName} 失败: $e');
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
    String operationNote,
    String warningMessage,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.dangerous, color: Colors.red, size: 28),
                const SizedBox(width: 12),
                const Expanded(child: Text('危险操作警告')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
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

                  // 操作注意事项
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            operationNote,
                            style: const TextStyle(fontSize: 12, color: Colors.blue),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 危险警告
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '⚠️ $warningMessage',
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  const Text(
                    '此操作可能导致设备永久损坏，请确认设备可丢弃或有备份后再执行。',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '确认继续吗？',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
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

  /// 显示电压输入对话框
  Future<int?> _showVoltageInputDialog(String title, String hint) async {
    final controller = TextEditingController();

    return await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hint),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: '目标电压 (mV)',
                hintText: '例如: 4000',
                helperText: '范围: 2000-4200 mV',
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '💡 提示：\n• 充电电压通常在 3800-4200 mV\n• 放电电压通常在 3200-3800 mV',
                style: TextStyle(fontSize: 12, color: Colors.blue),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value >= 2000 && value <= 4200) {
                Navigator.pop(context, value);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('请输入有效的电压值（2000-4200 mV）'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('确认'),
          ),
        ],
      ),
    );
  }
}
