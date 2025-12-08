import 'dart:async';

import 'package:alloop_blue/src/core/constants/alloop_commands.dart';
import 'package:alloop_blue/src/core/exceptions/alloop_blue_exception.dart';
import 'package:alloop_blue/src/core/managers/business/base/base_business_manager.dart';
import 'package:alloop_blue/src/core/protocol/alloop_protocol_handler.dart';
import 'package:alloop_blue/src/models/history/history_activity.dart';
import 'package:alloop_blue/src/models/history/history_measurement.dart';
import 'package:alloop_blue/src/models/history/history_sport.dart';

/// 历史数据同步管理器
///
/// 支持双模式历史数据同步：
/// - **普通模式** (< 50 条)：逐条发送，逐条确认
/// - **连续模式** (≥ 50 条)：批量发送，批量确认（带丢包检测）
///
/// ## 支持的数据类型
///
/// 1. **历史测量信息** (0x40/0xC0)：心率、血氧、HRV、呼吸率
/// 2. **历史运动记录** (0x41/0xC1)：运动模式下的心率、步数
/// 3. **历史活动信息V2** (0x47/0xC7)：电量、步数、温度（仅 BOR02）
///
/// ## 工作流程
///
/// ### 普通模式 (< 50 条)
///
/// ```
/// APP 调用 syncHistoryMeasurements()
///     ↓
/// 注册监听器（0x40）
///     ↓
/// 设备发送数据 → APP 解析 → APP 发送 ACK (0xC0) → 回调用户
///     ↓ (循环)
/// restAmount = 0 → 完成
/// ```
///
/// ### 连续模式 (≥ 50 条)
///
/// ```
/// APP 调用 syncHistoryMeasurements()
///     ↓
/// 设备发送切换指令 (0x49) → APP 确认 (0xC9)
///     ↓
/// 设备批量发送数据（不等 ACK）
///     ↓
/// APP 缓存数据到 _ContinuousSyncBuffer
///     ↓
/// 设备发送完成 → APP 检测丢包 → APP 发送完成确认 (0x4B)
///     ↓ (如有丢包)
/// APP 请求重传 → 设备重传 → 循环检测
///     ↓
/// 传输完成 → 回调所有数据
/// ```
///
/// ## 使用示例
///
/// ```dart
/// // 同步历史测量数据（普通模式）
/// await historyDataManager.syncHistoryMeasurements(
///   deviceId,
///   onData: (measurement) {
///     print('心率: ${measurement.hr}, 血氧: ${measurement.spo2}');
///   },
/// );
///
/// // 同步历史运动记录（连续模式）
/// await historyDataManager.syncHistorySportsRecords(
///   deviceId,
///   onData: (record) {
///     print('心率: ${record.hr}, 步数: ${record.steps}');
///   },
/// );
/// ```
class HistoryDataManager extends BaseBusinessManager {
  HistoryDataManager(AlloopProtocolHandler protocolHandler)
    : super(protocolHandler, 'HistoryDataManager');

  // ==================== Stream 接口历史数据同步 ====================

