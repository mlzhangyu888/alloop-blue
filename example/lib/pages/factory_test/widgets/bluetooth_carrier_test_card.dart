import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 蓝牙载波测试卡片
///
/// 包含：
/// - 广告通道测试（37、38、39）
/// - 数据通道测试（0-36）
/// - 自定义频段和测试时长
///
/// 参考：工厂测试管理器使用指南 § 7 蓝牙载波测试
class BluetoothCarrierTestCard extends StatefulWidget {
  final AlloopDevice device;

  const BluetoothCarrierTestCard({
    super.key,
    required this.device,
  });

  @override
  State<BluetoothCarrierTestCard> createState() =>
      _BluetoothCarrierTestCardState();
}

class _BluetoothCarrierTestCardState extends State<BluetoothCarrierTestCard> {
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  String? _testResult;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            if (_errorMessage != null) _buildErrorBanner(),
            if (_successMessage != null) _buildSuccessBanner(),
            const SizedBox(height: 8),
            _buildInfoBanner(),
            const SizedBox(height: 16),
            if (_testResult != null) _buildTestResult(),
            _buildAdvertisingChannelSection(),
            const Divider(height: 32),
            _buildDataChannelSection(),
            const Divider(height: 32),
            _buildCustomTestSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.wifi_tethering, size: 28, color: Colors.orange),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '蓝牙载波测试',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                '测试广告通道和数据通道的射频性能',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        if (_isLoading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => _errorMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: Colors.green.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _successMessage!,
              style: TextStyle(color: Colors.green.shade700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => _successMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue.shade700),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '用于验证设备的蓝牙射频性能，包括广告通道和数据通道',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestResult() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info, size: 16, color: Colors.grey),
              SizedBox(width: 8),
              Text(
                '测试结果',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _testResult!,
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

  // ==================== 广告通道测试 ====================

  Widget _buildAdvertisingChannelSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.campaign, size: 18, color: Colors.orange),
            SizedBox(width: 8),
            Text(
              '广告通道（Advertisement Channels）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '广告通道用于设备发现和连接建立',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildChannelButton(
              '通道 37',
              '2402 MHz',
              () => _testChannel(37, 10),
              Colors.orange,
            ),
            _buildChannelButton(
              '通道 38',
              '2426 MHz',
              () => _testChannel(38, 10),
              Colors.orange.shade600,
            ),
            _buildChannelButton(
              '通道 39',
              '2480 MHz',
              () => _testChannel(39, 10),
              Colors.orange.shade700,
            ),
          ],
        ),
      ],
    );
  }

  // ==================== 数据通道测试 ====================

  Widget _buildDataChannelSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.dataset, size: 18, color: Colors.blue),
            SizedBox(width: 8),
            Text(
              '数据通道（Data Channels）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '数据通道用于数据传输（共 37 个通道：0-36）',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildChannelButton(
              '通道 0',
              '2404 MHz',
              () => _testChannel(0, 10),
              Colors.blue,
            ),
            _buildChannelButton(
              '通道 10',
              '2424 MHz',
              () => _testChannel(10, 10),
              Colors.blue.shade600,
            ),
            _buildChannelButton(
              '通道 20',
              '2444 MHz',
              () => _testChannel(20, 10),
              Colors.blue.shade700,
            ),
            _buildChannelButton(
              '通道 36',
              '2478 MHz',
              () => _testChannel(36, 10),
              Colors.blue.shade800,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChannelButton(
    String label,
    String frequency,
    VoidCallback onPressed,
    Color color,
  ) {
    return ElevatedButton(
      onPressed: _isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(
            frequency,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    );
  }

  // ==================== 自定义测试 ====================

  Widget _buildCustomTestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.tune, size: 18, color: Colors.purple),
            SizedBox(width: 8),
            Text(
              '自定义测试',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          '自定义通道和测试时长',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _isLoading ? null : _showCustomTestDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          icon: const Icon(Icons.settings),
          label: const Text('自定义测试'),
        ),
      ],
    );
  }

  Future<void> _showCustomTestDialog() async {
    final channelController = TextEditingController(text: '0');
    final timeController = TextEditingController(text: '10');

    final confirmed = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.tune, color: Colors.purple),
            SizedBox(width: 8),
            Text('自定义蓝牙载波测试'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: channelController,
              decoration: const InputDecoration(
                labelText: '通道编号',
                hintText: '0-39',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: timeController,
              decoration: const InputDecoration(
                labelText: '测试时长（秒）',
                hintText: '建议 5-30 秒',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '广告通道: 37, 38, 39\n数据通道: 0-36',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final channel = int.tryParse(channelController.text) ?? 0;
              final time = int.tryParse(timeController.text) ?? 10;

              if (channel < 0 || channel > 39) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('通道范围: 0-39')),
                );
                return;
              }

              if (time < 1 || time > 300) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('时长范围: 1-300 秒')),
                );
                return;
              }

              Navigator.pop(context, {'channel': channel, 'time': time});
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
            child: const Text('开始测试'),
          ),
        ],
      ),
    );

    if (confirmed != null) {
      _testChannel(confirmed['channel']!, confirmed['time']!);
    }
  }

  Future<void> _testChannel(int channel, int stayTime) async {
    setState(() {
      _isLoading = true;
      _testResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final request = FactoryBluetoothCarrierRequest(
        channel: channel,
        stayTime: stayTime,
      );

      final result = await widget.device.factoryTestBluetoothCarrier(request);

      setState(() {
        _isLoading = false;
        if (result.isSuccess) {
          _testResult = '测试成功\n'
              '通道: ${request.channelDescription}\n'
              '频率: ${request.frequencyMHz.toStringAsFixed(1)} MHz\n'
              '类型: ${request.channelType}\n'
              '时长: ${request.stayTimeDescription}';
          _successMessage = '载波测试成功';
        } else {
          _testResult = '测试失败: status=0x${result.status.toRadixString(16)}';
          _errorMessage = '载波测试失败';
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _testResult = '测试异常: $e';
        _errorMessage = '载波测试异常: $e';
      });
    }
  }
}
