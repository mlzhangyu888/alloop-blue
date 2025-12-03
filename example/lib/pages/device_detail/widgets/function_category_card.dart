import 'package:flutter/material.dart';

/// 功能分类卡片
///
/// 将功能按业务逻辑分组展示
class FunctionCategoryCard extends StatelessWidget {
  final String title;
  final IconData titleIcon;
  final Color iconColor;
  final List<Widget> children;

  const FunctionCategoryCard({
    super.key,
    required this.title,
    required this.titleIcon,
    required this.iconColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 分类标题
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(titleIcon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // 功能按钮列表
            ...children.expand((child) => [child, const SizedBox(height: 12)]).toList()
              ..removeLast(),  // 移除最后一个 SizedBox
          ],
        ),
      ),
    );
  }
}
