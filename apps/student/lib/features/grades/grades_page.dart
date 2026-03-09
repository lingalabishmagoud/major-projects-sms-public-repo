import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class GradesPage extends ConsumerWidget {
  const GradesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authServiceProvider).currentUser?.id;

    if (userId == null) {
      return const Center(child: Text('Not logged in', style: TextStyle(color: Colors.white)));
    }

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Text('My Grades', style: AppTheme.displayLarge),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<GradeEntry>>(
              future: ref.read(studentRepositoryProvider).getGrades(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.white));
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
                }

                final grades = snapshot.data ?? [];
                if (grades.isEmpty) {
                  return const Center(child: Text('No grades available', style: TextStyle(color: Colors.white)));
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  itemCount: grades.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildGradeCard(grades[index]);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 100), // Space for nav bar
        ],
      ),
    );
  }

  Widget _buildGradeCard(GradeEntry grade) {
    Color gradeColor;
    if (grade.grade.startsWith('A')) {
      gradeColor = Colors.greenAccent;
    } else if (grade.grade.startsWith('B')) {
      gradeColor = Colors.blueAccent;
    } else if (grade.grade.startsWith('C')) {
      gradeColor = Colors.orangeAccent;
    } else {
      gradeColor = Colors.redAccent;
    }

    return GlassContainer(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  grade.subjectName,
                  style: AppTheme.titleLarge.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        grade.examType,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (grade.feedback.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.format_quote, size: 16, color: Colors.blue.shade200),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            grade.feedback,
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 80, // Fixed width for alignment
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [gradeColor.withOpacity(0.2), gradeColor.withOpacity(0.1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gradeColor.withOpacity(0.5)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  grade.grade,
                  style: TextStyle(
                    color: gradeColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 32,
                  ),
                ),
                Text(
                  '${grade.score.toInt()}/100',
                  style: TextStyle(
                    color: gradeColor.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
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
