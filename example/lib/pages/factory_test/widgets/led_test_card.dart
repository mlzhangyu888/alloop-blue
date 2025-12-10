import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// LED 测试卡片组件
///
/// 用于展示 LED 测试功能，支持控制 4 个 LED 灯（LED0-LED3）
/// 每个 LED 可以独立控制开关状态
class LedTestCard extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const LedTestCard({
    super.key,
    required this.device,
  });

  @override
  State<LedTestCard> createState() => _LedTestCardState();
}

class _LedTestCardState extends State<LedTestCard> {
  /// 是否正在执行命令
  bool _isExecuting = false;

  /// LED 状态映射 (LED索引 → 是否点亮)
  final Map<int, bool> _ledStates = {
    0: false,
    1: false,
    2: false,
    3: false,
  };

  /// 最后一次测试结果
  FactoryCommandResult? _lastResult;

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

            // LED 控制按钮组
            _buildLedButtons(),
            const SizedBox(height: 16),

            // 一键控制按钮
            _buildQuickActions(),
            const SizedBox(height: 16),

            // 结果展示区
            if (_lastResult != null) _buildResultSection(),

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
        const Icon(Icons.lightbulb_outline, color: Colors.orange),
        const SizedBox(width: 8),
        Text(
          'LED 测试',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const Spacer(),
        Chip(
          label: Text(
            '${_getActiveLedCount()} / 4 LED 已点亮',
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: _getActiveLedCount() > 0 ? Colors.orange.shade100 : Colors.grey.shade200,
          avatar: Icon(
            Icons.lightbulb,
            size: 16,
            color: _getActiveLedCount() > 0 ? Colors.orange : Colors.grey,
          ),
        ),
      ],
    );
  }

  /// 获取已点亮的 LED 数量
  int _getActiveLedCount() {
    return _ledStates.values.where((isOn) => isOn).length;
  }

  /// 构建 LED 控制按钮组
  Widget _buildLedButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 4; i++) ...[
          _buildLedButton(i),
          if (i < 3) const SizedBox(height: 8),
        ],
      ],
    );
  }

  /// 构建单个 LED 控制按钮
  Widget _buildLedButton(int ledIndex) {
    final isOn = _ledStates[ledIndex] ?? false;
    final color = _getLedColor(ledIndex);

    return ElevatedButton.icon(
      onPressed: _isExecuting ? null : () => _toggleLed(ledIndex),
      icon: Icon(
        isOn ? Icons.lightbulb : Icons.lightbulb_outline,
        color: isOn ? color : Colors.grey,
      ),
      label: Row(
        children: [
          Text(_getLedLabel(ledIndex)),
          const Spacer(),
          Text(
            isOn ? '点亮中' : '已关闭',
            style: TextStyle(
              fontSize: 12,
              color: isOn ? color : Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: isOn ? color.withOpacity(0.1) : Colors.grey.shade100,
        foregroundColor: isOn ? color : Colors.grey.shade700,
        side: BorderSide(
          color: isOn ? color : Colors.grey.shade300,
          width: 2,
        ),
      ),
    );
  }

  /// 获取 LED 标签
  String _getLedLabel(int ledIndex) {
    switch (ledIndex) {
      case 0:
        return 'LED 0 (绿光)';
      case 1:
        return 'LED 1 (红光)';
      case 2:
        return 'LED 2 (红外)';
      case 3:
        return 'LED 3 (辅助)';
      default:
        return 'LED $ledIndex';
    }
  }

  /// 获取 LED 颜色
  Color _getLedColor(int ledIndex) {
    switch (ledIndex) {
      case 0:
        return Colors.green;
      case 1:
        return Colors.red;
      case 2:
        return Colors.deepOrange;
      case 3:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  /// 构建一键控制按钮
  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isExecuting ? null : _turnOnAllLeds,
            icon: const Icon(Icons.lightbulb),
            label: const Text('全部点亮'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isExecuting ? null : _turnOffAllLeds,
            icon: const Icon(Icons.lightbulb_outline),
            label: const Text('全部关闭'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.grey,
              side: BorderSide(color: Colors.grey.shade400),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建结果展示区
  Widget _buildResultSection() {
    final res = _lastResult!;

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
      child: Row(
        children: [
          Icon(
            res.isSuccess ? Icons.check_circle : Icons.error,
            color: res.isSuccess ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              res.isSuccess ? 'LED 控制成功' : 'LED 控制失败',
              style: TextStyle(
                color: res.isSuccess ? Colors.green.shade900 : Colors.red.shade900,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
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

  // ==================== 命令执行逻辑 ====================

  /// 切换 LED 状态
  Future<void> _toggleLed(int ledIndex) async {
    final isOn = _ledStates[ledIndex] ?? false;
    final request = isOn ? FactoryLedRequest.off(ledIndex) : FactoryLedRequest.on(ledIndex);
    final operationName = 'LED $ledIndex ${isOn ? '关闭' : '点亮'}';

    await _executeLedTest(request, operationName);

    // 成功后更新本地状态
    if (_lastResult != null && _lastResult!.isSuccess) {
      setState(() {
        _ledStates[ledIndex] = !isOn;
      });
    }
  }

  /// 全部点亮
  Future<void> _turnOnAllLeds() async {
    for (var i = 0; i < 4; i++) {
      if (!(_ledStates[i] ?? false)) {
        await _toggleLed(i);
        // 短暂延迟，避免命令过于密集
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  /// 全部关闭
  Future<void> _turnOffAllLeds() async {
    for (var i = 0; i < 4; i++) {
      if (_ledStates[i] ?? false) {
        await _toggleLed(i);
        // 短暂延迟，避免命令过于密集
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  /// 执行 LED 测试命令
  Future<void> _executeLedTest(
    FactoryLedRequest request,
    String operationName,
  ) async {
    // 清除之前的结果和错误
    setState(() {
      _isExecuting = true;
      _lastResult = null;
      _errorMessage = null;
    });

    try {
      // 调用 SDK API
      final response = await widget.device.factoryTestLed(request);

      // 更新结果
      setState(() {
        _lastResult = response;
        _isExecuting = false;
      });

      // 成功提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$operationName 成功'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 1),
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
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
