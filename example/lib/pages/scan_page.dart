import 'dart:async';
import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';
import 'device_detail_page.dart';

/// 扫描页面
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _isScanning = false;
  final List<AlloopDevice> _devices = [];
  StreamSubscription<AlloopDevice>? _scanSubscription;
  StreamSubscription<bool>? _scanningStateSubscription;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // 监听扫描状态变化
    _scanningStateSubscription = AlloopBlue.instance.isScanningStream.listen((
      isScanning,
    ) {
      if (mounted) {
        setState(() {
          _isScanning = isScanning;
        });
      }
    });
    _startScan();
  }

  @override
  void dispose() {
    _stopScan();
    _scanningStateSubscription?.cancel();
    super.dispose();
  }

  /// 开始扫描
  Future<void> _startScan() async {
    setState(() {
      _devices.clear();
      _errorMessage = null;
    });

    try {
      // 监听扫描结果
      _scanSubscription = AlloopBlue.instance.deviceDiscoveredStream.listen((
        device,
      ) {
        setState(() {
          // 去重：如果设备已存在，更新 RSSI；否则添加
          final index = _devices.indexWhere((d) => d.id == device.id);
          if (index >= 0) {
            _devices[index] = device;
          } else {
            _devices.add(device);
          }
          // 按 RSSI 排序（信号强度从强到弱）
          _devices.sort((a, b) => b.rssi.compareTo(a.rssi));
        });
      });

      // 开始扫描，通过设备名称过滤 Alloop 设备
      // 使用 deviceNameFilter 而不是 serviceUuids，因为设备名称更可靠
      await AlloopBlue.instance.startScan(
        BleScanConfig(
          timeout: const Duration(seconds: 15),
          deviceNameFilter: 'alloop', // 不区分大小写，支持部分匹配
          //rssiThreshold: -90, // 过滤信号太弱的设备
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = '扫描失败: $e';
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      }
    }
  }

  /// 停止扫描
  Future<void> _stopScan() async {
    await _scanSubscription?.cancel();
    _scanSubscription = null;

    if (AlloopBlue.instance.isScanning) {
      await AlloopBlue.instance.stopScan();
    }
  }

  /// 获取信号强度显示文本
  String _getRssiText(int rssi) {
    if (rssi >= -50) {
      return '极强';
    } else if (rssi >= -60) {
      return '强';
    } else if (rssi >= -70) {
      return '中等';
    } else {
      return '弱';
    }
  }

  /// 获取信号强度颜色
  Color _getRssiColor(int rssi) {
    if (rssi >= -50) {
      return Colors.green;
    } else if (rssi >= -60) {
      return Colors.lightGreen;
    } else if (rssi >= -70) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  /// 连接设备
  void _connectDevice(AlloopDevice device) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DeviceDetailPage(device: device)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('扫描设备'),
        actions: [
          if (_isScanning)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 扫描状态栏
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: _isScanning ? Colors.blue.shade50 : Colors.grey.shade100,
            child: Row(
              children: [
                Icon(
                  _isScanning ? Icons.bluetooth_searching : Icons.bluetooth,
                  color: _isScanning ? Colors.blue : Colors.grey,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _isScanning
                        ? '正在扫描... 已发现 ${_devices.length} 个设备'
                        : '扫描已停止，共发现 ${_devices.length} 个设备',
                    style: TextStyle(
                      color: _isScanning ? Colors.blue : Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 设备列表
          Expanded(
            child: _devices.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isScanning
                              ? Icons.bluetooth_searching
                              : Icons.bluetooth_disabled,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isScanning ? '正在搜索设备...' : '未发现设备',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _devices.length,
                    itemBuilder: (context, index) {
                      final device = _devices[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.bluetooth,
                            color: _getRssiColor(device.rssi),
                            size: 32,
                          ),
                          title: Text(
                            device.name.isEmpty ? '未命名设备' : device.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                'ID: ${device.id}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    'RSSI: ${device.rssi} dBm',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _getRssiColor(device.rssi),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getRssiColor(
                                        device.rssi,
                                      ).withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      _getRssiText(device.rssi),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: _getRssiColor(device.rssi),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _connectDevice(device),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isScanning ? _stopScan : _startScan,
        icon: Icon(_isScanning ? Icons.stop : Icons.refresh),
        label: Text(_isScanning ? '停止扫描' : '重新扫描'),
      ),
    );
  }
}
