import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';

import 'heart_rate/heart_rate_measurement_page.dart';
import 'blood_oxygen/blood_oxygen_measurement_page.dart';
import 'sport_mode/sport_mode_page.dart';
import 'algorithm_verification/algorithm_verification_page.dart';
import '../../widgets/page_info_dialog.dart';
import '../../widgets/device_info_banner.dart';

/// 测量概览页（导航中心）
///
/// 提供各测量功能的导航入口：
/// - 心率测量
/// - 血氧测量
/// - 运动模式
/// - 算法验证（工厂模式）
class MeasurementOverviewPage extends StatelessWidget {
  final AlloopDevice device;

  const MeasurementOverviewPage({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('测量中心'),
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: '功能说明',
            onPressed: () => _showInfoDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 设备信息横幅
            DeviceInfoBanner(
              device: device,
              warningMessage: '选择测量项目进入详情页进行测量控制',
            ),
            const SizedBox(height: 24),

            // 正常测量模式
            _buildSectionTitle('常规测量'),
            const SizedBox(height: 12),
            _buildMeasurementCard(
              context: context,
              title: '心率测量',
              description: '实时监测心率、HRV、呼吸率等指标',
              icon: Icons.favorite,
              color: Colors.red,
              onTap: () => _navigateToHeartRate(context),
            ),
            const SizedBox(height: 12),
            _buildMeasurementCard(
              context: context,
              title: '血氧测量',
              description: '实时监测血氧饱和度、AC/DC 等数据',
              icon: Icons.air,
              color: Colors.blue,
              onTap: () => _navigateToBloodOxygen(context),
            ),
            const SizedBox(height: 12),
            _buildMeasurementCard(
              context: context,
              title: '运动模式',
              description: '跑步、步行、骑行等运动数据监测',
              icon: Icons.directions_run,
              color: Colors.orange,
              onTap: () => _navigateToSportMode(context),
            ),
            const SizedBox(height: 24),

            // 工厂模式/算法验证
            _buildSectionTitle('高级功能'),
            const SizedBox(height: 12),
            _buildMeasurementCard(
              context: context,
              title: '算法验证',
              description: '工厂模式下的算法验证测量（需工厂模式）',
              icon: Icons.science,
              color: Colors.purple,
              onTap: () => _navigateToAlgorithmVerification(context),
              isAdvanced: true,
            ),
          ],
        ),
      ),
    );
  }

  /// 显示功能说明弹窗
  void _showInfoDialog(BuildContext context) {
    PageInfoDialog.show(
      context: context,
      title: '测量中心',
      description: '提供各种测量功能的导航入口，包括心率、血氧、运动模式等测量项目。',
      sections: [
        PageInfoSection(
          title: '常规测量',
          items: [
            '• 心率测量：实时监测心率、HRV、呼吸率等指标',
            '• 血氧测量：实时监测血氧饱和度、AC/DC 等数据',
            '• 运动模式：跑步、步行、骑行等运动数据监测',
          ],
        ),
        PageInfoSection(
          title: '高级功能',
          items: [
            '• 算法验证：工厂模式下的算法验证测量（需工厂模式）',
            '• 提供原始PPG数据供算法分析和验证',
            '• 支持心率、血氧算法的精度测试',
          ],
        ),
        PageInfoSection(
          title: '使用说明',
          items: [
            '• 选择下方的测量项目进入详情页',
            '• 查看实时测量数据和控制测量开始/停止',
            '• 部分功能需要设备处于特定模式才能使用',
            '• 测量数据可以实时查看和记录',
          ],
        ),
      ],
      warnings: [
        '测量功能需要设备保持连接状态',
        '长时间测量可能影响设备续航',
        '算法验证功能需要设备处于工厂模式',
        '测量过程中请保持设备正常佩戴',
      ],
      footerNote: '更多测量功能的详细信息请进入对应的测量页面查看。',
    );
  }

  /// 构建分类标题
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  /// 构建测量卡片
  Widget _buildMeasurementCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isAdvanced = false,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 图标
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),

              // 标题和描述
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isAdvanced) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange[100],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '工厂',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange[900],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),

              // 箭头图标
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  /// 导航到心率测量页面
  void _navigateToHeartRate(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HeartRateMeasurementPage(device: device),
      ),
    );
  }

  /// 导航到血氧测量页面
  void _navigateToBloodOxygen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BloodOxygenMeasurementPage(device: device),
      ),
    );
  }

  /// 导航到运动模式页面
  void _navigateToSportMode(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SportModePage(device: device)),
    );
  }

  /// 导航到算法验证页面
  void _navigateToAlgorithmVerification(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AlgorithmVerificationPage(device: device),
      ),
    );
  }
}
