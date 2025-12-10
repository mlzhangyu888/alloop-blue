import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 烧录与校验卡片
///
/// 分为两部分：
/// - 烧录区（危险操作）：烧录 SN码、MAC地址、尺寸码、颜色码、硬件版本
/// - 验证区（安全操作）：验证已烧录的数据
///
/// 参考：工厂测试管理器使用指南 § 6 烧录与校验
class BurnVerifyCard extends StatefulWidget {
  final AlloopDevice device;

  const BurnVerifyCard({
    super.key,
    required this.device,
  });

  @override
  State<BurnVerifyCard> createState() => _BurnVerifyCardState();
}

class _BurnVerifyCardState extends State<BurnVerifyCard> {
  // 烧录状态
  bool _burnLoading = false;
  String? _burnResult;

  // 验证状态
  bool _verifyLoading = false;
  String? _verifyResult;

  String? _errorMessage;
  String? _successMessage;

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
            _buildBurnSection(),
            const Divider(height: 32),
            _buildVerifySection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: [
        Icon(Icons.memory, size: 28, color: Colors.deepPurple),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '烧录与校验',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                '烧录设备信息、验证数据正确性',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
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

  // ==================== 烧录区（危险操作） ====================

  Widget _buildBurnSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.warning, size: 20, color: Colors.orange),
            const SizedBox(width: 8),
            const Text(
              '烧录区（危险操作 - 不可逆）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_burnLoading)
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '烧录操作会永久写入设备，请谨慎使用！仅在生产线或设备初始化时使用。',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        if (_burnResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _burnResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildBurnButton(
              'SN码',
              Icons.qr_code,
              () => _showBurnDialog(FactoryBurnCmd.sn),
            ),
            _buildBurnButton(
              'MAC地址',
              Icons.router,
              () => _showBurnDialog(FactoryBurnCmd.mac),
            ),
            _buildBurnButton(
              '尺寸码',
              Icons.straighten,
              () => _showBurnDialog(FactoryBurnCmd.size),
            ),
            _buildBurnButton(
              '颜色码',
              Icons.palette,
              () => _showBurnDialog(FactoryBurnCmd.color),
            ),
            _buildBurnButton(
              '硬件版本',
              Icons.info,
              () => _showBurnDialog(FactoryBurnCmd.hardwareVersion),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBurnButton(
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: _burnLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Future<void> _showBurnDialog(FactoryBurnCmd burnCmd) async {
    final controller = TextEditingController();
    String hint = '';
    String example = '';

    switch (burnCmd) {
      case FactoryBurnCmd.sn:
        hint = 'SN 码（如：SN123456789）';
        example = 'SN123456789';
        break;
      case FactoryBurnCmd.mac:
        hint = 'MAC 地址（如：AA:BB:CC:DD:EE:FF）';
        example = 'AA:BB:CC:DD:EE:FF';
        break;
      case FactoryBurnCmd.size:
        hint = '尺寸码（如：8）';
        example = '8';
        break;
      case FactoryBurnCmd.color:
        hint = '颜色码（如：BLACK）';
        example = 'BLACK';
        break;
      case FactoryBurnCmd.hardwareVersion:
        hint = '硬件版本（如：V1.0.0）';
        example = 'V1.0.0';
        break;
    }

    final confirmed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.orange),
            const SizedBox(width: 8),
            Text('烧录${burnCmd.description}'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '警告：此操作不可逆！',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: hint,
                hintText: example,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '示例: $example',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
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
              final value = controller.text.trim();
              if (value.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('请输入数据')),
                );
                return;
              }
              Navigator.pop(context, value);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('确认烧录'),
          ),
        ],
      ),
    );

    if (confirmed != null && confirmed.isNotEmpty) {
      // 二次确认
      final doubleConfirmed = await _showDoubleConfirmDialog(
        burnCmd.description,
        confirmed,
      );

      if (doubleConfirmed == true) {
        _burnData(burnCmd, confirmed);
      }
    }
  }

  Future<bool?> _showDoubleConfirmDialog(
    String cmdDescription,
    String value,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.red),
            SizedBox(width: 8),
            Text('二次确认'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '您即将执行不可逆的烧录操作！',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            Text('烧录类型: $cmdDescription'),
            Text('烧录数据: $value'),
            const SizedBox(height: 16),
            const Text(
              '请再次确认数据是否正确？',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('确认烧录'),
          ),
        ],
      ),
    );
  }

  Future<void> _burnData(FactoryBurnCmd burnCmd, String value) async {
    setState(() {
      _burnLoading = true;
      _burnResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      FactoryBurnRequest request;

      switch (burnCmd) {
        case FactoryBurnCmd.sn:
          request = FactoryBurnRequest.sn(value);
          break;
        case FactoryBurnCmd.mac:
          request = FactoryBurnRequest.mac(value);
          break;
        case FactoryBurnCmd.size:
          request = FactoryBurnRequest.size(value);
          break;
        case FactoryBurnCmd.color:
          request = FactoryBurnRequest.color(value);
          break;
        case FactoryBurnCmd.hardwareVersion:
          request = FactoryBurnRequest.hardwareVersion(value);
          break;
      }

      final result = await widget.device.factoryBurnInfo(request);

      setState(() {
        _burnLoading = false;
        if (result.isSuccess) {
          _burnResult = '烧录成功: ${burnCmd.description} = $value';
          _successMessage = '烧录成功';
        } else {
          _burnResult =
              '烧录失败: ${burnCmd.description}, status=0x${result.status.toRadixString(16)}';
          _errorMessage = '烧录失败';
        }
      });
    } catch (e) {
      setState(() {
        _burnLoading = false;
        _burnResult = '烧录异常: $e';
        _errorMessage = '烧录异常: $e';
      });
    }
  }

  // ==================== 验证区（安全操作） ====================

  Widget _buildVerifySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified, size: 20, color: Colors.green),
            const SizedBox(width: 8),
            const Text(
              '验证区（安全操作）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_verifyLoading)
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.green, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '验证操作用于读取并确认设备已烧录的数据，不会修改设备。',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        if (_verifyResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _verifyResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildVerifyButton(
              'SN码',
              Icons.qr_code,
              FactoryVerifyRequest.sn,
            ),
            _buildVerifyButton(
              'MAC地址',
              Icons.router,
              FactoryVerifyRequest.mac,
            ),
            _buildVerifyButton(
              '尺寸码',
              Icons.straighten,
              FactoryVerifyRequest.size,
            ),
            _buildVerifyButton(
              '颜色码',
              Icons.palette,
              FactoryVerifyRequest.color,
            ),
            _buildVerifyButton(
              '硬件版本',
              Icons.info,
              FactoryVerifyRequest.hardwareVersion,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVerifyButton(
    String label,
    IconData icon,
    FactoryVerifyRequest request,
  ) {
    return ElevatedButton.icon(
      onPressed: _verifyLoading ? null : () => _verifyData(request),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Future<void> _verifyData(FactoryVerifyRequest request) async {
    setState(() {
      _verifyLoading = true;
      _verifyResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.device.factoryVerifyInfo(request);

      setState(() {
        _verifyLoading = false;
        if (result.isSuccess) {
          _verifyResult = '验证成功: ${request.description}';
          _successMessage = '验证成功';
        } else {
          _verifyResult =
              '验证失败: ${request.description}, status=0x${result.status.toRadixString(16)}';
          _errorMessage = '验证失败';
        }
      });
    } catch (e) {
      setState(() {
        _verifyLoading = false;
        _verifyResult = '验证异常: $e';
        _errorMessage = '验证异常: $e';
      });
    }
  }
}
