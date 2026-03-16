import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class GradesPage extends ConsumerWidget {
  const GradesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
      error: (_, __) => const Center(child: Text('Not logged in', style: TextStyle(color: Colors.white))),
      data: (user) {
        if (user == null) {
          return const Center(child: Text('Not logged in', style: TextStyle(color: Colors.white)));
        }
        final userId = user.$id;
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('My Grades', style: AppTheme.displayLarge),
                    const SizedBox(height: 4),
                    const Text('JNTU Hyderabad — Published Results',
                        style: TextStyle(color: Colors.white38, fontSize: 12)),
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
                      return Center(
                          child: Text('Error: ${snapshot.error}',
                              style: const TextStyle(color: Colors.white)));
                    }
                    final grades = snapshot.data ?? [];
                    if (grades.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.school_outlined,
                                size: 72, color: Colors.white.withOpacity(0.15)),
                            const SizedBox(height: 16),
                            const Text('No grades published yet',
                                style: TextStyle(color: Colors.white38, fontSize: 16)),
                            const SizedBox(height: 8),
                            const Text('Your results will appear here\nonce published by your admin.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white24, fontSize: 13)),
                          ],
                        ),
                      );
                    }

                    // Group by exam type
                    final grouped = <String, List<GradeEntry>>{};
                    for (final g in grades) {
                      grouped.putIfAbsent(g.examType, () => []).add(g);
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      children: grouped.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 16, bottom: 10),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: _examTypeColor(
                                              _examTypeKey(entry.value.first))
                                          .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                        _examTypeIcon(
                                            _examTypeKey(entry.value.first)),
                                        color: _examTypeColor(
                                            _examTypeKey(entry.value.first)),
                                        size: 16),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(entry.key,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                ],
                              ),
                            ),
                            ...entry.value.map((g) => _buildGradeCard(g)),
                          ],
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _examTypeKey(GradeEntry g) => g.examTypeKey ?? 'mid';

  Color _examTypeColor(String key) {
    switch (key) {
      case 'mid': return Colors.blue;
      case 'internal_lab': return Colors.green;
      case 'external_lab': return Colors.orange;
      case 'semester': return Colors.purple;
      default: return Colors.grey;
    }
  }

  IconData _examTypeIcon(String key) {
    switch (key) {
      case 'mid': return Icons.assignment;
      case 'internal_lab': return Icons.science;
      case 'external_lab': return Icons.biotech;
      case 'semester': return Icons.menu_book;
      default: return Icons.grading;
    }
  }

  Color _gradeColor(String grade) {
    switch (grade) {
      case 'O': return Colors.amber;
      case 'A+': return const Color(0xFF00E676);
      case 'A': return Colors.greenAccent;
      case 'B+': return Colors.lightBlueAccent;
      case 'B': return Colors.blue;
      case 'C': return Colors.orange;
      case 'P': return Colors.deepOrange;
      default: return Colors.red;
    }
  }

  Widget _buildGradeCard(GradeEntry grade) {
    final gradeColor = _gradeColor(grade.grade);
    final accentColor = _examTypeColor(_examTypeKey(grade));
    final pct = grade.maxScore > 0 ? (grade.score / grade.maxScore) * 100 : 0.0;
    final passed = pct >= 40.0;
    final schema = grade.regulation != null && grade.examTypeKey != null
        ? JNTUGradingSchema.getSchema(grade.regulation!, grade.examTypeKey!)
        : null;
    final components = grade.components;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(grade.subjectName,
                          style: AppTheme.titleLarge.copyWith(fontSize: 15)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (grade.regulation != null)
                            _chip(grade.regulation!, AppTheme.studentPrimary),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                                color: accentColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: accentColor.withOpacity(0.3))),
                            child: Text(grade.examType,
                                style: TextStyle(
                                    color: accentColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Grade badge
                Container(
                  width: 72,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        gradeColor.withOpacity(0.25),
                        gradeColor.withOpacity(0.1)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: gradeColor.withOpacity(0.5)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(grade.grade,
                          style: TextStyle(
                              color: gradeColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 28)),
                      Text(JNTUGradingSchema.gradeDescription(grade.grade),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: gradeColor.withOpacity(0.7),
                              fontSize: 8,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text('${grade.score.toInt()}/${grade.maxScore.toInt()}',
                          style: TextStyle(
                              color: gradeColor.withOpacity(0.8),
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Progress bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${pct.toStringAsFixed(1)}%',
                        style: TextStyle(
                            color: passed ? Colors.green : Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: passed
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: passed
                                ? Colors.green.withOpacity(0.3)
                                : Colors.red.withOpacity(0.3)),
                      ),
                      child: Text(passed ? 'PASS' : 'FAIL',
                          style: TextStyle(
                              color: passed ? Colors.green : Colors.red,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(gradeColor),
                    minHeight: 5,
                  ),
                ),
              ],
            ),

            // Component breakdown
            if (schema != null && components.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: Colors.white10),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: schema.components.map((c) {
                  final val = components[c.key] ?? 0;
                  final cPct = c.maxMarks > 0 ? (val / c.maxMarks) * 100 : 0.0;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            c.label.split('(').first.trim(),
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 9)),
                        Text(
                            '${val.toInt()}/${c.maxMarks.toInt()}',
                            style: TextStyle(
                                color: cPct >= 40 ? Colors.white : Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 11)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],

            // Grade points
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.stars_outlined, color: Colors.white24, size: 14),
                const SizedBox(width: 4),
                Text(
                    'Grade Points: ${JNTUGradingSchema.gradePoints(grade.grade).toInt()} / 10',
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}
