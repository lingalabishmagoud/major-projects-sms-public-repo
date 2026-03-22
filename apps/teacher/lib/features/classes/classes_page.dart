import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'class_subjects_page.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserProvider).value?.$id;
    if (userId == null) {
      return const Center(child: Text('Not logged in', style: TextStyle(color: Colors.white)));
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                // ── Dashboard-style header ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.teacherPrimary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.class_, color: AppTheme.teacherPrimary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FACULTY',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherPrimary, letterSpacing: 2),
                          ),
                          Text(
                            'MY CLASSES',
                            style: AppTheme.titleLarge.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Content ─────────────────────────────────────────────
                Expanded(
                  child: FutureBuilder<List<AssignedSubject>>(
                    future: ref.read(teacherRepositoryProvider).getAssignedSubjects(userId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.teacherPrimary));
                      }
                      final subjects = snapshot.data ?? [];

                      if (subjects.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.teacherPrimary.withOpacity(0.1),
                                ),
                                child: const Icon(Icons.class_outlined, size: 72, color: AppTheme.teacherPrimary),
                              ),
                              const SizedBox(height: 24),
                              Text('No Classes Assigned', style: AppTheme.titleLarge),
                              const SizedBox(height: 8),
                              const Text('Ask admin to assign you to a class.', style: TextStyle(color: Colors.white54, fontSize: 14)),
                            ],
                          ),
                        );
                      }

                      // Group subjects by unique class
                      final Map<String, ClassInfo> classMap = {};
                      for (final s in subjects) {
                        final cid = s.classId ?? '';
                        if (cid.isEmpty) continue;
                        if (!classMap.containsKey(cid)) {
                          classMap[cid] = ClassInfo(
                            classId: cid,
                            className: s.className ?? 'Unknown Class',
                            year: s.year,
                            semester: s.semester,
                            subjects: [],
                          );
                        }
                        classMap[cid]!.subjects.add(s);
                      }

                      final classes = classMap.values.toList();

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: classes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) => _buildClassCard(context, classes[index]),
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

  Widget _buildClassCard(BuildContext context, ClassInfo cls) {
    final yearStr = cls.year != null ? 'Year ${cls.year}' : '';
    final semStr = cls.semester != null ? 'Sem ${cls.semester}' : '';

    return SpringButton(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClassSubjectsPage(classInfo: cls))),
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.teacherPrimary.withOpacity(0.2), AppTheme.teacherSecondary.withOpacity(0.2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.teacherPrimary.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.class_, color: AppTheme.teacherPrimary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cls.className,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${cls.subjects.length} subject${cls.subjects.length == 1 ? '' : 's'} assigned',
                        style: const TextStyle(color: Colors.white60, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 14),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (yearStr.isNotEmpty) _chip(Icons.school_outlined, yearStr, Colors.blueAccent),
                if (semStr.isNotEmpty) _chip(Icons.book_outlined, semStr, Colors.purpleAccent),
                _chip(
                  Icons.people_outline,
                  '${cls.subjects.fold(0, (a, s) => s.studentCount > a ? s.studentCount : a)} students',
                  AppTheme.teacherPrimary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
