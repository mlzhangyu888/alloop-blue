import 'dart:async';
import 'package:flutter/material.dart';
import 'package:alloop_blue/alloop_blue.dart';

/// 设备详情页面
class DeviceDetailPage extends StatefulWidget {
  final AlloopDevice device;

  const DeviceDetailPage({super.key, required this.device});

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
    super.dispose();
  }

  /// 初始化连接状态监听
  void _initConnectionState() {
    _connectionStateSubscription = widget.device.connectionStateStream?.listen((
      state,
    ) {
      setState(() {
        _isConnected = state == BleConnectionState.connected;
        if (!_isConnected) {
          _isAuthorized = false;
          _authResponse = null;
        }
      });
    });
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('连接成功')));
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      }
    }
  }

  /// 断开连接
  Future<void> _disconnectDevice() async {
    try {
      print("DeviceDetailPage =====> _disconnectDevice: ${widget.device.id}");
      await widget.device.disconnect();
      setState(() {
        _isConnected = false;
        _isAuthorized = false;
        _authResponse = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已断开连接')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('断开连接失败: $e')));
      }
    }
  }

  /// 授权设备
  Future<void> _authorizeDevice() async {
    setState(() {
      _isAuthorizing = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.device.authorize();
      print("DeviceDetailPage =====> authorizeDevice: $response");
      setState(() {
        _isAuthorizing = false;
        _isAuthorized = true;
        _authResponse = response;
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('授权成功')));
      }
    } catch (e) {
      setState(() {
        _isAuthorizing = false;
        _errorMessage = '授权失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      }
    }
  }

  /// 一键连接并授权
  Future<void> _connectAndAuthorize() async {
    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.device.connectAndAuthorize();
      print("DeviceDetailPage =====> _connectAndAuthorize: $response");
      setState(() {
        _isConnecting = false;
        _isConnected = true;
        _isAuthorized = true;
        _authResponse = response;
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('连接并授权成功')));
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接或授权失败: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage!)));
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              '设备名称',
              widget.device.name.isEmpty ? '未命名设备' : widget.device.name,
            ),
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Icon(
                  _isConnected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isConnecting ? null : _connectAndAuthorize,
                    icon: _isConnecting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.flash_on),
                    label: Text(_isConnecting ? '处理中...' : '一键连接并授权'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ],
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (_isAuthorized)
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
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
            if (!_isAuthorized)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isAuthorizing ? null : _authorizeDevice,
                  icon: _isAuthorizing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.vpn_key),
                  label: Text(_isAuthorizing ? '授权中...' : '授权设备'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            if (_isAuthorized)
              const Text(
                '设备已完成授权，可以开始使用设备功能',
                style: TextStyle(color: Colors.grey, fontSize: 14),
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // 基础状态
            _buildInfoRow('电池电量', '${response.batteryLevel}%'),
            _buildInfoRow('设备状态', _getDeviceStateText(response.deviceState)),
            _buildInfoRow('电压', '${response.voltage} mV'),

            const Divider(height: 24),
            const Text(
              '运动与温度',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('当日步数', '${response.steps} 步'),
            _buildInfoRow(
              '体温 A',
              response.tempA != null
                  ? '${response.tempA!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 B',
              response.tempB != null
                  ? '${response.tempB!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 C',
              response.tempC != null
                  ? '${response.tempC!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),
            _buildInfoRow(
              '体温 D',
              response.tempD != null
                  ? '${response.tempD!.toStringAsFixed(1)} °C'
                  : '未测量',
            ),

            const Divider(height: 24),
            const Text(
              '硬件信息',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('指环尺寸', '${response.ringSize}'),
            _buildInfoRow('MTU', '${response.mtu}'),
            _buildInfoRow('节能模式', response.isEcoMode ? '开启' : '关闭'),
            _buildInfoRow('OSA 监测', response.isOsaMonitoring ? '进行中' : '未开启'),
            _buildInfoRow(
              '运动监测',
              response.isSportsMonitorEnabled ? '开启' : '关闭',
            ),

            const Divider(height: 24),
            const Text(
              '用户信息',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow('性别', response.genderText),
            _buildInfoRow('年龄', '${response.age} 岁'),
            _buildInfoRow('身高', '${response.height} cm'),
            _buildInfoRow('体重', '${response.weight} kg'),

            const Divider(height: 24),
            const Text(
              '历史数据',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              '心率血氧',
              response.hasHeartRateHistory ? '有待同步数据' : '无',
            ),
            _buildInfoRow('运动数据', response.hasSportsHistory ? '有待同步数据' : '无'),
            _buildInfoRow('活动数据', response.hasActivityHistory ? '有待同步数据' : '无'),
            _buildInfoRow('离线 OSA', response.hasOfflineOsa ? '有待同步数据' : '无'),
          ],
        ),
      ),
    );
  }

  /// 获取设备状态文本
  String _getDeviceStateText(DeviceState state) {
    switch (state) {
      case DeviceState.bind:
        return '待绑定';
      case DeviceState.idle:
        return '空闲';
      case DeviceState.wearing:
        return '佩戴中';
      case DeviceState.measuring:
        return '测量中';
      case DeviceState.inbox:
        return '在充电仓';
      case DeviceState.factory_:
        return '工厂模式';
      case DeviceState.sports:
        return '运动模式';
      case DeviceState.sleep:
        return '睡眠状态';
    }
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
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