  /// 同步历史测量信息（Stream 接口，自动选择最优传输模式）
  ///
  /// 返回一个 Stream，逐条发送历史测量数据。SDK 自动根据数据量选择传输模式：
  /// - < 50 条：普通模式（逐条发送，逐条确认）
  /// - ≥ 50 条：连续模式（批量发送，丢包检测+重传）
  ///
  /// **协议**:
  /// - 普通模式：0x40/0xC0
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **参数**:
  /// - [deviceId]: 设备 ID
  ///
  /// **返回**:
  /// - `Stream<HistoryMeasurement>`: 历史测量数据流
  ///   - 普通模式：数据立即通过 Stream 发送
  ///   - 连续模式：批量接收后按 seq 顺序逐条发送
  ///   - 同步完成后 Stream 自动关闭
  ///   - 发生错误时通过 Stream 发送错误并关闭
  ///
  /// **使用示例**:
  /// ```dart
  /// // 逐条处理
  /// await for (final measurement in historyDataManager.syncHistoryMeasurements(deviceId)) {
  ///   print('心率: ${measurement.hr}, 血氧: ${measurement.spo2}');
  /// }
  ///
  /// // 收集为列表
  /// final measurements = await historyDataManager.syncHistoryMeasurements(deviceId).toList();
  /// print('总计同步 ${measurements.length} 条记录');
  /// ```
  ///
  /// **异常** (通过 Stream 发送):
  /// - [BleConnectionException]: 设备未连接
  /// - [AlloopProtocolException]: 协议解析错误
  /// - [TimeoutException]: 同步超时
  Stream<HistoryMeasurement> syncHistoryMeasurements(String deviceId) {
    final controller = StreamController<HistoryMeasurement>();

    // 调用内部实现方法
    _syncHistoryMeasurementsInternal(
      deviceId,
      controller: controller,
    ).catchError((error) {
      if (!controller.isClosed) {
        controller.addError(error);
        controller.close();
      }
    });

    return controller.stream;
  }

  /// 同步历史测量信息的内部实现
  ///
  /// 此方法被公开的 Stream 接口调用，处理双模式同步逻辑。
  Future<void> _syncHistoryMeasurementsInternal(
    String deviceId, {
    required StreamController<HistoryMeasurement> controller,
  }) async {
    log('开始同步历史测量信息（Stream 接口）: $deviceId');

    final completer = Completer<void>();
    final buffer = _ContinuousSyncBuffer<HistoryMeasurement>();

    bool isContinuousMode = false;
    int dataType = _HistoryDataType.measurement;

    StreamSubscription? dataSubscription;
    StreamSubscription? switchSubscription;

    try {
      // 1. 监听连续模式切换指令（0x49）
      switchSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historyContinuousSync)
          .listen((response) async {
            try {
              final type = response.content[0]; // continue type
              final recordCnt =
                  (response.content[1] << 8) | response.content[2];

              if (type == _HistoryDataType.measurement) {
                // 切换到连续模式（测量信息）
                log('切换到连续模式：总记录数 = $recordCnt');
                isContinuousMode = true;
                dataType = type;
                buffer.setExpectedCount(recordCnt);

                // 发送切换确认（0xC9）
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historyContinuousSyncResponse,
                );
              }
            } catch (e) {
              log('处理连续模式切换指令失败: $e');
            }
          });

