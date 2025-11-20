import 'dart:async';
import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 设备详情页面
class DeviceDetailPage extends StatefulWidget {
  final AlloopDevice device;

  const DeviceDetailPage({
    super.key,
    required this.device,
  });

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage> {
  bool _isConnecting = false;
  bool _isAuthorizing = false;
  bool _isConnected = false;
  bool _isAuthorized = false;
  String? _errorMessage;

  // 授权相关
  final _macController = TextEditingController();
  AuthResponse? _authResponse;

  // 连接状态订阅
  StreamSubscription<BleConnectionState>? _connectionStateSubscription;

  @override
  void initState() {
    super.initState();
    _initConnectionState();
  }

  @override
  void dispose() {
    _connectionStateSubscription?.cancel();
    _macController.dispose();
    super.dispose();
  }

  /// 初始化连接状态监听
  void _initConnectionState() {
    _connectionStateSubscription = widget.device.connectionStateStream?.listen(
      (state) {
        setState(() {
          _isConnected = state == BleConnectionState.connected;
          if (!_isConnected) {
            _isAuthorized = false;
            _authResponse = null;
          }
        });
      },
    );
  }

  /// 连接设备
  Future<void> _connectDevice() async {
    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      await widget.device.connect();
      setState(() {
        _isConnecting = false;
        _isConnected = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('连接成功')),
        );
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage!)),
        );
      }
    }
  }

  /// 断开连接
  Future<void> _disconnectDevice() async {
    try {
      await widget.device.disconnect();
      setState(() {
        _isConnected = false;
        _isAuthorized = false;
        _authResponse = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已断开连接')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('断开连接失败: $e')),
        );
      }
    }
  }

  /// 授权设备
  Future<void> _authorizeDevice() async {
    final macAddress = _macController.text.trim();
    if (macAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入设备 MAC 地址')),
      );
      return;
    }

    // 验证 MAC 地址格式 (XX:XX:XX:XX:XX:XX)
    final macRegex = RegExp(r'^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$');
    if (!macRegex.hasMatch(macAddress)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MAC 地址格式不正确，正确格式：AA:BB:CC:DD:EE:FF')),
      );
      return;
    }

    setState(() {
      _isAuthorizing = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.device.authorize(macAddress);
      setState(() {
        _isAuthorizing = false;
        _isAuthorized = true;
        _authResponse = response;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('授权成功')),
        );
      }
    } catch (e) {
      setState(() {
        _isAuthorizing = false;
        _errorMessage = '授权失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage!)),
        );
      }
    }
  }

  /// 一键连接并授权
  Future<void> _connectAndAuthorize() async {
    final macAddress = _macController.text.trim();
    if (macAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入设备 MAC 地址')),
      );
      return;
    }

    // 验证 MAC 地址格式
    final macRegex = RegExp(r'^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$');
    if (!macRegex.hasMatch(macAddress)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MAC 地址格式不正确，正确格式：AA:BB:CC:DD:EE:FF')),
      );
      return;
    }

    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.device.connectAndAuthorize(macAddress);

      setState(() {
        _isConnecting = false;
        _isConnected = true;
        _isAuthorized = true;
        _authResponse = response;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('连接并授权成功')),
        );
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接或授权失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage!)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name.isEmpty ? '未命名设备' : widget.device.name),
        actions: [
          if (_isConnected)
            IconButton(
              icon: const Icon(Icons.bluetooth_disabled),
              onPressed: _disconnectDevice,
              tooltip: '断开连接',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 设备信息卡片
            _buildDeviceInfoCard(),
            const SizedBox(height: 16),

            // 连接状态卡片
            _buildConnectionCard(),
            const SizedBox(height: 16),

            // 授权卡片
            if (_isConnected) _buildAuthorizationCard(),
            if (_isConnected) const SizedBox(height: 16),

            // 授权响应数据卡片
            if (_authResponse != null) _buildAuthResponseCard(),
          ],
        ),
      ),
    );
  }

  /// 设备信息卡片
  Widget _buildDeviceInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设备信息',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('设备名称', widget.device.name.isEmpty ? '未命名设备' : widget.device.name),
            _buildInfoRow('设备 ID', widget.device.id),
            _buildInfoRow('信号强度', '${widget.device.rssi} dBm'),
          ],
        ),
      ),
    );
  }

  /// 连接状态卡片
  Widget _buildConnectionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '连接状态',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Icon(
                  _isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                  color: _isConnected ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  _isConnected ? '已连接' : '未连接',
                  style: TextStyle(
                    color: _isConnected ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!_isConnected)
              ElevatedButton.icon(
                onPressed: _isConnecting ? null : _connectDevice,
                icon: _isConnecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bluetooth_connected),
                label: Text(_isConnecting ? '连接中...' : '连接设备'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 授权卡片
  Widget _buildAuthorizationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '设备授权',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_isAuthorized)
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '已授权',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _macController,
              decoration: const InputDecoration(
                labelText: '设备 MAC 地址',
                hintText: 'AA:BB:CC:DD:EE:FF',
                border: OutlineInputBorder(),
                helperText: '请输入设备的 MAC 地址进行授权',
              ),
              enabled: !_isAuthorizing,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_isAuthorizing || _isAuthorized) ? null : _authorizeDevice,
                    icon: _isAuthorizing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.vpn_key),
                    label: Text(_isAuthorizing ? '授权中...' : '授权'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_isConnecting || _isAuthorizing || _isAuthorized)
                        ? null
                        : _connectAndAuthorize,
                    icon: _isConnecting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.flash_on),
                    label: Text(_isConnecting ? '处理中...' : '一键授权'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 授权响应数据卡片
  Widget _buildAuthResponseCard() {
    final response = _authResponse!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设备状态数据',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('电池电量', '${response.batteryLevel}%'),
            _buildInfoRow('当日步数', '${response.steps} 步'),
            _buildInfoRow('当日距离', '${response.distance} 米'),
            _buildInfoRow('卡路里', '${response.calorie} 千卡'),
            _buildInfoRow('心率', response.heartRate != null ? '${response.heartRate} bpm' : '未测量'),
            _buildInfoRow('血氧', response.spo2 != null ? '${response.spo2}%' : '未测量'),
            _buildInfoRow('体温 A', response.tempA != null
                ? '${response.tempA!.toStringAsFixed(1)} °C'
                : '未测量'),
            _buildInfoRow('体温 B', response.tempB != null
                ? '${response.tempB!.toStringAsFixed(1)} °C'
                : '未测量'),
            const Divider(height: 24),
            _buildInfoRow('历史测量数据', response.hasMeasurementHistory ? '有' : '无'),
            _buildInfoRow('历史运动数据', response.hasSportsHistory ? '有' : '无'),
            _buildInfoRow('历史活动数据', response.hasActivityHistory ? '有' : '无'),
          ],
        ),
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
