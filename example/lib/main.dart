import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';
import 'pages/scan_page.dart';
import 'utils/snack_bar_utils.dart';

void main() {
  runApp(const AlloopBlueExampleApp());
}

class AlloopBlueExampleApp extends StatelessWidget {
  const AlloopBlueExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alloop Blue SDK Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      scaffoldMessengerKey: scaffoldMessengerKey,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isInitialized = false;
  bool _isInitializing = false;
  String _statusMessage = '未初始化';
  BleAdapterState _bluetoothState = BleAdapterState.unknown;

  @override
  void initState() {
    super.initState();
    _initializeSDK();
  }

  @override
  void dispose() {
    AlloopBlue.instance.dispose();
    super.dispose();
  }

  /// 初始化 SDK
  Future<void> _initializeSDK() async {
    if (_isInitializing) return;

    setState(() {
      _isInitializing = true;
      _statusMessage = '正在初始化 SDK...';
    });

    try {
      // 初始化 SDK
      await AlloopBlue.instance.initialize(AlloopBlueConfig.debug());

      // 监听蓝牙状态
      AlloopBlue.instance.bluetoothStateStream.listen((state) {
        setState(() {
          _bluetoothState = state;
        });
      });

      // 获取当前蓝牙状态
      final isAvailable = await AlloopBlue.instance.isBluetoothAvailable;

      setState(() {
        _isInitialized = true;
        _isInitializing = false;
        _bluetoothState = AlloopBlue.instance.bluetoothState;
        _statusMessage = isAvailable ? 'SDK 初始化成功' : 'SDK 初始化成功，但蓝牙不可用';
      });
    } catch (e) {
      setState(() {
        _isInitialized = false;
        _isInitializing = false;
        _statusMessage = '初始化失败: $e';
      });
    }
  }

  /// 获取蓝牙状态显示文本
  String _getBluetoothStateText() {
    switch (_bluetoothState) {
      case BleAdapterState.on:
        return '蓝牙已开启';
      case BleAdapterState.off:
        return '蓝牙已关闭';
      case BleAdapterState.turningOn:
        return '蓝牙正在开启';
      case BleAdapterState.turningOff:
        return '蓝牙正在关闭';
      case BleAdapterState.unauthorized:
        return '蓝牙未授权';
      case BleAdapterState.unavailable:
        return '蓝牙不可用';
      case BleAdapterState.unknown:
        return '蓝牙状态未知';
    }
  }

  /// 获取蓝牙状态图标
  IconData _getBluetoothStateIcon() {
    switch (_bluetoothState) {
      case BleAdapterState.on:
        return Icons.bluetooth_connected;
      case BleAdapterState.off:
        return Icons.bluetooth_disabled;
      default:
        return Icons.bluetooth;
    }
  }

  /// 获取蓝牙状态颜色
  Color _getBluetoothStateColor() {
    switch (_bluetoothState) {
      case BleAdapterState.on:
        return Colors.green;
      case BleAdapterState.off:
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alloop Blue SDK'),
        centerTitle: true,
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // SDK 状态卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SDK 状态',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          _isInitialized ? Icons.check_circle : Icons.warning,
                          color: _isInitialized ? Colors.green : Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _statusMessage,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 蓝牙状态卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '蓝牙状态',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          _getBluetoothStateIcon(),
                          color: _getBluetoothStateColor(),
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _getBluetoothStateText(),
                          style: TextStyle(
                            fontSize: 16,
                            color: _getBluetoothStateColor(),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 重新初始化按钮
            if (!_isInitialized && !_isInitializing)
              ElevatedButton.icon(
                onPressed: _initializeSDK,
                icon: const Icon(Icons.refresh),
                label: const Text('重新初始化 SDK'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),

            // 开始扫描按钮
            if (_isInitialized)
              ElevatedButton.icon(
                onPressed: _bluetoothState == BleAdapterState.on
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ScanPage(),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.bluetooth_searching),
                label: const Text('开始扫描设备'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),

            const Spacer(),

            // 版本信息
            Center(
              child: Text(
                'Alloop Blue SDK v1.0.0\n阶段1：基础框架 + 最小可验证流程',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
