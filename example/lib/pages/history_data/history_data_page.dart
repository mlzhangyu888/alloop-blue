import 'dart:async';

import 'package:alloop_blue/alloop_blue.dart';
import 'package:alloop_blue_example/utils/snack_bar_utils.dart';
import 'package:flutter/material.dart';
import '../../widgets/page_info_dialog.dart';
import '../../widgets/device_info_banner.dart';

/// 历史数据同步示例页
///
/// 演示 HistoryDataManager 的三种同步方法：
/// - 历史测量 (0x40/0xC0)
/// - 历史运动记录 (0x41/0xC1)
/// - 历史活动信息 V2 (0x47/0xC7，仅 BOR02)
///
/// SDK 会根据数据量自动切换普通/连续模式，示例使用 Stream 方式订阅。
class HistoryDataPage extends StatefulWidget {
  final AlloopDevice device;

  const HistoryDataPage({super.key, required this.device});

  @override
  State<HistoryDataPage> createState() => _HistoryDataPageState();
}

class _HistoryDataPageState extends State<HistoryDataPage> {
  final _measurementState = _HistorySyncState<HistoryMeasurement>();
  final _sportState = _HistorySyncState<HistorySport>();
  final _activityState = _HistorySyncState<HistoryActivity>();

  @override
  void dispose() {
    _measurementState.cancel();
    _sportState.cancel();
    _activityState.cancel();
    super.dispose();
  }

  // ========================= 启动/取消同步 =========================

  Future<void> _startMeasurementSync() async {
    await _cancelOtherSyncs(_measurementState);
    await _startSync<HistoryMeasurement>(
      state: _measurementState,
      typeName: '历史测量',
      streamBuilder: () => widget.device.syncHistoryMeasurements(),
      recordCounter: (payload) => payload.records.length,
    );
  }

  Future<void> _startSportSync() async {
    await _cancelOtherSyncs(_sportState);
    await _startSync<HistorySport>(
      state: _sportState,
      typeName: '历史运动记录',
      streamBuilder: () => widget.device.syncHistorySportsRecords(),
      recordCounter: (payload) => payload.records.length,
    );
  }

  Future<void> _startActivitySync() async {
    await _cancelOtherSyncs(_activityState);
    await _startSync<HistoryActivity>(
      state: _activityState,
      typeName: '历史活动信息',
      streamBuilder: () => widget.device.syncHistoryActivities(),
      recordCounter: (payload) => payload.records.length,
    );
  }

  Future<void> _startSync<T>({
    required _HistorySyncState<T> state,
    required String typeName,
    required Stream<T> Function() streamBuilder,
    required int Function(T payload) recordCounter,
  }) async {
    await _cancelSync(state, silent: true);

    late final Stream<T> stream;
    try {
      stream = streamBuilder();
    } catch (e) {
      showErrorSnackBar('$typeName 启动失败: $e');
      return;
    }

    setState(() {
      state.isSyncing = true;
      state.packetCount = 0;
      state.recordCount = 0;
      state.lastPayload = null;
      state.lastError = null;
      state.startedAt = DateTime.now();
      state.finishedAt = null;
    });

    state.subscription = stream.listen(
      (payload) {
        if (!mounted) return;
        setState(() {
          state.packetCount += 1;
          state.recordCount += recordCounter(payload);
          state.lastPayload = payload;
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          state.isSyncing = false;
          state.lastError = error.toString();
          state.finishedAt = DateTime.now();
        });
        showErrorSnackBar('$typeName 同步失败: $error');
      },
      onDone: () {
        if (!mounted) return;
        final totalRecords = state.recordCount;
        setState(() {
          state.isSyncing = false;
          state.finishedAt = DateTime.now();
        });
        showSuccessSnackBar('$typeName 同步完成，收到 $totalRecords 条记录');
      },
      cancelOnError: true,
    );
  }

