import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 传感器测试卡片
///
/// 包含 4 种传感器测试：
/// - PPG 传感器（光电容积脉搏波描记法）
/// - 加速度传感器（ACC）
/// - 陀螺仪传感器（Gyro）
/// - 四元数传感器（Quaternion）
///
/// 参考：工厂测试管理器使用指南 § 5 传感器测试
class SensorTestCard extends StatefulWidget {
  final AlloopDevice device;

  const SensorTestCard({
    super.key,
    required this.device,
  });

  @override
  State<SensorTestCard> createState() => _SensorTestCardState();
}

class _SensorTestCardState extends State<SensorTestCard> {
  String? _errorMessage;
  String? _successMessage;

  // PPG 测试状态
  bool _ppgLoading = false;
  String? _ppgResult;

  // ACC 测试状态
  bool _accLoading = false;
  String? _accResult;

  // Gyro 测试状态
  bool _gyroLoading = false;
  String? _gyroResult;

  // Quaternion 测试状态
  bool _quaternionLoading = false;
  String? _quaternionResult;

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
            _buildPpgTestSection(),
            const Divider(height: 32),
            _buildAccTestSection(),
            const Divider(height: 32),
            _buildGyroTestSection(),
            const Divider(height: 32),
            _buildQuaternionTestSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.sensors, size: 28, color: Colors.blue),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '传感器测试',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                '测试 PPG、加速度、陀螺仪、四元数传感器',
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

  // ==================== PPG 传感器测试 ====================

  Widget _buildPpgTestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.favorite, size: 20, color: Colors.red),
            const SizedBox(width: 8),
            const Text(
              'PPG 传感器（光电容积脉搏波）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_ppgLoading)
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
        if (_ppgResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _ppgResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildPpgButton(
              '关闭模块',
              FactoryPpgRequest.closeModule,
              Colors.grey,
            ),
            _buildPpgButton(
              '接近检测',
              FactoryPpgRequest.startModule,
              Colors.blue,
            ),
            _buildPpgButton(
              '100Hz上传',
              FactoryPpgRequest.startModule100HzUpload,
              Colors.orange,
            ),
            _buildPpgButton(
              '心率采集(25Hz)',
              FactoryPpgRequest.startModule25HzHeartRate,
              Colors.red,
            ),
            _buildPpgButton(
              '血氧采集(25Hz)',
              FactoryPpgRequest.startModule25HzBloodOxygen,
              Colors.purple,
            ),
            _buildPpgButton(
              '心率采集(100Hz)',
              FactoryPpgRequest.startModule100HzHeartRate,
              Colors.red.shade700,
            ),
            _buildPpgButton(
              '血氧采集(100Hz)',
              FactoryPpgRequest.startModule100HzBloodOxygen,
              Colors.purple.shade700,
            ),
            _buildPpgButton(
              'PD验证',
              FactoryPpgRequest.pdVerification,
              Colors.teal,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPpgButton(
    String label,
    FactoryPpgRequest request,
    Color color,
  ) {
    return ElevatedButton(
      onPressed: _ppgLoading ? null : () => _testPpg(request),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Future<void> _testPpg(FactoryPpgRequest request) async {
    setState(() {
      _ppgLoading = true;
      _ppgResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.device.factoryTestPpg(request);

      setState(() {
        _ppgLoading = false;
        if (result.isSuccess) {
          _ppgResult = 'PPG 测试成功: ${request.description}';
          _successMessage = 'PPG 测试成功';
        } else {
          _ppgResult = 'PPG 测试失败: status=0x${result.status.toRadixString(16)}';
          _errorMessage = 'PPG 测试失败';
        }
      });
    } catch (e) {
      setState(() {
        _ppgLoading = false;
        _ppgResult = '异常: $e';
        _errorMessage = 'PPG 测试异常: $e';
      });
    }
  }

  // ==================== 加速度传感器测试 ====================

  Widget _buildAccTestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.speed, size: 20, color: Colors.orange),
            const SizedBox(width: 8),
            const Text(
              '加速度传感器（ACC）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_accLoading)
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
        if (_accResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _accResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildAccButton(
              '关闭模块',
              FactoryAccRequest.close,
              Colors.grey,
            ),
            _buildAccButton(
              '启动检测',
              FactoryAccRequest.startDetect,
              Colors.blue,
            ),
            _buildAccButton(
              '启动模块',
              FactoryAccRequest.start,
              Colors.green,
            ),
            _buildAccButton(
              '上传数据(25Hz)',
              FactoryAccRequest.startUpload25Hz,
              Colors.orange,
            ),
            _buildAccButton(
              '上传数据(30Hz)',
              FactoryAccRequest.startUpload30Hz,
              Colors.orange.shade700,
            ),
            _buildAccButton(
              '校准参数',
              FactoryAccRequest.calibrate,
              Colors.red,
              isDangerous: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccButton(
    String label,
    FactoryAccRequest request,
    Color color, {
    bool isDangerous = false,
  }) {
    return ElevatedButton(
      onPressed: _accLoading
          ? null
          : () {
              if (isDangerous) {
                _showAccCalibrateDialog(request);
              } else {
                _testAcc(request);
              }
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDangerous) ...[
            const Icon(Icons.warning, size: 14),
            const SizedBox(width: 4),
          ],
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Future<void> _showAccCalibrateDialog(FactoryAccRequest request) async {
    final xController = TextEditingController(text: '0');
    final yController = TextEditingController(text: '0');
    final zController = TextEditingController(text: '0');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.orange),
            SizedBox(width: 8),
            Text('校准参数'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('请输入 XYZ 三轴校准值（范围：-128~127）'),
            const SizedBox(height: 16),
            TextField(
              controller: xController,
              decoration: const InputDecoration(
                labelText: 'X 轴校准值',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: yController,
              decoration: const InputDecoration(
                labelText: 'Y 轴校准值',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: zController,
              decoration: const InputDecoration(
                labelText: 'Z 轴校准值',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('确认校准'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final x = int.tryParse(xController.text) ?? 0;
      final y = int.tryParse(yController.text) ?? 0;
      final z = int.tryParse(zController.text) ?? 0;
      _testAcc(request, factor: [x, y, z]);
    }
  }

  Future<void> _testAcc(
    FactoryAccRequest request, {
    List<int>? factor,
  }) async {
    setState(() {
      _accLoading = true;
      _accResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.device.factoryTestAcc(request, factor: factor);

      setState(() {
        _accLoading = false;
        if (result.isSuccess) {
          final factorStr = factor != null ? ', factor=$factor' : '';
          _accResult = 'ACC 测试成功: ${request.description}$factorStr';
          _successMessage = 'ACC 测试成功';
        } else {
          _accResult = 'ACC 测试失败: status=0x${result.status.toRadixString(16)}';
          _errorMessage = 'ACC 测试失败';
        }
      });
    } catch (e) {
      setState(() {
        _accLoading = false;
        _accResult = '异常: $e';
        _errorMessage = 'ACC 测试异常: $e';
      });
    }
  }

  // ==================== 陀螺仪传感器测试 ====================

  Widget _buildGyroTestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.rotate_right, size: 20, color: Colors.purple),
            const SizedBox(width: 8),
            const Text(
              '陀螺仪传感器（Gyro）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_gyroLoading)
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
        if (_gyroResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _gyroResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildGyroButton(
              '关闭模块',
              FactoryGyroRequest.stop,
              Colors.grey,
            ),
            _buildGyroButton(
              '启动模块',
              FactoryGyroRequest.start,
              Colors.green,
            ),
            _buildGyroButton(
              '数据上传',
              FactoryGyroRequest.dataUpload,
              Colors.orange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGyroButton(
    String label,
    FactoryGyroRequest request,
    Color color,
  ) {
    return ElevatedButton(
      onPressed: _gyroLoading ? null : () => _testGyro(request),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Future<void> _testGyro(FactoryGyroRequest request) async {
    setState(() {
      _gyroLoading = true;
      _gyroResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.device.factoryTestGyro(request);

      setState(() {
        _gyroLoading = false;
        if (result.isSuccess) {
          _gyroResult = 'Gyro 测试成功: ${request.description}';
          _successMessage = 'Gyro 测试成功';
        } else {
          _gyroResult = 'Gyro 测试失败: status=0x${result.status.toRadixString(16)}';
          _errorMessage = 'Gyro 测试失败';
        }
      });
    } catch (e) {
      setState(() {
        _gyroLoading = false;
        _gyroResult = '异常: $e';
        _errorMessage = 'Gyro 测试异常: $e';
      });
    }
  }

  // ==================== 四元数传感器测试 ====================

  Widget _buildQuaternionTestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.threed_rotation, size: 20, color: Colors.teal),
            const SizedBox(width: 8),
            const Text(
              '四元数传感器（Quaternion）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_quaternionLoading)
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
        if (_quaternionResult != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _quaternionResult!,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuaternionButton(
              '关闭模块',
              FactoryQuaternionRequest.stop,
              Colors.grey,
            ),
            _buildQuaternionButton(
              '启动模块',
              FactoryQuaternionRequest.start,
              Colors.green,
            ),
            _buildQuaternionButton(
              '数据上传',
              FactoryQuaternionRequest.dataUpload,
              Colors.orange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuaternionButton(
    String label,
    FactoryQuaternionRequest request,
    Color color,
  ) {
    return ElevatedButton(
      onPressed: _quaternionLoading ? null : () => _testQuaternion(request),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Future<void> _testQuaternion(FactoryQuaternionRequest request) async {
    setState(() {
      _quaternionLoading = true;
      _quaternionResult = null;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.device.factoryTestQuaternion(request);

      setState(() {
        _quaternionLoading = false;
        if (result.isSuccess) {
          _quaternionResult = 'Quaternion 测试成功: ${request.description}';
          _successMessage = 'Quaternion 测试成功';
        } else {
          _quaternionResult =
              'Quaternion 测试失败: status=0x${result.status.toRadixString(16)}';
          _errorMessage = 'Quaternion 测试失败';
        }
      });
    } catch (e) {
      setState(() {
        _quaternionLoading = false;
        _quaternionResult = '异常: $e';
        _errorMessage = 'Quaternion 测试异常: $e';
      });
    }
  }
}
