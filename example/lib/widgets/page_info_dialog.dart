import 'package:flutter/material.dart';

/// 页面说明信息弹窗
class PageInfoDialog extends StatelessWidget {
  final String title;
  final String description;
  final List<PageInfoSection> sections;
  final List<String>? warnings;
  final String? footerNote;

  const PageInfoDialog({
    super.key,
    required this.title,
    required this.description,
    required this.sections,
    this.warnings,
    this.footerNote,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(child: Text(title)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 描述
            Text(description),
            const SizedBox(height: 16),

            // 功能说明
            ...sections.map((section) => _buildSection(section)),

            // 警告信息
            if (warnings != null && warnings!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '注意事项',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...warnings!.map((warning) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('• ', style: TextStyle(color: Colors.orange.shade700)),
                          Expanded(child: Text(warning, style: TextStyle(color: Colors.orange.shade900))),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ],

            // 底部备注
            if (footerNote != null) ...[
              const SizedBox(height: 16),
              Text(
                footerNote!,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }

  Widget _buildSection(PageInfoSection section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...section.items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(item, style: const TextStyle(fontSize: 14)),
        )),
        const SizedBox(height: 12),
      ],
    );
  }

  /// 显示页面说明弹窗
  static void show({
    required BuildContext context,
    required String title,
    required String description,
    required List<PageInfoSection> sections,
    List<String>? warnings,
    String? footerNote,
  }) {
    showDialog(
      context: context,
      builder: (context) => PageInfoDialog(
        title: title,
        description: description,
        sections: sections,
        warnings: warnings,
        footerNote: footerNote,
      ),
    );
  }
}

/// 页面说明的章节信息
class PageInfoSection {
  final String title;
  final List<String> items;

  const PageInfoSection({
    required this.title,
    required this.items,
  });
}