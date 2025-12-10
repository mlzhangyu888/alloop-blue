import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 温度测试卡片组件
///
/// 用于展示温度测试功能，查询 4 个温度传感器数据（TempA-TempD）
/// 温度范围：-30°C ~ 70°C，精度 0.1°C
class TemperatureTestCard extends StatefulWidget {
  /// 设备实例
  final AlloopDevice device;

  const TemperatureTestCard({
    super.key,
    required this.device,
  });

  @override
  State<TemperatureTestCard> createState() => _TemperatureTestCardState();
}

class _TemperatureTestCardState extends State<TemperatureTestCard> {
  /// 是否正在执行命令
  bool _isExecuting = false;

  /// 温度测试结果
  FactoryTemperatureResponse? _result;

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

            // 查询按钮
            _buildQueryButton(),
            const SizedBox(height: 16),

            // 温度展示区
            if (_result != null && _result!.isSuccess) _buildTemperatureDisplay(),

            // 结果状态展示
            if (_result != null && !_result!.isSuccess) _buildResultSection(),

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
        const Icon(Icons.thermostat, color: Colors.red),
        const SizedBox(width: 8),
        Text(
          '温度测试',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  /// 构建查询按钮
  Widget _buildQueryButton() {
    return ElevatedButton.icon(
      onPressed: _isExecuting ? null : _queryTemperature,
      icon: const Icon(Icons.refresh),
      label: const Text('查询温度'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 48),
      ),
    );
  }

  /// 构建温度展示区
  Widget _buildTemperatureDisplay() {
    final res = _result!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 温度卡片网格
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.8,
          children: [
            _buildTemperatureCard('温度 A', res.tempA, Colors.red),
            _buildTemperatureCard('温度 B', res.tempB, Colors.orange),
            _buildTemperatureCard('温度 C', res.tempC, Colors.blue),
            _buildTemperatureCard('温度 D', res.tempD, Colors.green),
          ],
        ),
        const SizedBox(height: 16),

        // 温度范围提示
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '温度范围：-30°C ~ 70°C，精度：0.1°C',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建单个温度卡片
  Widget _buildTemperatureCard(String label, double? temperature, Color color) {
    final isValid = temperature != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          if (isValid) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  temperature.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '°C',
                  style: TextStyle(
                    fontSize: 16,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _buildTemperatureStatus(temperature),
          ] else ...[
            Text(
              '无效数据',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 构建温度状态标签
  Widget _buildTemperatureStatus(double temperature) {
    String status;
    Color statusColor;

    if (temperature < 0) {
      status = '过低';
      statusColor = Colors.blue;
    } else if (temperature < 15) {
      status = '较低';
      statusColor = Colors.lightBlue;
    } else if (temperature < 25) {
      status = '正常';
      statusColor = Colors.green;
    } else if (temperature < 35) {
      status = '偏高';
      statusColor = Colors.orange;
    } else {
      status = '过高';
      statusColor = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          color: statusColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// 构建结果状态展示区
  Widget _buildResultSection() {
    final res = _result!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: Colors.red, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '温度查询失败',
              style: TextStyle(
                color: Colors.red.shade900,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            'Status: 0x${res.status.toRadixString(16).padLeft(2, '0').toUpperCase()}',
            style: TextStyle(
              color: Colors.red.shade700,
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
          '正在查询温度...',
          style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  // ==================== 命令执行逻辑 ====================

  /// 查询温度
  Future<void> _queryTemperature() async {
    // 清除之前的结果和错误
    setState(() {
      _isExecuting = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      // 调用 SDK API
      final response = await widget.device.factoryQueryTemperature();

      // 更新结果
      setState(() {
        _result = response;
        _isExecuting = false;
      });

      // 成功提示
      if (mounted && response.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('温度查询成功'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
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
      _handleError('温度查询失败: $e');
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
