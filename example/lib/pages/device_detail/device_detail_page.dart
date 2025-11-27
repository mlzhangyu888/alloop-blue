import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import '../../utils/snack_bar_utils.dart';
import 'widgets/auth_response_card.dart';
import 'widgets/authorization_card.dart';
import 'widgets/connection_card.dart';

// 导入拆分的 Widget 组件
import 'widgets/device_info_card.dart';
import 'widgets/device_status_card.dart';

/// 设备详情页面
///
/// 展示设备信息、连接状态、授权状态、设备状态等
/// 并提供设备连接、授权、状态查询等功能
class DeviceDetailPage extends StatefulWidget {
  final AlloopDevice device;

  const DeviceDetailPage({super.key, required this.device});

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage> {
  // ========== 状态变量 ==========
  bool _isConnecting = false;
  bool _isAuthorizing = false;
  bool _isConnected = false;
  bool _isAuthorized = false;
  String? _errorMessage;

  // 授权相关
  AuthResponse? _authResponse;

  // WorkModeResponse? _workModeResponse; // 保留用于未来扩展

  // 设备状态相关
  DeviceStatus? _latestDeviceStatus;
  bool _isQueryingStatus = false;
  DateTime? _lastStatusUpdateTime;

  // 流订阅
  StreamSubscription<BleConnectionState>? _connectionStateSubscription;
  StreamSubscription<DeviceStatus>? _deviceStatusSubscription;
  StreamSubscription<EventStatus>? _eventStatusSubscription;

  // ========== 生命周期 ==========

  @override
  void initState() {
    super.initState();
    _initConnectionState();
  }

  @override
  void dispose() {
    _connectionStateSubscription?.cancel();
    _deviceStatusSubscription?.cancel();
    _eventStatusSubscription?.cancel();
    super.dispose();
  }

  // ========== 初始化 ==========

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
          // 设备断开时停止状态监听
          _stopStatusMonitoring();
        }
      });
    });
  }

  // ========== 设备操作 ==========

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

      showSuccessSnackBar('连接成功');
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接失败: $e';
      });

      showErrorSnackBar(_errorMessage!);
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

      showSuccessSnackBar('已断开连接');
    } catch (e) {
      showErrorSnackBar('断开连接失败: $e');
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

      showSuccessSnackBar('授权成功');
    } catch (e) {
      setState(() {
        _isAuthorizing = false;
        _errorMessage = '授权失败: $e';
      });

      showErrorSnackBar(_errorMessage!);
    }
  }

  /// 一键连接并授权（包含工作模式设置）
  ///
  /// 完整的设备初始化流程：
  /// 1. 连接设备
  /// 2. 授权设备
  /// 3. 设置工作模式为工厂模式（调试期默认模式）
  Future<void> _connectAndAuthorize() async {
    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      // 1. 连接并授权
      final authResponse = await widget.device.connectAndAuthorize();
      print("DeviceDetailPage =====> Authorization success: $authResponse");

      setState(() {
        _isAuthorized = true;
        _authResponse = authResponse;
      });

      // 2. 设置工作模式为工厂模式（调试期默认模式）
      //
      // 【为什么使用工厂模式】
      // - 工厂模式（WorkMode.factory）是调试和开发期间的默认模式
      // - 该模式允许访问所有设备功能，便于调试和测试
      // - 正常模式（WorkMode.normal）和绑定模式（WorkMode.binding）的具体业务逻辑
      //   产品团队尚未最终确定，因此当前示例使用工厂模式
      //
      // 【心跳间隔设置】
      // - heartbeatInterval: 0 表示不启用心跳保活
      // - 生产环境中可根据需要设置心跳间隔（单位：30秒倍数）
      //   例如：heartbeatInterval: 2 表示每 60 秒发送一次心跳
      //
      // 【错误处理策略】
      // - 工作模式设置失败不影响已授权状态
      // - 使用嵌套 try-catch 确保授权成功的情况下即使工作模式设置失败，
      //   用户仍能访问已授权的设备
      try {
        final workModeResponse = await widget.device.setWorkMode(
          mode: WorkMode.factory_,
          heartbeatInterval: 0,
        );
        print(
          "DeviceDetailPage =====> Work mode set success: $workModeResponse",
        );

        setState(() {
          _isConnecting = false;
          _isConnected = true;
        });

        // 3. 启动设备状态和事件监听
        _startStatusMonitoring();

        showSuccessSnackBar('连接、授权并设置工作模式成功');
      } catch (workModeError) {
        // 工作模式设置失败不影响已授权状态
        setState(() {
          _isConnecting = false;
          _isConnected = true;
        });

        print("DeviceDetailPage =====> Work mode set failed: $workModeError");

        showErrorSnackBar('工作模式设置失败: $workModeError');
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _errorMessage = '连接或授权失败: $e';
      });

      showErrorSnackBar(_errorMessage!);
    }
  }

  /// 查询设备状态
  ///
  /// 【主动查询 vs 被动监听】
  /// - 主动查询：发送协议指令（0x07），立即获取设备最新状态
  /// - 被动监听：订阅状态流，设备主动推送状态变化（0x10）
  ///
  /// 【使用场景】
  /// - 需要立即获取最新数据时使用主动查询
  /// - 日常监控使用被动监听即可（本示例已启用）
  /// - 查询结果会自动同步到状态流，触发 UI 更新
  ///
  /// 【返回数据】
  /// 包括电量、设备状态、步数、温度（A/B/C/D）、电压、历史数据标志位等
  Future<void> _queryDeviceStatus() async {
    setState(() {
      _isQueryingStatus = true;
      _errorMessage = null;
    });

    try {
      final status = await widget.device.queryDeviceStatus();
      print("DeviceDetailPage =====> Device status queried: $status");

      setState(() {
        _isQueryingStatus = false;
        _latestDeviceStatus = status;
        _lastStatusUpdateTime = DateTime.now();
      });

      showSuccessSnackBar('设备状态查询成功');
    } catch (e) {
      setState(() {
        _isQueryingStatus = false;
        _errorMessage = '查询设备状态失败: $e';
      });

      print("DeviceDetailPage =====> Query device status failed: $e");

      showErrorSnackBar(_errorMessage!);
    }
  }

  // ========== 状态监听 ==========

  /// 启动状态监听
  ///
  /// 订阅设备状态流和事件流，实现实时状态更新。
  ///
  /// 【状态流监听】
  /// - 监听设备状态同步消息（协议指令 0x10）
  /// - 设备会主动推送状态变化（电量、温度、步数等）
  /// - SDK 自动发送应答包（0x90）确认接收，无需应用层处理
  ///
  /// 【事件流监听】
  /// - 监听设备事件消息（协议指令 0x11）
  /// - 包括充电事件、硬件故障、久坐提醒、电量通知等
  /// - SDK 自动发送应答包（0x91）确认接收，无需应用层处理
  ///
  /// 【事件处理策略】
  /// 根据事件严重程度采用不同的 UI 反馈：
  /// - 硬件故障（如电池故障、传感器故障）→ AlertDialog 阻断式提醒
  /// - 普通事件（如电量不足、久坐提醒）→ SnackBar 非阻断式提醒
  void _startStatusMonitoring() {
    print("DeviceDetailPage =====> Starting status monitoring");

    // ========== 设备状态流订阅 ==========
    // 订阅设备状态流（设备主动上报 0x10）
    // 每次设备推送状态更新时，自动刷新 UI 显示
    _deviceStatusSubscription = widget.device.deviceStatusStream.listen(
      (status) {
        print("DeviceDetailPage =====> Device status updated: $status");

        setState(() {
          _latestDeviceStatus = status;
          _lastStatusUpdateTime = DateTime.now();
        });
      },
      onError: (error) {
        print("DeviceDetailPage =====> Device status stream error: $error");
      },
    );

    // ========== 事件流订阅 ==========
    // 订阅事件状态流（设备主动上报 0x11）
    // 根据事件严重程度采用不同的 UI 反馈策略
    _eventStatusSubscription = widget.device.eventStatusStream.listen(
      (event) {
        print("DeviceDetailPage =====> Event received: $event");

        // 【策略1】严重错误 → AlertDialog 阻断式提醒
        // 硬件故障（0x10-0x15）属于无法自动恢复的严重问题，需要用户知晓
        if (event.isHardwareFault && mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.error, color: Colors.red),
                  SizedBox(width: 8),
                  Text('硬件故障'),
                ],
              ),
              content: Text(event.errorDescription),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('确定'),
                ),
              ],
            ),
          );
        }
        // 【策略2】普通事件 → SnackBar 非阻断式提醒
        // 包括充电事件、久坐提醒、电量通知等，不影响用户正常操作
        else if (mounted) {
          String message = '';

          // 错误事件（如充电温度过高、充电接触不良等）
          if (event.hasError) {
            message = event.errorDescription;
          }
          // 通知事件（如久坐提醒、电量不足、充电完成等）
          else if (event.hasNotification) {
            message = event.notificationDescription;
          }

          if (message.isNotEmpty) {
            showSnackBar(message, duration: const Duration(seconds: 3));
          }
        }
      },
      onError: (error) {
        print("DeviceDetailPage =====> Event status stream error: $error");
      },
    );
  }

  /// 停止状态监听
  void _stopStatusMonitoring() {
    print("DeviceDetailPage =====> Stopping status monitoring");

    _deviceStatusSubscription?.cancel();
    _deviceStatusSubscription = null;

    _eventStatusSubscription?.cancel();
    _eventStatusSubscription = null;
  }

  // ========== UI 构建 ==========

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
            DeviceInfoCard(device: widget.device),
            const SizedBox(height: 16),

            // 连接状态卡片
            ConnectionCard(
              isConnected: _isConnected,
              isConnecting: _isConnecting,
              onConnect: _connectDevice,
              onConnectAndAuthorize: _connectAndAuthorize,
            ),
            const SizedBox(height: 16),

            // 授权卡片
            if (_isConnected)
              AuthorizationCard(
                isAuthorized: _isAuthorized,
                isAuthorizing: _isAuthorizing,
                isQueryingStatus: _isQueryingStatus,
                onAuthorize: _authorizeDevice,
                onQueryStatus: _queryDeviceStatus,
              ),
            if (_isConnected) const SizedBox(height: 16),

            // 授权响应数据卡片
            if (_authResponse != null)
              AuthResponseCard(response: _authResponse!),
            if (_authResponse != null) const SizedBox(height: 16),

            // 设备状态查询结果卡片
            if (_latestDeviceStatus != null)
              DeviceStatusCard(
                status: _latestDeviceStatus!,
                isMonitoring: _deviceStatusSubscription != null,
                isQueryingStatus: _isQueryingStatus,
                lastStatusUpdateTime: _lastStatusUpdateTime,
                onRefresh: _queryDeviceStatus,
              ),
          ],
        ),
      ),
    );
  }
}
