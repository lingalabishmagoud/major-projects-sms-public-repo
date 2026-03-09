import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ManageQuizPage extends StatelessWidget {
  const ManageQuizPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> quizzes = [
      {'title': 'Midterm Exam - CS101', 'status': 'Upcoming', 'startDate': 'Feb 05, 2026', 'duration': '90 mins'},
      {'title': 'Weekly Quiz 3', 'status': 'Active', 'startDate': 'Today', 'duration': '15 mins'},
      {'title': 'Data Structures Basics', 'status': 'Completed', 'startDate': 'Jan 20, 2026', 'duration': '30 mins'},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Quizzes & Exams'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppTheme.teacherSecondary),
            onPressed: () {},
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _buildQuizStatCard('Active Now', '1', Colors.green)),
                const SizedBox(width: 16),
                Expanded(child: _buildQuizStatCard('Upcoming', '1', Colors.orange)),
                const SizedBox(width: 16),
                Expanded(child: _buildQuizStatCard('Archived', '14', Colors.blue)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                 Text('Quiz List', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                 const Spacer(),
                 Text('Filter', style: TextStyle(color: AppTheme.teacherSecondary.withOpacity(0.8))),
                 const Icon(Icons.filter_list, size: 16, color: AppTheme.teacherSecondary),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: quizzes.length,
                separatorBuilder: (c, i) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final quiz = quizzes[index];
                  Color statusColor = Colors.grey;
                  if (quiz['status'] == 'Active') statusColor = Colors.greenAccent;
                  if (quiz['status'] == 'Upcoming') statusColor = Colors.orangeAccent;
                  
                  return GlassContainer(
                    padding: const EdgeInsets.all(16),
                    borderRadius: BorderRadius.circular(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(quiz['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                              child: Text(quiz['status'], style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 14, color: Colors.white54),
                            const SizedBox(width: 6),
                            Text('Date: ${quiz['startDate']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            const SizedBox(width: 16),
                            const Icon(Icons.timer, size: 14, color: Colors.white54),
                            const SizedBox(width: 6),
                            Text(quiz['duration'], style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                             TextButton(
                               onPressed: () {},
                               child: const Text('View Results', style: TextStyle(color: AppTheme.textGrey)),
                             ),
                             const SizedBox(width: 8),
                             ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.teacherSecondary.withOpacity(0.3),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {},
                              child: const Text('Edit Quiz', style: TextStyle(color: Colors.white)),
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

  Widget _buildQuizStatCard(String title, String count, Color color) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 20),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Text(count, style: AppTheme.displayLarge.copyWith(fontSize: 28, color: color)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
