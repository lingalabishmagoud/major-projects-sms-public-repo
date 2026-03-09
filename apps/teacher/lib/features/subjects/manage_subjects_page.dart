import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ManageSubjectsPage extends StatelessWidget {
  const ManageSubjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> subjects = [
      {'name': 'Data Structures', 'code': 'CS101', 'students': 45, 'progress': 0.65},
      {'name': 'Algorithms Design', 'code': 'CS102', 'students': 40, 'progress': 0.80},
      {'name': 'Artificial Intelligence', 'code': 'CS301', 'students': 30, 'progress': 0.35},
      {'name': 'Software Engineering', 'code': 'CS401', 'students': 50, 'progress': 0.15},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Subjects'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppTheme.teacherSecondary),
            onPressed: () {},
          )
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        itemCount: subjects.length,
        separatorBuilder: (c, i) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final subject = subjects[index];
          return GlassContainer(
            padding: const EdgeInsets.all(20),
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(subject['code'], style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                      child: Text('${subject['students']} Enrolled', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(subject['name'], style: AppTheme.titleLarge.copyWith(fontSize: 22)),
                const SizedBox(height: 20),
                const Text('Syllabus Completion', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: subject['progress'],
                          minHeight: 8,
                          backgroundColor: Colors.white10,
                          color: AppTheme.teacherSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('${(subject['progress'] * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: const Text('Edit Syllabus', style: TextStyle(color: AppTheme.textGrey)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.teacherPrimary.withOpacity(0.3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {},
                      child: const Text('View Module', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