  Future<void> _cancelSync<T>(
    _HistorySyncState<T> state, {
    bool silent = false,
    String? message,
  }) async {
    await state.cancel();
    if (!mounted) return;

    setState(() {
      state.isSyncing = false;
      if (!silent) {
        state.finishedAt = DateTime.now();
        state.lastError ??= '已手动取消';
      }
    });

    if (!silent && message != null) {
      showSnackBar(message);
    }
  }

  Future<void> _cancelOtherSyncs(_HistorySyncState<dynamic> current) async {
    final states = [_measurementState, _sportState, _activityState];
    for (final state in states) {
      if (state != current) {
        await _cancelSync(state, silent: true);
      }
    }
  }

  // ============================== UI 构建 ==============================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史数据同步'),
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '功能说明',
            onPressed: _showInfoDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DeviceInfoBanner(
              device: widget.device,
              warningMessage: '基于 HistoryDataManager，自动选择普通/连续模式并处理重传',
            ),
            const SizedBox(height: 16),
            _buildHistoryCard<HistoryMeasurement>(
              title: '历史测量',
              description: '心率/血氧/HRV/呼吸率，自动切换普通/连续模式',
              protocol: '协议: 0x40/0xC0，连续模式 0x49/0x4B',
              icon: Icons.favorite,
              color: Colors.red,
              state: _measurementState,
              onStart: _startMeasurementSync,
              onCancel: () =>
                  _cancelSync(_measurementState, message: '已取消历史测量同步'),
              preview: _buildMeasurementPreview(),
            ),
            const SizedBox(height: 12),
            _buildHistoryCard<HistorySport>(
              title: '历史运动记录',
              description: '运动模式下的心率/步数/活动当量，支持 ACC 心率来源',
              protocol: '协议: 0x41/0xC1，连续模式 0x49/0x4B',
              icon: Icons.directions_run,
              color: Colors.orange,
              state: _sportState,
              onStart: _startSportSync,
              onCancel: () => _cancelSync(_sportState, message: '已取消历史运动同步'),
              preview: _buildSportPreview(),
            ),
            const SizedBox(height: 12),
            _buildHistoryCard<HistoryActivity>(
              title: '历史活动信息 (BOR02)',
              description: '电量/步数/温度曲线，适用于只有两路温度的型号',
              protocol: '协议: 0x47/0xC7，连续模式 0x49/0x4B',
              icon: Icons.thermostat,
              color: Colors.indigo,
              state: _activityState,
              onStart: _startActivitySync,
              onCancel: () => _cancelSync(_activityState, message: '已取消历史活动同步'),
              preview: _buildActivityPreview(),
            ),
          ],
        ),
      ),
    );
  }

  /// 显示功能说明弹窗
  void _showInfoDialog() {
    PageInfoDialog.show(
      context: context,
      title: '历史数据同步',
      description: '演示 HistoryDataManager 的三种同步方法，自动选择普通/连续模式并处理重传。',
      sections: [
        PageInfoSection(
          title: '功能特点',
          items: [
            '• 基于 HistoryDataManager，自动选择普通/连续模式并处理重传',
            '• 使用 Stream API 逐条回调，适合边同步边入库/展示',
            '• 同步完成后设备端会清除对应历史数据，必要时请先备份',
            '• 建议一次只同步一种数据，切换类型前会自动取消其他任务',
          ],
        ),
        PageInfoSection(
          title: '同步模式',
          items: [
            '• 普通模式（< 50条）：逐条确认，可靠性高，适合小批量同步',
            '• 连续模式（≥ 50条）：批量传输，速度快，支持丢包检测',
            '• 自动重传：连续模式下最多重传3次，确保数据完整性',
            '• 模式切换：SDK根据数据量自动选择最优传输策略',
          ],
        ),
        PageInfoSection(
          title: '数据类型',
          items: [
            '• 历史测量信息（协议 0x40/0xC0）：心率/血氧/HRV/呼吸率',
            '• 历史运动记录（协议 0x41/0xC1）：运动模式下的心率/步数/活动当量',
            '• 历史活动信息V2（协议 0x47/0xC7）：电量/步数/温度曲线（仅BOR02）',
            '• 连续模式协议（0x49/0x4B）：模式切换和完成通知',
          ],
        ),
        PageInfoSection(
          title: '使用说明',
          items: [
            '• 点击"开始同步"按钮启动对应的数据同步',
            '• 同步过程中可以点击"取消"按钮中止同步',
            '• 同步状态包括：已收消息数、累计记录数、同步模式',
            '• 实时预览最新的同步数据，包括时间戳和关键指标',
          ],
        ),
      ],
      warnings: [
        '同步期间请保持设备连接稳定',
        '同步完成后设备会自动清除历史数据',
        '连续模式下丢包重传最多3次',
        '建议在同步前备份重要数据',
      ],
      footerNote: '更多协议细节请参考 Alloop 蓝牙协议文档第2、3部分。',
    );
  }

  Widget _buildHistoryCard<T>({
    required String title,
    required String description,
    required String protocol,
    required IconData icon,
    required Color color,
    required _HistorySyncState<T> state,
    required VoidCallback onStart,
    required VoidCallback onCancel,
    required Widget preview,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        protocol,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(state),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildStatTile(
                    label: '已收消息',
                    value: state.packetCount.toString(),
                    icon: Icons.download,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatTile(
                    label: '累计记录',
                    value: state.recordCount.toString(),
                    icon: Icons.data_usage,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            preview,
            if (state.lastError != null) ...[
              const SizedBox(height: 8),
              Text(
                '错误: ${state.lastError}',
                style: TextStyle(color: Colors.red[700], fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: state.isSyncing ? null : onStart,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('开始同步'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: state.isSyncing ? onCancel : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('取消'),
                ),
              ],
            ),
            if (state.startedAt != null || state.finishedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                [
                  if (state.startedAt != null)
                    '开始: ${_formatClock(state.startedAt!)}',
                  if (state.finishedAt != null)
                    '结束: ${_formatClock(state.finishedAt!)}',
                ].join(' • '),
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================== 预览区域 ==============================

  Widget _buildMeasurementPreview() {
    final payload = _measurementState.lastPayload;
    if (payload == null) {
      return _buildPlaceholder('等待同步历史测量数据...');
    }

    final record = payload.records.isNotEmpty ? payload.records.last : null;
    final modeText = payload.seq != null ? '连续模式 #${payload.seq}' : '普通模式';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoChips(modeText, '剩余包: ${payload.restAmount}'),
        const SizedBox(height: 8),
        if (record != null) ...[
          _buildPreviewRow('时间', _formatUtc(record.utc)),
          _buildPreviewRow('心率 / 血氧', '${record.hr} bpm / ${record.spo2}%'),
          _buildPreviewRow('HRV / 呼吸率', '${record.hrv} / ${record.resprate}'),
          _buildPreviewRow(
            '测量类型',
            record.measurementType == 0 ? '日常测量' : '运动日常',
          ),
        ] else
          _buildPlaceholder('收到消息但没有解析到记录'),
      ],
    );
  }

  Widget _buildSportPreview() {
    final payload = _sportState.lastPayload;
    if (payload == null) {
      return _buildPlaceholder('等待同步历史运动记录...');
    }

    final record = payload.records.isNotEmpty ? payload.records.last : null;
    final modeText = payload.seq != null ? '连续模式 #${payload.seq}' : '普通模式';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoChips(modeText, '剩余包: ${payload.restAmount}'),
        const SizedBox(height: 8),
        if (record != null) ...[
          _buildPreviewRow('时间', _formatUtc(record.utc)),
          _buildPreviewRow(
            '心率',
            '${record.hr} bpm (${record.hrSourceDescription})',
          ),
          _buildPreviewRow(
            '步数 / 活动当量',
            '${record.steps} / ${record.actiCount}',
          ),
          _buildPreviewRow('置信度', record.conf.toString()),
        ] else
          _buildPlaceholder('收到消息但没有解析到记录'),
      ],
    );
  }

  Widget _buildActivityPreview() {
    final payload = _activityState.lastPayload;
    if (payload == null) {
      return _buildPlaceholder('等待同步历史活动信息...');
    }

    final record = payload.records.isNotEmpty ? payload.records.last : null;
    final modeText = payload.seq != null ? '连续模式 #${payload.seq}' : '普通模式';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoChips(modeText, '剩余包: ${payload.restAmount}'),
        const SizedBox(height: 8),
        if (record != null) ...[
          _buildPreviewRow('时间', _formatUtc(record.utc)),
          _buildPreviewRow('设备状态', _deviceStateName(record.deviceState)),
          _buildPreviewRow(
            '电量 / 步数',
            '${record.activeInfo.powerLevel}% / ${record.activeInfo.steps}',
          ),
          _buildPreviewRow(
            '站立时长',
            '${Duration(seconds: record.activeInfo.activeSeconds).inMinutes} 分钟',
          ),
          _buildPreviewRow('温度范围', _formatTempRange(record.temperatureGroups)),
        ] else
          _buildPlaceholder('收到消息但没有解析到记录'),
      ],
    );
  }

  // ============================== 小部件/工具 ==============================

  Widget _buildStatusChip<T>(_HistorySyncState<T> state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: state.isSyncing ? Colors.green[50] : Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.isSyncing) ...[
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 6),
          ] else ...[
            Icon(Icons.pause_circle_filled, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 4),
          ],
          Text(
            state.isSyncing ? '同步中' : '就绪',
            style: TextStyle(
              fontSize: 12,
              color: state.isSyncing ? Colors.green[800] : Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final Color textColor = color is MaterialColor ? color.shade700 : color;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChips(String left, String right) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Chip(
          label: Text(left),
          avatar: const Icon(Icons.sync_alt, size: 16),
          backgroundColor: Colors.grey[200],
        ),
        Chip(
          label: Text(right),
          avatar: const Icon(Icons.inbox, size: 16),
          backgroundColor: Colors.grey[200],
        ),
      ],
    );
  }

  Widget _buildPreviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label：',
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
      ),
    );
  }

  
  String _formatUtc(int utc) {
    final base = DateTime(2020, 1, 1);
    final time = base.add(Duration(seconds: utc));
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${time.year}-${twoDigits(time.month)}-${twoDigits(time.day)} '
        '${twoDigits(time.hour)}:${twoDigits(time.minute)}:${twoDigits(time.second)}';
  }

  String _formatClock(DateTime time) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}:${twoDigits(time.second)}';
  }

  String _deviceStateName(DeviceState state) {
    switch (state) {
      case DeviceState.idle:
        return '空闲';
      case DeviceState.wearing:
        return '佩戴';
      case DeviceState.measuring:
        return '测量中';
      case DeviceState.inbox:
        return '在仓';
      case DeviceState.factory_:
        return '工厂模式';
      case DeviceState.sports:
        return '运动模式';
      case DeviceState.sleep:
        return '睡眠';
      case DeviceState.bind:
        return '待绑定';
    }
  }

  String _formatTempRange(List<TemperatureGroup> groups) {
    if (groups.isEmpty) return '-';

    final temps = <double>[];
    for (final group in groups) {
      temps.add(group.tempA);
      temps.add(group.tempB);
    }

    double minTemp = temps.first;
    double maxTemp = temps.first;
    for (final temp in temps.skip(1)) {
      if (temp < minTemp) minTemp = temp;
      if (temp > maxTemp) maxTemp = temp;
    }

    return '${minTemp.toStringAsFixed(1)}°C ~ ${maxTemp.toStringAsFixed(1)}°C';
  }
}

/// 同步状态容器
class _HistorySyncState<T> {
  bool isSyncing = false;
  int packetCount = 0;
  int recordCount = 0;
  T? lastPayload;
  String? lastError;
  DateTime? startedAt;
  DateTime? finishedAt;
  StreamSubscription<T>? subscription;

  Future<void> cancel() async {
    await subscription?.cancel();
    subscription = null;
    isSyncing = false;
  }
}
