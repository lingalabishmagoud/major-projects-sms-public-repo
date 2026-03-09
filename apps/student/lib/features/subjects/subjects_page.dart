import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class SubjectsPage extends StatelessWidget {
  const SubjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final subjects = [
      {'name': 'Advanced Algorithms', 'code': 'CS-501', 'faculty': 'Dr. Alan Smith'},
      {'name': 'Database Systems', 'code': 'CS-502', 'faculty': 'Prof. Grace Hopper'},
      {'name': 'Computer Networks', 'code': 'CS-503', 'faculty': 'Dr. Vint Cerf'},
      {'name': 'Operating Systems', 'code': 'CS-504', 'faculty': 'Linus Torvalds'},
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
                      Text('MY SUBJECTS', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final sub = subjects[index];
                      return GlassContainer(
                        padding: const EdgeInsets.all(20),
                        borderRadius: BorderRadius.circular(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(sub['code']!, style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
                                const Icon(Icons.book, color: Colors.white24),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(sub['name']!, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text('Faculty: ${sub['faculty']}', style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _buildOption(Icons.call, 'Call'),
                                const SizedBox(width: 12),
                                _buildOption(Icons.chat, 'Chat'),
                              ],
                            ),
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

  Widget _buildOption(IconData icon, String label) {
    return Expanded(
      child: SpringButton(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white70),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
