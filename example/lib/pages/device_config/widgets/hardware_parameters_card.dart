import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

/// 硬件参数查询卡片
///
/// 支持查询硬件校准参数（仅供工程师使用）
class HardwareParametersCard extends StatefulWidget {
  final AlloopDevice device;
  final bool isExecutingCommand;
  final VoidCallback onExecutionStart;
  final void Function(String successMessage) onExecutionEnd;
  final void Function(String errorMessage) onError;

  const HardwareParametersCard({
    super.key,
    required this.device,
    required this.isExecutingCommand,
    required this.onExecutionStart,
    required this.onExecutionEnd,
    required this.onError,
  });

  @override
  State<HardwareParametersCard> createState() => _HardwareParametersCardState();
}

class _HardwareParametersCardState extends State<HardwareParametersCard> {
  IdacConfig? _idacConfig;
  LedIdac? _ledIdac;
  LedCurrent? _ledCurrent;
  TiaConfig? _tiaConfig;
  bool _isQuerying = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 卡片标题
            Row(
              children: [
                Icon(Icons.engineering, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                const Text(
                  '硬件参数查询',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '查询传感器校准参数（IDAC、LED 电流、TIA 配置）',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // IDAC 配置
            if (_idacConfig != null) ...[
              _buildIdacConfig(),
              const SizedBox(height: 12),
            ],

            // LED IDAC 偏置
            if (_ledIdac != null) ...[
              _buildLedIdac(),
              const SizedBox(height: 12),
            ],

            // LED 电流
            if (_ledCurrent != null) ...[
              _buildLedCurrent(),
              const SizedBox(height: 12),
            ],

            // TIA 配置
            if (_tiaConfig != null) ...[
              _buildTiaConfig(),
              const SizedBox(height: 16),
            ],

            // 查询按钮组
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: widget.isExecutingCommand || _isQuerying
                      ? null
                      : _handleQueryIdacConfig,
                  icon: _isQuerying
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search, size: 16),
                  label: const Text('查询 IDAC', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.isExecutingCommand || _isQuerying
                      ? null
                      : _handleQueryLedIdac,
                  icon: const Icon(Icons.search, size: 16),
                  label: const Text('查询 LED IDAC', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.isExecutingCommand || _isQuerying
                      ? null
                      : _handleQueryLedCurrent,
                  icon: const Icon(Icons.search, size: 16),
                  label: const Text('查询 LED 电流', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.isExecutingCommand || _isQuerying
                      ? null
                      : _handleQueryTiaConfig,
                  icon: const Icon(Icons.search, size: 16),
                  label: const Text('查询 TIA', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 IDAC 配置信息
  Widget _buildIdacConfig() {
    final config = _idacConfig!;

    return _buildParameterCard(
      'IDAC 配置',
      Icons.settings_input_component,
      Colors.orange,
      [
        _buildParamRow('极性', config.polarity.getDisplayName()),
        _buildParamRow('范围', config.range.getDisplayName()),
        _buildParamRow('开关', config.switchEnabled ? '使能' : '禁用'),
      ],
    );
  }

  /// 构建 LED IDAC 偏置信息
  Widget _buildLedIdac() {
    final ledIdac = _ledIdac!;

    return _buildParameterCard(
      'LED IDAC 偏置',
      Icons.light_mode,
      Colors.orange,
      [
        _buildParamRow('LED 1', '${ledIdac.idacLed1}'),
        _buildParamRow('LED 2', '${ledIdac.idacLed2}'),
        _buildParamRow('LED 3', '${ledIdac.idacLed3}'),
        _buildParamRow('LED 4', '${ledIdac.idacLed4}'),
      ],
    );
  }

  /// 构建 LED 电流信息
  Widget _buildLedCurrent() {
    final current = _ledCurrent!;

    return _buildParameterCard(
      'LED 电流',
      Icons.flash_on,
      Colors.orange,
      [
        _buildParamRow('LED 1', '${current.getLed1CurrentInMa().toStringAsFixed(1)} mA'),
        _buildParamRow('LED 2', '${current.getLed2CurrentInMa().toStringAsFixed(1)} mA'),
        _buildParamRow('LED 3', '${current.getLed3CurrentInMa().toStringAsFixed(1)} mA'),
        _buildParamRow('LED 4', '${current.getLed4CurrentInMa().toStringAsFixed(1)} mA'),
      ],
    );
  }

  /// 构建 TIA 配置信息
  Widget _buildTiaConfig() {
    final config = _tiaConfig!;

    return _buildParameterCard(
      'TIA 配置',
      Icons.tune,
      Colors.orange,
      [
        _buildParamRow('通道', config.channel.getDisplayName()),
        _buildParamRow('反馈电阻 (RF)', config.rf.getDisplayName()),
        _buildParamRow('反馈电容 (CF)', config.cf.getDisplayName()),
      ],
    );
  }

  /// 构建参数卡片
  Widget _buildParameterCard(
    String title,
    IconData icon,
    MaterialColor color,
    List<Widget> children,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color.shade900,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  /// 构建参数行
  Widget _buildParamRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.orange.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 11, color: Colors.orange.shade900),
          ),
        ],
      ),
    );
  }

  /// 处理查询 IDAC 配置
  Future<void> _handleQueryIdacConfig() async {
    setState(() => _isQuerying = true);

    try {
      final config = await widget.device.getIdacConfig();

      setState(() {
        _idacConfig = config;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('IDAC 配置查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('IDAC 查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('IDAC 查询失败: $e');
    }
  }

  /// 处理查询 LED IDAC
  Future<void> _handleQueryLedIdac() async {
    setState(() => _isQuerying = true);

    try {
      final ledIdac = await widget.device.getLedIdac();

      setState(() {
        _ledIdac = ledIdac;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('LED IDAC 查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('LED IDAC 查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('LED IDAC 查询失败: $e');
    }
  }

  /// 处理查询 LED 电流
  Future<void> _handleQueryLedCurrent() async {
    setState(() => _isQuerying = true);

    try {
      final ledCurrent = await widget.device.getLedCurrent();

      setState(() {
        _ledCurrent = ledCurrent;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('LED 电流查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('LED 电流查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('LED 电流查询失败: $e');
    }
  }

  /// 处理查询 TIA 配置
  Future<void> _handleQueryTiaConfig() async {
    setState(() => _isQuerying = true);

    try {
      final tiaConfig = await widget.device.getTiaConfig();

      setState(() {
        _tiaConfig = tiaConfig;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('TIA 配置查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('TIA 配置查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('TIA 配置查询失败: $e');
    }
  }
}
