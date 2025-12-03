import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import 'heart_rate_verification/heart_rate_verification_page.dart';
import 'blood_oxygen_verification/blood_oxygen_verification_page.dart';
import 'blood_oxygen_without_hr_verification/blood_oxygen_without_hr_verification_page.dart';

/// 算法验证导航页（工厂模式专用）
///
/// 包含：
/// - 心率算法验证入口
/// - 血氧算法验证入口
/// - 血氧免心率验证入口
///
/// 注意：此功能只在工厂模式下有效
class AlgorithmVerificationPage extends StatelessWidget {
  final AlloopDevice device;

  const AlgorithmVerificationPage({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('算法验证（工厂模式）'),
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 工厂模式说明
            _buildFactoryModeNotice(),
            const SizedBox(height: 24),

            // 心率算法验证
            _buildNavigationCard(
              context,
              title: '心率算法验证',
              subtitle: '实时上传 PPG 和三轴数据以及测量结果',
              icon: Icons.favorite,
              color: Colors.red,
              onTap: () => _navigateToHeartRateVerification(context),
            ),

            const SizedBox(height: 12),

            // 血氧算法验证
            _buildNavigationCard(
              context,
              title: '血氧算法验证',
              subtitle: '实时上传血氧测量结果和相关数据',
              icon: Icons.air,
              color: Colors.blue,
              onTap: () => _navigateToBloodOxygenVerification(context),
            ),

            const SizedBox(height: 12),

            // 血氧免心率验证
            _buildNavigationCard(
              context,
              title: '血氧免心率验证',
              subtitle: '测量血氧时不需要心率数据',
              icon: Icons.air,
              color: Colors.teal,
              onTap: () => _navigateToBloodOxygenWithoutHrVerification(context),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建工厂模式说明
  Widget _buildFactoryModeNotice() {
    return Card(
      color: Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
                const SizedBox(width: 8),
                Text(
                  '工厂模式专用功能',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[900],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '此页面用于工厂模式下的算法验证测量：',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.orange[900],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '• 心率算法验证：实时上传 PPG 和三轴数据以及测量结果\n'
              '• 血氧算法验证：实时上传血氧测量结果和相关数据\n'
              '• 血氧免心率验证：测量血氧时不需要心率数据\n'
              '• 设备必须处于工厂模式才能启动算法验证测量\n'
              '• 算法验证数据用于质量保证和校准',
              style: TextStyle(fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建导航卡片
  Widget _buildNavigationCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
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
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  /// 导航到心率算法验证页面
  void _navigateToHeartRateVerification(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HeartRateVerificationPage(device: device),
      ),
    );
  }

  /// 导航到血氧算法验证页面
  void _navigateToBloodOxygenVerification(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BloodOxygenVerificationPage(device: device),
      ),
    );
  }

  /// 导航到血氧免心率验证页面
  void _navigateToBloodOxygenWithoutHrVerification(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BloodOxygenWithoutHrVerificationPage(device: device),
      ),
    );
  }
}
