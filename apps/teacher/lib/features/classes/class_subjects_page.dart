import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'student_list_page.dart';
import 'mark_attendance_page.dart';
import 'attendance_history_page.dart';
import 'syllabus_editor_page.dart';

class ClassInfo {
  final String classId;
  final String className;
  final int? year;
  final int? semester;
  final List<AssignedSubject> subjects;

  const ClassInfo({
    required this.classId,
    required this.className,
    this.year,
    this.semester,
    required this.subjects,
  });
}

class ClassSubjectsPage extends ConsumerWidget {
  final dynamic classInfo; 

  const ClassSubjectsPage({super.key, required this.classInfo});

  String get _className => classInfo.className as String? ?? 'Class';
  int? get _year => classInfo.year as int?;
  int? get _semester => classInfo.semester as int?;
  List<AssignedSubject> get _subjects => (classInfo.subjects as List).cast<AssignedSubject>();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildSliverAppBar(context),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildSubjectCard(context, ref, _subjects[index]),
                      );
                    },
                    childCount: _subjects.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
      backgroundColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.teacherPrimary.withOpacity(0.8),
                    AppTheme.teacherSecondary.withOpacity(0.9),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
              ),
            ),
            // Decorative circles
            Positioned(
              top: -40,
              right: -40,
              child: CircleAvatar(
                radius: 80,
                backgroundColor: Colors.white.withOpacity(0.1),
              ),
            ),
            Positioned(
              bottom: -20,
              left: -20,
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.white.withOpacity(0.1),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 40,
              right: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.4)),
                      ),
                      child: const Text('My Classes', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _className,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (_year != null) ...[
                          const Icon(Icons.school_outlined, color: Colors.white70, size: 16),
                          const SizedBox(width: 4),
                          Text('Year $_year', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(width: 12),
                        ],
                        if (_semester != null) ...[
                          const Icon(Icons.book_outlined, color: Colors.white70, size: 16),
                          const SizedBox(width: 4),
                          Text('Sem $_semester', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(width: 12),
                        ],
                        const Icon(Icons.people_outline, color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text('${_subjects.fold(0, (m, s) => s.studentCount > m ? s.studentCount : m)} Students', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectCard(BuildContext context, WidgetRef ref, AssignedSubject subject) {
    final displayName = subject.name.contains(' - ')
        ? subject.name.split(' - ').first
        : subject.name;

    final isLab = (subject.type ?? '').toLowerCase() == 'lab';
    final typeColor = isLab ? Colors.orangeAccent : Colors.cyanAccent;
    final typeIcon = isLab ? Icons.science : Icons.menu_book;

    final repo = ref.read(teacherRepositoryProvider);

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          SpringButton(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentListPage(subject: subject),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        typeColor.withOpacity(0.2),
                        typeColor.withOpacity(0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: typeColor.withOpacity(0.4)),
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Type badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: typeColor.withOpacity(0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(typeIcon, color: typeColor, size: 10),
                                const SizedBox(width: 4),
                                Text(
                                  isLab ? 'Lab' : 'Theory',
                                  style: TextStyle(color: typeColor, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Code badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.teacherPrimary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              subject.code,
                              style: const TextStyle(color: AppTheme.teacherPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FutureBuilder<String>(
                            future: repo.getSubjectAttendanceStats(subject.subjectId ?? subject.id),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54));
                              }
                              final att = snapshot.data ?? 'No Data';
                              Color attColor = Colors.white70;
                              if (att.contains('%')) {
                                final pct = double.tryParse(att.replaceAll('%', '')) ?? 0;
                                if (pct < 75) attColor = Colors.redAccent;
                                else attColor = Colors.greenAccent;
                              }
                              return Row(
                                children: [
                                  Icon(Icons.bar_chart, color: attColor, size: 14),
                                  const SizedBox(width: 4),
                                  Text('Att: $att', style: TextStyle(color: attColor, fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              );
                            }
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white38),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionCard(context, Icons.how_to_reg, 'Mark\nAttendance', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MarkAttendancePage(
                      subjectId: subject.subjectId ?? subject.id,
                      subjectName: displayName,
                      classId: subject.classId ?? '',
                    ),
                  ),
                );
              }),
              Container(width: 1, height: 40, color: Colors.white10),
              _buildActionCard(context, Icons.history, 'Attendance\nHistory', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AttendanceHistoryPage(
                      subjectId: subject.subjectId ?? subject.id,
                      subjectName: displayName,
                    ),
                  ),
                );
              }),
              Container(width: 1, height: 40, color: Colors.white10),
              _buildActionCard(context, Icons.edit_note, 'Edit\nSyllabus', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SyllabusEditorPage(
                      classSubjectId: subject.id,
                      subjectId: subject.subjectId ?? subject.id,
                      subjectName: displayName,
                      teacherId: '', // teacher id from repo if needed
                    ),
                  ),
                );
              }),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white70, size: 20),
              ),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.2)),
            ],
          ),
        ),
      ),
    );
  }
}
