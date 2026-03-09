import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class UploadGradesPage extends StatelessWidget {
  const UploadGradesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> gradingTasks = [
      {'title': 'Assignment 3 - Data Structures', 'dueDate': 'Today', 'submitted': 42, 'total': 45},
      {'title': 'Midterm Exam - CS102', 'dueDate': 'Pending Review', 'submitted': 40, 'total': 40},
      {'title': 'Quiz 2 - AI', 'dueDate': 'Action Required', 'submitted': 28, 'total': 30},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Gradebook'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pending Submissions', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                TextButton(
                  onPressed: () {},
                  child: const Text('View All History', style: TextStyle(color: AppTheme.teacherSecondary)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: gradingTasks.length,
                separatorBuilder: (c, i) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final task = gradingTasks[index];
                  double progress = task['submitted'] / task['total'];
                  
                  return GlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(task['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            const Icon(Icons.grading, color: AppTheme.teacherSecondary),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor: Colors.white10,
                                  color: AppTheme.teacherPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text('${task['submitted']}/${task['total']}', style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Status: ${task['dueDate']}', style: const TextStyle(color: Colors.orangeAccent)),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.teacherSecondary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {},
                              child: const Text('Grade Now', style: TextStyle(color: Colors.white)),
                            ),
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
    );
  }
}