      // 2. 监听历史测量数据（0x40）
      dataSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historyMeasurementsSync)
          .listen((response) async {
            try {
              if (isContinuousMode) {
                // 连续模式：缓存数据（带 seq）
                final measurement = HistoryMeasurement.fromBytes(
                  response.content,
                  seq: buffer.receivedCount, // 使用接收计数作为 seq
                );
                buffer.add(buffer.receivedCount, measurement);

                log(
                  '缓存数据: seq=${buffer.receivedCount - 1}, '
                  'received=${buffer.receivedCount}/${buffer.expectedCount}',
                );

                // 检查是否接收完成
                if (buffer.receivedCount == buffer.expectedCount) {
                  await _handleContinuousSyncComplete(
                    deviceId,
                    dataType,
                    buffer,
                    completer,
                  );
                }
              } else {
                // 普通模式：立即添加到 Stream
                final measurement = HistoryMeasurement.fromBytes(
                  response.content,
                );

                // 发送 ACK 确认
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historyMeasurementsSyncResponse,
                );

                // 立即通过 Stream 发送数据
                controller.add(measurement);

                // 检查是否完成
                if (measurement.restAmount == 0) {
                  log('历史测量信息同步完成（普通模式）');
                  completer.complete();
                }
              }
            } catch (e) {
              log('处理历史测量数据失败: $e');
              if (!completer.isCompleted) {
                completer.completeError(
                  AlloopProtocolException('历史测量数据处理失败: $e'),
                );
              }
            }
          });

      // 3. 等待同步完成
      await completer.future;

      // 4. 如果是连续模式，逐条添加到 Stream
      if (isContinuousMode) {
        final allData = buffer.getAllInOrder();
        log('连续模式同步完成，逐条发送 ${allData.length} 条记录到 Stream');
        for (final measurement in allData) {
          controller.add(measurement);
        }
      }

      // 5. 关闭 Stream
      controller.close();
    } catch (e) {
      // 发生错误时，通过 Stream 发送错误并关闭
      if (!controller.isClosed) {
        controller.addError(e);
        controller.close();
      }
      rethrow;
    } finally {
      await dataSubscription?.cancel();
      await switchSubscription?.cancel();
      buffer.clear();
    }
  }

  /// 同步历史运动记录（Stream 接口，自动处理普通/连续模式）
  ///
  /// 从设备同步历史运动模式下的心率、步数、活动当量数据。
  /// SDK 会根据数据量自动选择同步模式：
  /// - < 50 条：普通模式（逐条确认）
  /// - ≥ 50 条：连续模式（批量传输 + 丢包检测）
  ///
  /// **协议**: Alloop 蓝牙协议02 § 7.20, 协议03 § 7.24-7.25
  /// - 设备上报：0x41 (historySportsRecordsSync)
  /// - APP 确认：0xC1 (historySportsRecordsSyncResponse)
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **参数**:
  /// - [deviceId]: 设备 ID
  ///
  /// **返回**: Stream<HistorySport> - 历史运动记录流
  ///
  /// **异常**:
  /// - [BleConnectionException]: 设备未连接
  /// - [AlloopProtocolException]: 协议解析错误
  /// - [TimeoutException]: 同步超时
  ///
  /// **示例**:
  /// ```dart
  /// // 订阅运动记录流
  /// device.syncHistorySportsRecords(deviceId).listen(
  ///   (record) {
  ///     print('心率: ${record.hr}, 步数: ${record.steps}');
  ///     print('心率来源: ${record.hrSourceDescription}');
  ///   },
  ///   onDone: () => print('同步完成'),
  ///   onError: (e) => print('同步失败: $e'),
  /// );
  /// ```
  Stream<HistorySport> syncHistorySportsRecords(String deviceId) {
    final controller = StreamController<HistorySport>();

    // 调用内部实现方法
    _syncHistorySportsRecordsInternal(
      deviceId,
      controller: controller,
    ).catchError((error) {
      if (!controller.isClosed) {
        controller.addError(error);
        controller.close();
      }
    });

    return controller.stream;
  }

  /// 同步历史运动记录的内部实现
  ///
  /// 此方法被公开的 Stream 接口调用，处理双模式同步逻辑。
  Future<void> _syncHistorySportsRecordsInternal(
    String deviceId, {
    required StreamController<HistorySport> controller,
  }) async {
    log('开始同步历史运动记录（Stream 接口）: $deviceId');

    final completer = Completer<void>();
    final buffer = _ContinuousSyncBuffer<HistorySport>();

    bool isContinuousMode = false;
    int dataType = _HistoryDataType.sport;

    StreamSubscription? dataSubscription;
    StreamSubscription? switchSubscription;

    try {
      // 1. 监听连续模式切换指令（0x49）
      switchSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historyContinuousSync)
          .listen((response) async {
            try {
              final type = response.content[0]; // continue type
              final recordCnt =
                  (response.content[1] << 8) | response.content[2];

              if (type == _HistoryDataType.sport) {
                // 切换到连续模式（运动记录）
                log('切换到连续模式（运动记录）：总记录数 = $recordCnt');
                isContinuousMode = true;
                dataType = type;
                buffer.setExpectedCount(recordCnt);

                // 发送切换确认（0xC9）
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historyContinuousSyncResponse,
                );
              }
            } catch (e) {
              log('处理连续模式切换指令失败: $e');
            }
          });

      // 2. 监听历史运动记录数据（0x41）
      dataSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historySportsRecordsSync)
          .listen((response) async {
            try {
              if (isContinuousMode) {
                // 连续模式：缓存数据（带 seq）
                final record = HistorySport.fromBytes(
                  response.content,
                  seq: buffer.receivedCount, // 使用接收计数作为 seq
                );
                buffer.add(buffer.receivedCount, record);

                log(
                  '缓存运动记录: seq=${buffer.receivedCount - 1}, '
                  'received=${buffer.receivedCount}/${buffer.expectedCount}',
                );

                // 检查是否接收完成
                if (buffer.receivedCount == buffer.expectedCount) {
                  await _handleContinuousSyncComplete(
                    deviceId,
                    dataType,
                    buffer,
                    completer,
                  );
                }
              } else {
                // 普通模式：立即添加到 Stream
                final record = HistorySport.fromBytes(response.content);

                // 发送 ACK 确认
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historySportsRecordsSyncResponse,
                );

                // 立即通过 Stream 发送数据
                controller.add(record);

                // 检查是否完成
                if (record.restAmount == 0) {
                  log('历史运动记录同步完成（普通模式）');
                  completer.complete();
                }
              }
            } catch (e) {
              log('处理历史运动记录失败: $e');
              if (!completer.isCompleted) {
                completer.completeError(
                  AlloopProtocolException('历史运动记录处理失败: $e'),
                );
              }
            }
          });

      // 3. 等待同步完成
      await completer.future;

      // 4. 如果是连续模式，逐条添加到 Stream
      if (isContinuousMode) {
        final allData = buffer.getAllInOrder();
        log('连续模式同步完成（运动记录），逐条发送 ${allData.length} 条记录到 Stream');
        for (final record in allData) {
          controller.add(record);
        }
      }

      // 5. 关闭 Stream
      controller.close();
    } catch (e) {
      // 发生错误时，通过 Stream 发送错误并关闭
      if (!controller.isClosed) {
        controller.addError(e);
        controller.close();
      }
      rethrow;
    } finally {
      await dataSubscription?.cancel();
      await switchSubscription?.cancel();
      buffer.clear();
    }
  }

  /// 同步历史活动信息V2（Stream 接口，自动处理普通/连续模式）
  ///
  /// 从设备同步历史活动数据，包含电量、步数、温度等信息。
  /// SDK 会根据数据量自动选择同步模式：
  /// - < 50 条：普通模式（逐条确认）
  /// - ≥ 50 条：连续模式（批量传输 + 丢包检测）
  ///
  /// **⚠️ 注意**: 仅适用于只有两个温度传感器的型号（如 BOR02）
  ///
  /// **协议**: Alloop 蓝牙协议03 § 7.23-7.25
  /// - 设备上报：0x47 (historyActivitiesV2Sync)
  /// - APP 确认：0xC7 (historyActivitiesV2SyncConfirm)
  /// - 连续模式切换：0x49/0xC9
  /// - 连续模式完成：0x4B
  ///
  /// **参数**:
  /// - [deviceId]: 设备 ID
  ///
  /// **返回**: Stream<HistoryActivity> - 历史活动信息流
  ///
  /// **异常**:
  /// - [BleConnectionException]: 设备未连接
  /// - [AlloopProtocolException]: 协议解析错误
  /// - [TimeoutException]: 同步超时
  ///
  /// **示例**:
  /// ```dart
  /// // 订阅活动信息流
  /// device.syncHistoryActivities(deviceId).listen(
  ///   (activity) {
  ///     print('电量: ${activity.activeInfo.powerLevel}%');
  ///     print('步数: ${activity.activeInfo.steps}');
  ///     print('温度组数: ${activity.temperatureGroups.length}');
  ///   },
  ///   onDone: () => print('同步完成'),
  ///   onError: (e) => print('同步失败: $e'),
  /// );
  /// ```
  Stream<HistoryActivity> syncHistoryActivities(String deviceId) {
    final controller = StreamController<HistoryActivity>();

    // 调用内部实现方法
    _syncHistoryActivitiesInternal(deviceId, controller: controller).catchError(
      (error) {
        if (!controller.isClosed) {
          controller.addError(error);
          controller.close();
        }
      },
    );

    return controller.stream;
  }

  /// 同步历史活动信息V2的内部实现
  ///
  /// 此方法被公开的 Stream 接口调用，处理双模式同步逻辑。
  Future<void> _syncHistoryActivitiesInternal(
    String deviceId, {
    required StreamController<HistoryActivity> controller,
  }) async {
    log('开始同步历史活动信息V2（Stream 接口）: $deviceId');

    final completer = Completer<void>();
    final buffer = _ContinuousSyncBuffer<HistoryActivity>();

    bool isContinuousMode = false;
    int dataType = _HistoryDataType.activity;

    StreamSubscription? dataSubscription;
    StreamSubscription? switchSubscription;

    try {
      // 1. 监听连续模式切换指令（0x49）
      switchSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historyContinuousSync)
          .listen((response) async {
            try {
              final type = response.content[0]; // continue type
              final recordCnt =
                  (response.content[1] << 8) | response.content[2];

              if (type == _HistoryDataType.activity) {
                // 切换到连续模式（活动信息）
                log('切换到连续模式（活动信息V2）：总记录数 = $recordCnt');
                isContinuousMode = true;
                dataType = type;
                buffer.setExpectedCount(recordCnt);

                // 发送切换确认（0xC9）
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historyContinuousSyncResponse,
                );
              }
            } catch (e) {
              log('处理连续模式切换指令失败: $e');
            }
          });

      // 2. 监听历史活动信息V2数据（0x47）
      dataSubscription = protocolHandler
          .listenToCommandType(deviceId, AlloopCommand.historyActivitiesV2Sync)
          .listen((response) async {
            try {
              if (isContinuousMode) {
                // 连续模式：缓存数据（带 seq）
                final activity = HistoryActivity.fromBytes(
                  response.content,
                  seq: buffer.receivedCount, // 使用接收计数作为 seq
                );
                buffer.add(buffer.receivedCount, activity);

                log(
                  '缓存活动信息: seq=${buffer.receivedCount - 1}, '
                  'received=${buffer.receivedCount}/${buffer.expectedCount}',
                );

                // 检查是否接收完成
                if (buffer.receivedCount == buffer.expectedCount) {
                  await _handleContinuousSyncComplete(
                    deviceId,
                    dataType,
                    buffer,
                    completer,
                  );
                }
              } else {
                // 普通模式：立即添加到 Stream
                final activity = HistoryActivity.fromBytes(response.content);

                // 发送 ACK 确认
                await protocolHandler.sendAck(
                  deviceId,
                  AlloopCommand.historyActivitiesV2SyncConfirm,
                );

                // 立即通过 Stream 发送数据
                controller.add(activity);

                // 检查是否完成
                if (activity.restAmount == 0) {
                  log('历史活动信息V2同步完成（普通模式）');
                  completer.complete();
                }
              }
            } catch (e) {
              log('处理历史活动信息V2失败: $e');
              if (!completer.isCompleted) {
                completer.completeError(
                  AlloopProtocolException('历史活动信息V2处理失败: $e'),
                );
              }
            }
          });

      // 3. 等待同步完成
      await completer.future;

      // 4. 如果是连续模式，逐条添加到 Stream
      if (isContinuousMode) {
        final allData = buffer.getAllInOrder();
        log('连续模式同步完成（活动信息V2），逐条发送 ${allData.length} 条记录到 Stream');
        for (final activity in allData) {
          controller.add(activity);
        }
      }

      // 5. 关闭 Stream
      controller.close();
    } catch (e) {
      // 发生错误时，通过 Stream 发送错误并关闭
      if (!controller.isClosed) {
        controller.addError(e);
        controller.close();
      }
      rethrow;
    } finally {
      await dataSubscription?.cancel();
      await switchSubscription?.cancel();
      buffer.clear();
    }
  }

  /// 处理连续模式同步完成
  ///
  /// 检测丢包，发送完成确认或重传请求，处理重传逻辑。
  Future<void> _handleContinuousSyncComplete<T>(
    String deviceId,
    int dataType,
    _ContinuousSyncBuffer<T> buffer,
    Completer<void> completer,
  ) async {
    const maxRetryCount = 3; // 最多重传 3 次
    int retryCount = 0;

    while (retryCount < maxRetryCount) {
      // 1. 检查是否完成（无丢包）
      if (buffer.isComplete()) {
        log('连续模式同步完成（无丢包），总计 ${buffer.receivedCount} 条记录');

        // 发送完成确认（status = 0x00）
        await _sendContinuousSyncComplete(
          deviceId,
          dataType,
          status: 0x00,
          missingSeqs: [],
        );

        completer.complete();
        return;
      }

      // 2. 检测丢包
      final missingSeqs = buffer.getMissingSeqs();
      log('检测到丢包：${missingSeqs.length} 个，seq = $missingSeqs');

      // 3. 发送重传请求（status = 0x01）
      await _sendContinuousSyncComplete(
        deviceId,
        dataType,
        status: 0x01,
        missingSeqs: missingSeqs,
      );

      retryCount++;

      // 4. 等待重传数据
      log('等待重传数据（第 $retryCount 次重传）...');
      final received = await _waitForRetransmission(
        buffer,
        missingSeqs.length,
        Duration(seconds: 5),
      );

      if (!received) {
        // 重传超时，记录警告但继续循环（可能在下一轮重试中成功）
        log('警告：重传超时，部分数据未接收');
      }

      // 检查重传后是否完成
      if (buffer.isComplete()) {
        log('重传完成，数据完整');
        break;
      }
    }

    // 5. 超过最大重传次数，放弃重传
    if (!buffer.isComplete()) {
      log('重传失败，超过最大重传次数，丢弃丢失的数据包');

      // 发送放弃重传确认（status = 0xFF）
      await _sendContinuousSyncComplete(
        deviceId,
        dataType,
        status: 0xFF,
        missingSeqs: [],
      );
    }

    completer.complete();
  }

  /// 发送连续同步完成确认（0x4B）
  ///
  /// **参数**:
  /// - [dataType]: 数据类型（0x00=测量, 0x01=运动, 0x10=活动）
  /// - [status]: 状态码
  ///   - 0x00: 成功，无丢包
  ///   - 0x01: 需要重传
  ///   - 0xFF: 丢包但不重传
  /// - [missingSeqs]: 丢失的序列号列表（最多 127 个）
  Future<void> _sendContinuousSyncComplete(
    String deviceId,
    int dataType, {
    required int status,
    required List<int> missingSeqs,
  }) async {
    final content = <int>[
      dataType, // continue type
      status, // status
      missingSeqs.length, // lostCnt
    ];

    // 添加丢失的序列号（每个 seq 占 2 字节，大端序）
    for (final seq in missingSeqs.take(127)) {
      content.add((seq >> 8) & 0xFF); // 高字节
      content.add(seq & 0xFF); // 低字节
    }

    await protocolHandler.sendAck(
      deviceId,
      AlloopCommand.historyContinuousSyncComplete,
      content: content,
    );

    log(
      '发送连续同步完成确认: type=$dataType, status=$status, '
      'lostCnt=${missingSeqs.length}',
    );
  }

  /// 等待重传数据接收完成
  ///
  /// 使用定时检查机制，避免阻塞主线程。每 100ms 检查一次 buffer 是否接收到新数据。
  ///
  /// **参数**:
  /// - [buffer]: 数据缓存管理器
  /// - [expectedNewCount]: 期望接收的新数据条数
  /// - [timeout]: 超时时间（默认 5 秒）
  ///
  /// **返回**:
  /// - `true`: 成功接收到足够的数据
  /// - `false`: 超时，未接收到足够的数据
  ///
  /// **工作原理**:
  /// 1. 记录当前已接收数据数量（startCount）
  /// 2. 每 100ms 检查是否接收到 expectedNewCount 条新数据
  /// 3. 如果接收完成，立即返回 true
  /// 4. 如果超时，返回 false
  ///
  /// **示例**:
  /// ```dart
  /// // 发送重传请求
  /// await _sendContinuousSyncComplete(..., missingSeqs: [2, 5]);
  ///
  /// // 等待重传数据（期望接收 2 条）
  /// final received = await _waitForRetransmission(buffer, 2, Duration(seconds: 5));
  ///
  /// if (received) {
  ///   // 重传成功，继续处理
  /// } else {
  ///   // 重传超时，放弃丢失的数据包
  /// }
  /// ```
  Future<bool> _waitForRetransmission<T>(
    _ContinuousSyncBuffer<T> buffer,
    int expectedNewCount,
    Duration timeout,
  ) async {
    final completer = Completer<bool>();
    final startCount = buffer.receivedCount;
    final targetCount = startCount + expectedNewCount;

    log(
      '等待重传数据：当前=$startCount, '
      '期望=$targetCount, 超时=${timeout.inSeconds}秒',
    );

    // 定时检查 buffer 是否接收到新数据
    final timer = Timer.periodic(Duration(milliseconds: 100), (timer) {
      if (buffer.receivedCount >= targetCount) {
        // 已接收到足够的数据
        timer.cancel();
        if (!completer.isCompleted) {
          log('重传数据接收完成：接收=$targetCount');
          completer.complete(true);
        }
      }
    });

    // 超时处理
    Future.delayed(timeout).then((_) {
      if (!completer.isCompleted) {
        timer.cancel();
        log('重传数据接收超时：当前=${buffer.receivedCount}, 期望=$targetCount');
        completer.complete(false);
      }
    });

    return completer.future;
  }

  // ==================== 资源管理 ====================

  @override
  Future<void> dispose() async {
    log('释放 HistoryDataManager 资源');
    // 目前没有需要清理的资源
    // 如果后续添加了 StreamManager，需要在这里调用 dispose
  }
}

