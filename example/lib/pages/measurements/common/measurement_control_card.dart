import 'package:flutter/material.dart';

/// 测量控制卡片（公共模板）
///
/// 所有测量详情页的控制区域都使用此模板，提供：
/// - 标题和说明
/// - 开始/停止按钮
/// - 加载指示器
/// - 状态指示
/// - 可选的自定义控制区域（如运动类型选择）
class MeasurementControlCard extends StatelessWidget {
  /// 控制卡片标题
  final String title;

  /// 说明文字列表
  final List<String> instructions;

  /// 是否正在加载
  final bool isLoading;

  /// 是否正在测量
  final bool isMeasuring;

  /// 开始测量回调
  final VoidCallback onStart;

  /// 停止测量回调
  final VoidCallback onStop;

  /// 开始按钮文字（默认：开始测量）
  final String startButtonLabel;

  /// 停止按钮文字（默认：停止测量）
  final String stopButtonLabel;

  /// 测量状态文字（默认：测量中.../未测量）
  final String measuringText;
  final String notMeasuringText;

  /// 自定义控制区域（可选）
  /// 例如：运动模式的类型选择、超时时间设置
  final Widget? customControls;

  /// 标题图标颜色
  final Color? iconColor;

  const MeasurementControlCard({
    super.key,
    required this.title,
    required this.instructions,
    required this.isLoading,
    required this.isMeasuring,
    required this.onStart,
    required this.onStop,
    this.startButtonLabel = '开始测量',
    this.stopButtonLabel = '停止测量',
    this.measuringText = '测量中...',
    this.notMeasuringText = '未测量',
    this.customControls,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Row(
              children: [
                Icon(Icons.control_camera, color: iconColor ?? Colors.blue[400]),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // 自定义控制区域（如果有）
            if (customControls != null) ...[
              customControls!,
              const SizedBox(height: 16),
            ],

            // 说明文字
            const Text(
              '说明：',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...instructions.map(
              (instruction) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $instruction',
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 控制按钮
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading || isMeasuring ? null : onStart,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(startButtonLabel),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading || !isMeasuring ? null : onStop,
                    icon: const Icon(Icons.stop),
                    label: Text(stopButtonLabel),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            // 加载指示器
            if (isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

            // 测量状态指示
            if (!isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isMeasuring ? Icons.circle : Icons.circle_outlined,
                        size: 12,
                        color: isMeasuring ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isMeasuring ? measuringText : notMeasuringText,
                        style: TextStyle(
                          color: isMeasuring ? Colors.green : Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
