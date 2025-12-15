import 'dart:async';

import '../../constants/alloop_commands.dart';
import '../../protocol/alloop_protocol_handler.dart';
import '../../protocol/frame_assembler.dart';
import '../../../models/realtime/measurement_result.dart';
import '../../../models/realtime/sport_record.dart';
import '../../../models/realtime/ppg_data.dart';
import '../../../models/realtime/acc_data.dart';
import '../../../models/realtime/verification_data.dart';
import '../../../models/realtime/gyro_data.dart';
import '../../../models/realtime/sflp_data.dart';
import '../../../models/realtime/offline_osa_data.dart';
import 'base/base_business_manager.dart';
import 'base/stream_manager.dart';

/// 实时数据管理器
///
/// 负责处理设备主动推送的实时数据流，包括:
/// - 实时测量结果 (心率/血氧) - 0x15
/// - 实时运动记录 - 0x42
/// - 实时 PPG 数据 (分帧) - 0x12
/// - 实时 ACC 数据 (分帧) - 0x13
/// - 算法验证数据 (工厂模式) - 0x16, 0x17
/// - 离线OSA数据 (历史数据，但工作方式类似实时数据) - 0x48
///
/// 核心功能:
/// - 分帧数据重组 (PPG, ACC)
/// - Fire-and-forget ACK 响应（OSA数据除外，无需应答）
/// - 多设备支持
/// - 自动资源清理
class RealtimeDataManager extends BaseBusinessManager {
  // ==================== StreamManager 实例 ====================

  /// 实时测量结果流管理器 (0x15)
  late final StreamManager<MeasurementResult> _measurementStreamManager;

  /// 实时运动记录流管理器 (0x42)
  late final StreamManager<SportRecord> _sportRecordStreamManager;

  /// 实时 PPG 数据流管理器 (0x12)
  late final StreamManager<PpgData> _ppgDataStreamManager;

  /// 实时 ACC 数据流管理器 (0x13)
  late final StreamManager<AccData> _accDataStreamManager;

  /// 算法验证心率流管理器 (0x16)
  late final StreamManager<VerificationHrData> _verificationHrStreamManager;

  /// 算法验证血氧流管理器 (0x17)
  late final StreamManager<VerificationSpo2Data> _verificationSpo2StreamManager;

  /// 陀螺仪数据流管理器 (0x14)
  late final StreamManager<GyroData> _gyroDataStreamManager;

  /// 四元数数据流管理器 (0x18)
  late final StreamManager<SflpData> _sflpDataStreamManager;

  /// 离线OSA数据流管理器 (0x48)
  late final StreamManager<OfflineOsaData> _offlineOsaDataStreamManager;

  // ==================== 分帧缓存 ====================

  /// PPG 分帧组装器缓存 (deviceId -> packCount -> FrameAssembler)
  final Map<String, Map<int, FrameAssembler>> _ppgAssemblers = {};

  /// ACC 分帧组装器缓存 (deviceId -> packCount -> FrameAssembler)
  final Map<String, Map<int, FrameAssembler>> _accAssemblers = {};

  /// Gyro 分帧组装器缓存 (deviceId -> packCount -> FrameAssembler)
  final Map<String, Map<int, FrameAssembler>> _gyroAssemblers = {};

  /// SFLP 分帧组装器缓存 (deviceId -> packCount -> FrameAssembler)
  final Map<String, Map<int, FrameAssembler>> _sflpAssemblers = {};

  // ==================== 构造函数 ====================

  RealtimeDataManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'RealtimeDataManager') {
    _measurementStreamManager = StreamManager<MeasurementResult>(
      'MeasurementResult',
    );
    _sportRecordStreamManager = StreamManager<SportRecord>('SportRecord');
    _ppgDataStreamManager = StreamManager<PpgData>('PpgData');
    _accDataStreamManager = StreamManager<AccData>('AccData');
    _verificationHrStreamManager = StreamManager<VerificationHrData>(
      'VerificationHrData',
    );
    _verificationSpo2StreamManager = StreamManager<VerificationSpo2Data>(
      'VerificationSpo2Data',
    );
    _gyroDataStreamManager = StreamManager<GyroData>('GyroData');
    _sflpDataStreamManager = StreamManager<SflpData>('SflpData');
    _offlineOsaDataStreamManager = StreamManager<OfflineOsaData>('OfflineOsaData');
  }

  // ==================== 公开 API: 获取流 ====================

  /// 获取实时测量结果流
  ///
  /// 包括心率测量和血氧测量结果 (协议 0x15)
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getMeasurementResultStream(deviceId).listen((result) {
  ///   if (result.type == 0x00) {
  ///     print('心率: ${result.hr} bpm');
  ///   } else if (result.type == 0x01) {
  ///     print('血氧: ${result.spo2}%');
  ///   }
  /// });
  /// ```
  Stream<MeasurementResult> getMeasurementResultStream(String deviceId) {
    return _measurementStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToMeasurementResult(id),
    );
  }

  /// 获取实时运动记录流
  ///
  /// 实时上传的运动模式记录数据 (协议 0x42)
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getSportRecordStream(deviceId).listen((record) {
  ///   print('心率: ${record.hr}, 步数: ${record.steps}');
  /// });
  /// ```
  Stream<SportRecord> getSportRecordStream(String deviceId) {
    return _sportRecordStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToSportRecord(id),
    );
  }

  /// 获取实时 PPG 数据流
  ///
  /// PPG 原始数据,包含 4 路 LED 信号 (协议 0x12)
  ///
  /// **注意**: PPG 数据采用分帧传输,SDK 自动完成重组
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getPpgDataStream(deviceId).listen((ppgData) {
  ///   for (var sample in ppgData.samples) {
  ///     print('绿光: ${sample.ledG}');
  ///   }
  /// });
  /// ```
  Stream<PpgData> getPpgDataStream(String deviceId) {
    return _ppgDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToPpgData(id),
    );
  }

  /// 获取实时 ACC 数据流
  ///
  /// 三轴加速度数据 (协议 0x13)
  ///
  /// **注意**: ACC 数据采用分帧传输,SDK 自动完成重组
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getAccDataStream(deviceId).listen((accData) {
  ///   for (var sample in accData.samples) {
  ///     print('X: ${sample.accelX}, Y: ${sample.accelY}, Z: ${sample.accelZ}');
  ///   }
  /// });
  /// ```
  Stream<AccData> getAccDataStream(String deviceId) {
    return _accDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToAccData(id),
    );
  }

  /// 获取算法验证心率流 (工厂模式)
  ///
  /// 工厂模式下用于心率算法验证的完整测量数据 (协议 0x16)
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getVerificationHrStream(deviceId).listen((data) {
  ///   print('心率: ${data.hr}, HRV: ${data.hrv}');
  /// });
  /// ```
  Stream<VerificationHrData> getVerificationHrStream(String deviceId) {
    return _verificationHrStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToVerificationHr(id),
    );
  }

  /// 获取算法验证血氧流 (工厂模式)
  ///
  /// 工厂模式下用于血氧算法验证的测量数据 (协议 0x17)
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getVerificationSpo2Stream(deviceId).listen((data) {
  ///   print('血氧: ${data.spo2}%');
  /// });
  /// ```
  Stream<VerificationSpo2Data> getVerificationSpo2Stream(String deviceId) {
    return _verificationSpo2StreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToVerificationSpo2(id),
    );
  }

  /// 获取实时陀螺仪数据流 (工厂模式)
  ///
  /// 三轴陀螺仪数据 (协议 0x14)
  ///
  /// **注意**: Gyro 数据采用分帧传输,SDK 自动完成重组
  /// **注意**: Gyro 数据仅在工厂模式下有效
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getGyroDataStream(deviceId).listen((gyroData) {
  ///   for (var sample in gyroData.samples) {
  ///     print('X: ${sample.gyroX}, Y: ${sample.gyroY}, Z: ${sample.gyroZ}');
  ///   }
  /// });
  /// ```
  Stream<GyroData> getGyroDataStream(String deviceId) {
    return _gyroDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToGyroData(id),
    );
  }

  /// 获取实时四元数数据流 (工厂模式)
  ///
  /// 四元数姿态数据（SFLP - Sensor Fusion Low Power）(协议 0x18)
  ///
  /// **注意**: SFLP 数据采用分帧传输,SDK 自动完成重组
  /// **注意**: SFLP 数据仅在工厂模式下有效
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getSflpDataStream(deviceId).listen((sflpData) {
  ///   for (var sample in sflpData.samples) {
  ///     print('X: ${sample.sflpX}, Y: ${sample.sflpY}, Z: ${sample.sflpZ}, W: ${sample.sflpW}');
  ///   }
  /// });
  /// ```
  Stream<SflpData> getSflpDataStream(String deviceId) {
    return _sflpDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToSflpData(id),
    );
  }

  /// 获取离线OSA数据流
  ///
  /// 离线OSA数据属于历史数据，但工作方式类似实时数据推送（协议 0x48）
  ///
  /// **重要说明**：
  /// - 需要通过启动OSAS监测模式触发（AlloopDevice.startOsasMonitoring()）
  /// - **无需应答**：监听到0x48时不需要发送0xC8，避免影响同步效率
  ///
  /// 使用示例:
  /// ```dart
  /// realtimeManager.getOfflineOsaDataStream(deviceId).listen((osaData) {
  ///   print('剩余PPG条数: ${osaData.restLen}');
  ///   print('起始UTC: ${osaData.startUtc}');
  ///   for (final spo2Data in osaData.spo2Data) {
  ///     print('血氧: ${spo2Data.spo2}%');
  ///     for (final ppgSample in spo2Data.ppgSamples) {
  ///       print('PPG - G: ${ppgSample.ledG}, RedAmb: ${ppgSample.ledRedAmb}, IR: ${ppgSample.ledIr}');
  ///     }
  ///   }
  /// });
  /// ```
  Stream<OfflineOsaData> getOfflineOsaDataStream(String deviceId) {
    return _offlineOsaDataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (id) => _subscribeToOfflineOsaData(id),
    );
  }

  // ==================== 私有方法: 订阅协议层数据 ====================

  /// 订阅实时测量结果 (0x15)
  void _subscribeToMeasurementResult(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeMeasurementSync)
        .listen((response) {
          try {
            final result = MeasurementResult.fromBytes(response.content);
            _measurementStreamManager.add(deviceId, result);

            log('Measurement result received: type=${result.type}');

            // Fire-and-forget ACK
            protocolHandler.sendAck(
              deviceId,
              AlloopCommand.realTimeMeasurementSyncConfirm,
            );
          } catch (e) {
            log('Failed to parse measurement result: $e');
          }
        });

    _measurementStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅实时运动记录 (0x42)
  void _subscribeToSportRecord(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeSportRecordSync)
        .listen((response) {
          try {
            final record = SportRecord.fromBytes(response.content);
            _sportRecordStreamManager.add(deviceId, record);

            log(
              'Sport record received: hr=${record.hr}, steps=${record.steps}',
            );

            // Fire-and-forget ACK
            protocolHandler.sendAck(
              deviceId,
              AlloopCommand.realTimeSportRecordSyncConfirm,
            );
          } catch (e) {
            log('Failed to parse sport record: $e');
          }
        });

    _sportRecordStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅实时 PPG 数据 (0x12, 分帧)
  void _subscribeToPpgData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimePpgDataSync)
        .listen((response) {
          try {
            _handlePpgFrame(deviceId, response.content);
          } catch (e) {
            log('Failed to handle PPG frame: $e');
          }
        });

    _ppgDataStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅实时 ACC 数据 (0x13, 分帧)
  void _subscribeToAccData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeAccDataSync)
        .listen((response) {
          try {
            _handleAccFrame(deviceId, response.content);
          } catch (e) {
            log('Failed to handle ACC frame: $e');
          }
        });

    _accDataStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅算法验证心率 (0x16)
  void _subscribeToVerificationHr(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.verificationHrSync)
        .listen((response) {
          try {
            final data = VerificationHrData.fromBytes(response.content);
            _verificationHrStreamManager.add(deviceId, data);

            log('Verification HR received: hr=${data.hr}');

            // Fire-and-forget ACK
            protocolHandler.sendAck(
              deviceId,
              AlloopCommand.verificationHrSyncConfirm,
            );
          } catch (e) {
            log('Failed to parse verification HR: $e');
          }
        });

    _verificationHrStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅算法验证血氧 (0x17)
  void _subscribeToVerificationSpo2(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.verificationSpo2Sync)
        .listen((response) {
          try {
            final data = VerificationSpo2Data.fromBytes(response.content);
            _verificationSpo2StreamManager.add(deviceId, data);

            log('Verification SpO2 received: spo2=${data.spo2}');

            // Fire-and-forget ACK
            protocolHandler.sendAck(
              deviceId,
              AlloopCommand.verificationSpo2SyncConfirm,
            );
          } catch (e) {
            log('Failed to parse verification SpO2: $e');
          }
        });

    _verificationSpo2StreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅实时陀螺仪数据 (0x14, 分帧)
  void _subscribeToGyroData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeGyroDataSync)
        .listen((response) {
          try {
            _handleGyroFrame(deviceId, response.content);
          } catch (e) {
            log('Failed to handle Gyro frame: $e');
          }
        });

    _gyroDataStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅实时四元数数据 (0x18, 分帧)
  void _subscribeToSflpData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.realTimeQuaternionDataSync)
        .listen((response) {
          try {
            _handleSflpFrame(deviceId, response.content);
          } catch (e) {
            log('Failed to handle SFLP frame: $e');
          }
        });

    _sflpDataStreamManager.addSubscription(deviceId, subscription);
  }

  /// 订阅离线OSA数据 (0x48)
  void _subscribeToOfflineOsaData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.offlineOsaDataSync)
        .listen((response) {
          try {
            final osaData = OfflineOsaData.fromBytes(response.content);
            _offlineOsaDataStreamManager.add(deviceId, osaData);

            // 注意：OSA离线数据无需应答，避免影响同步效率
            log('Received offline OSA data: ${osaData.spo2Data.length} groups, ${osaData.totalPpgSamples} PPG samples');
          } catch (e) {
            log('Failed to handle offline OSA data: $e');
          }
        });

    _offlineOsaDataStreamManager.addSubscription(deviceId, subscription);
  }

  // ==================== 私有方法: 分帧处理 ====================

  /// 通用分帧数据处理器
  ///
  /// 该方法提取了 PPG、ACC、Gyro、SFLP 四种分帧数据的共同处理逻辑，
  /// 通过泛型参数和函数回调实现类型安全的代码复用。
  ///
  /// 核心流程:
  /// 1. 验证帧长度（最少 5 字节）
  /// 2. 解析帧头（PackCount, FrameTotal, FrameSeq）
  /// 3. 初始化/获取 FrameAssembler
  /// 4. 添加帧数据（跳过 5 字节帧头）
  /// 5. 检查是否完整，若完整则重组数据
  /// 6. 解析数据并发送到流
  /// 7. 发送 ACK 确认
  /// 8. 清理组装器
  void _handleFramedData<T>({
    required String deviceId,
    required List<int> frameData,
    required Map<String, Map<int, FrameAssembler>> assemblerCache,
    required StreamManager<T> streamManager,
    required T Function(List<int>) parser,
    required int ackCommand,
    required String dataTypeName,
  }) {
    // 1. 验证帧长度
    if (frameData.length < 5) {
      log('Invalid $dataTypeName frame: too short (${frameData.length} bytes)');
      return;
    }

    // 2. 解析帧头
    final packCount = (frameData[0] << 8) | frameData[1]; // PackCount (2 bytes)
    final frameTotal = frameData[2]; // FrameTotal (1 byte)
    final frameSeq = frameData[3]; // FrameSeq (1 byte)

    // 3. 初始化设备的组装器缓存
    assemblerCache.putIfAbsent(deviceId, () => {});

    // 获取或创建该 packCount 的组装器
    if (!assemblerCache[deviceId]!.containsKey(packCount)) {
      assemblerCache[deviceId]![packCount] = FrameAssembler(
        packCount: packCount,
        frameTotal: frameTotal,
        timeout: Duration(seconds: 5),
        onTimeout: () {
          log('$dataTypeName frame timeout: device=$deviceId, pack=$packCount');
          assemblerCache[deviceId]?.remove(packCount);
        },
      );
    }

    final assembler = assemblerCache[deviceId]![packCount]!;

    // 4. 添加帧数据（跳过前 5 字节的帧头）
    try {
      assembler.addFrame(frameSeq, frameData.sublist(5));
    } catch (e) {
      log('Failed to add $dataTypeName frame: $e');
      return;
    }

    // 5. 检查是否完整
    if (assembler.isComplete) {
      try {
        // 6. 重组完整数据
        final fullData = assembler.reassemble();

        // 7. 解析数据并发送到流
        final data = parser(fullData);
        streamManager.add(deviceId, data);

        log('$dataTypeName data reassembled: pack=$packCount');

        // 8. Fire-and-forget ACK
        protocolHandler.sendAck(
          deviceId,
          ackCommand,
          content: [
            (packCount >> 8) & 0xFF,
            packCount & 0xFF,
            0x00, // Status: 接收成功
          ],
        );

        // 9. 清理组装器
        assemblerCache[deviceId]?.remove(packCount);
      } catch (e) {
        log('Failed to reassemble $dataTypeName data: $e');
      }
    }
  }

  /// 处理 PPG 分帧数据
  void _handlePpgFrame(String deviceId, List<int> frameData) {
    _handleFramedData<PpgData>(
      deviceId: deviceId,
      frameData: frameData,
      assemblerCache: _ppgAssemblers,
      streamManager: _ppgDataStreamManager,
      parser: PpgData.fromBytes,
      ackCommand: AlloopCommand.realTimePpgDataSyncConfirm,
      dataTypeName: 'PPG',
    );
  }

  /// 处理 ACC 分帧数据
  void _handleAccFrame(String deviceId, List<int> frameData) {
    _handleFramedData<AccData>(
      deviceId: deviceId,
      frameData: frameData,
      assemblerCache: _accAssemblers,
      streamManager: _accDataStreamManager,
      parser: AccData.fromBytes,
      ackCommand: AlloopCommand.realTimeAccDataSyncConfirm,
      dataTypeName: 'ACC',
    );
  }

  /// 处理 Gyro 分帧数据
  void _handleGyroFrame(String deviceId, List<int> frameData) {
    _handleFramedData<GyroData>(
      deviceId: deviceId,
      frameData: frameData,
      assemblerCache: _gyroAssemblers,
      streamManager: _gyroDataStreamManager,
      parser: GyroData.fromBytes,
      ackCommand: AlloopCommand.realTimeGyroDataSyncConfirm,
      dataTypeName: 'Gyro',
    );
  }

  /// 处理 SFLP (四元数) 分帧数据
  void _handleSflpFrame(String deviceId, List<int> frameData) {
    _handleFramedData<SflpData>(
      deviceId: deviceId,
      frameData: frameData,
      assemblerCache: _sflpAssemblers,
      streamManager: _sflpDataStreamManager,
      parser: SflpData.fromBytes,
      ackCommand: AlloopCommand.realTimeQuaternionDataSyncConfirm,
      dataTypeName: 'SFLP',
    );
  }

  // ==================== 资源清理 ====================

  /// 清除指定设备的资源
  Future<void> clearDevice(String deviceId) async {
    log('Clearing device resources: $deviceId');

    // 清理流资源
    await _measurementStreamManager.clearDevice(deviceId);
    await _sportRecordStreamManager.clearDevice(deviceId);
    await _ppgDataStreamManager.clearDevice(deviceId);
    await _accDataStreamManager.clearDevice(deviceId);
    await _verificationHrStreamManager.clearDevice(deviceId);
    await _verificationSpo2StreamManager.clearDevice(deviceId);
    await _gyroDataStreamManager.clearDevice(deviceId);
    await _sflpDataStreamManager.clearDevice(deviceId);

    // 清理分帧缓存
    _ppgAssemblers[deviceId]?.values.forEach(
      (assembler) => assembler.dispose(),
    );
    _ppgAssemblers.remove(deviceId);

    _accAssemblers[deviceId]?.values.forEach(
      (assembler) => assembler.dispose(),
    );
    _accAssemblers.remove(deviceId);

    _gyroAssemblers[deviceId]?.values.forEach(
      (assembler) => assembler.dispose(),
    );
    _gyroAssemblers.remove(deviceId);

    _sflpAssemblers[deviceId]?.values.forEach(
      (assembler) => assembler.dispose(),
    );
    _sflpAssemblers.remove(deviceId);
  }

  @override
  Future<void> dispose() async {
    log('Disposing RealtimeDataManager');

    // 释放所有流资源
    await _measurementStreamManager.dispose();
    await _sportRecordStreamManager.dispose();
    await _ppgDataStreamManager.dispose();
    await _accDataStreamManager.dispose();
    await _verificationHrStreamManager.dispose();
    await _verificationSpo2StreamManager.dispose();
    await _gyroDataStreamManager.dispose();
    await _sflpDataStreamManager.dispose();
    await _offlineOsaDataStreamManager.dispose();

    // 清理所有分帧缓存
    for (var assemblers in _ppgAssemblers.values) {
      for (var assembler in assemblers.values) {
        assembler.dispose();
      }
    }
    _ppgAssemblers.clear();

    for (var assemblers in _accAssemblers.values) {
      for (var assembler in assemblers.values) {
        assembler.dispose();
      }
    }
    _accAssemblers.clear();

    for (var assemblers in _gyroAssemblers.values) {
      for (var assembler in assemblers.values) {
        assembler.dispose();
      }
    }
    _gyroAssemblers.clear();

    for (var assemblers in _sflpAssemblers.values) {
      for (var assembler in assemblers.values) {
        assembler.dispose();
      }
    }
    _sflpAssemblers.clear();

    super.dispose();
  }
}