// ==================== 数据类型常量（私有） ====================

/// 历史数据类型常量（用于连续模式）
///
/// 这些常量用于识别不同的历史数据类型，在连续模式切换指令（0x49）
/// 和完成确认指令（0x4B）中使用。
class _HistoryDataType {
  /// 历史测量信息（心率、血氧、HRV、呼吸率）
  ///
  /// 对应协议：0x40/0xC0
  static const int measurement = 0x00;

  /// 历史运动记录（运动模式下的心率、步数）
  ///
  /// 对应协议：0x41/0xC1
  static const int sport = 0x01;

  /// 历史活动信息V2（电量、步数、温度，仅 BOR02）
  ///
  /// 对应协议：0x47/0xC7
  static const int activity = 0x10;
}

// ==================== 连续模式缓存管理器（私有） ====================

/// 连续模式数据缓存管理器
///
/// 用于连续模式下的数据缓存、丢包检测和重传管理。
///
/// **职责**:
/// - 按序号缓存接收到的数据记录
/// - 检测丢失的数据包（通过 seq 跟踪）
/// - 判断传输是否完成
/// - 生成重传请求列表
///
/// **使用场景**:
/// 当历史数据量 ≥ 50 条时，设备会切换到连续模式，APP 需要：
/// 1. 缓存所有接收到的数据（不立即处理）
/// 2. 等待传输完成或检测到丢包
/// 3. 发送确认或重传请求
///
/// **类型参数**:
/// - [T]: 历史数据类型（HistoryMeasurement / HistorySport / HistoryActivity）
class _ContinuousSyncBuffer<T> {
  /// 数据缓存：序列号 -> 数据记录
  ///
  /// 按 seq 顺序存储接收到的数据
  final Map<int, T> _buffer = {};

