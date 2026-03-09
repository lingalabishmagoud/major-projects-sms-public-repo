import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class StudyMaterialPage extends StatelessWidget {
  const StudyMaterialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final materials = [
      {'title': 'Unit 1: Introduction to AI', 'type': 'PDF', 'size': '2.4 MB'},
      {'title': 'Graph Theory Notes', 'type': 'DOC', 'size': '1.1 MB'},
      {'title': 'Lab Manual - Experiment 5', 'type': 'PDF', 'size': '500 KB'},
      {'title': 'Previous Year Papers', 'type': 'ZIP', 'size': '15 MB'},
    ];

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                      const SizedBox(width: 16),
                      Text('STUDY MATERIAL', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: materials.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = materials[index];
                      return GlassContainer(
                        padding: const EdgeInsets.all(16),
                        borderRadius: BorderRadius.circular(20),
                        child: Row(
                          children: [
                            const Icon(Icons.description, color: Colors.white70, size: 30),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['title']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  Text('${item['type']} • ${item['size']}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                ],
                              ),
                            ),
                            const Icon(Icons.download, color: AppTheme.neonCyan),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