  /// 已接收的序列号集合
  ///
  /// 用于快速检查某个 seq 是否已接收
  final Set<int> _receivedSeqs = {};

  /// 期望的总记录数
  ///
  /// 从连续模式切换指令（0x49）中获取
  int? _expectedTotalCount;

  /// 设置期望的总记录数
  ///
  /// 当设备发送连续模式切换指令时，会告知总记录数。
  /// APP 需要接收这么多条记录才算完成。
  ///
  /// **参数**:
  /// - [count]: 总记录数（不包括连续模式切换指令本身）
  void setExpectedCount(int count) {
    _expectedTotalCount = count;
  }

  /// 添加数据到缓存
  ///
  /// **参数**:
  /// - [seq]: 序列号（从 0 开始）
  /// - [data]: 数据记录
  ///
  /// **示例**:
  /// ```dart
  /// buffer.add(0, measurement1); // 第一条记录
  /// buffer.add(1, measurement2); // 第二条记录
  /// buffer.add(3, measurement4); // 第四条记录（seq=2 丢失）
  /// ```
  void add(int seq, T data) {
    _buffer[seq] = data;
    _receivedSeqs.add(seq);
  }

  /// 检查传输是否完成
  ///
  /// 完成条件：
  /// 1. 已设置 expectedTotalCount
  /// 2. 已接收的记录数 == expectedTotalCount
  /// 3. 所有 seq 连续（0, 1, 2, ..., n-1）
  ///
  /// **返回**: 是否传输完成
  bool isComplete() {
    if (_expectedTotalCount == null) {
      return false;
    }

    if (_receivedSeqs.length != _expectedTotalCount) {
      return false;
    }

    // 检查序列号是否连续（0 到 n-1）
    for (int i = 0; i < _expectedTotalCount!; i++) {
      if (!_receivedSeqs.contains(i)) {
        return false;
      }
    }

    return true;
  }

  /// 获取丢失的序列号列表
  ///
  /// 返回所有应该接收但尚未接收的 seq。
  ///
  /// **前置条件**: 必须先调用 `setExpectedCount()`
  ///
  /// **返回**: 丢失的序列号列表（升序）
  ///
  /// **示例**:
  /// ```dart
  /// buffer.setExpectedCount(5);  // 期望 seq: 0,1,2,3,4
  /// buffer.add(0, data0);
  /// buffer.add(1, data1);
  /// buffer.add(3, data3);
  /// buffer.add(4, data4);
  ///
  /// final missing = buffer.getMissingSeqs();
  /// // 返回: [2] （seq=2 丢失）
  /// ```
  List<int> getMissingSeqs() {
    if (_expectedTotalCount == null) {
      return [];
    }

    final missing = <int>[];
    for (int i = 0; i < _expectedTotalCount!; i++) {
      if (!_receivedSeqs.contains(i)) {
        missing.add(i);
      }
    }

    return missing;
  }

  /// 按序号顺序获取所有数据
  ///
  /// 返回按 seq 升序排列的数据列表。
  ///
  /// **注意**: 如果有丢包，返回的列表会有空缺（但保持顺序）
  ///
  /// **返回**: 按 seq 顺序排列的数据列表
  ///
  /// **示例**:
  /// ```dart
  /// buffer.add(0, data0);
  /// buffer.add(2, data2);
  /// buffer.add(1, data1);
  ///
  /// final ordered = buffer.getAllInOrder();
  /// // 返回: [data0, data1, data2] （按 seq 排序）
  /// ```
  List<T> getAllInOrder() {
    final sortedSeqs = _buffer.keys.toList()..sort();
    return sortedSeqs.map((seq) => _buffer[seq]!).toList();
  }

  /// 清空缓存
  ///
  /// 清除所有缓存数据和状态，通常在以下情况调用：
  /// - 传输完成后
  /// - 切换设备时
  /// - 重新开始同步时
  void clear() {
    _buffer.clear();
    _receivedSeqs.clear();
    _expectedTotalCount = null;
  }

  /// 获取已接收的记录数
  int get receivedCount => _receivedSeqs.length;

  /// 获取期望的总记录数（如果已设置）
  int? get expectedCount => _expectedTotalCount;
}
