import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

// ─────────────────────────────────────────────────────────────
// Teacher Attendance Analytics – 3-Level Hierarchy
//  Level 1 : Classes the teacher is assigned to
//  Level 2 : Subjects the teacher teaches in that class
//  Level 3 : Students (roll-number-wise) attendance for that subject
// ─────────────────────────────────────────────────────────────

class ClassAnalyticsPage extends ConsumerStatefulWidget {
  const ClassAnalyticsPage({super.key});

  @override
  ConsumerState<ClassAnalyticsPage> createState() =>
      _ClassAnalyticsPageState();
}

class _ClassAnalyticsPageState
    extends ConsumerState<ClassAnalyticsPage> {
  // Nav state
  Map<String, dynamic>? _selectedClass;
  Map<String, dynamic>? _selectedSubject;

  // Level-1: classes the teacher is assigned to
  List<Map<String, dynamic>> _classes = [];
  bool _loadingClasses = true;

  // Level-2: subjects in that class (teacher's only)
  List<Map<String, dynamic>> _subjects = [];
  bool _loadingSubjects = false;

  // Level-3: per-student attendance
  List<Map<String, dynamic>> _students = [];
  bool _loadingStudents = false;

  // Teacher info
  String? _teacherId; // student doc / profile_id
  late final Client _client;
  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(_client);
    _fetchTeacherClasses();
  }

  // ── DATA LOADERS ──────────────────────────────────────────

  Future<void> _fetchTeacherClasses() async {
    setState(() => _loadingClasses = true);
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final user = await repo.account.get();
      _teacherId = user.$id;

      // Get all assigned subjects (contains classId info)
      final assignedSubjects = await repo.getAssignedSubjects(user.$id);

      // Deduplicate classes
      final Map<String, Map<String, dynamic>> classMap = {};
      for (final sub in assignedSubjects) {
        final cid = sub.classId;
        if (cid == null || cid.isEmpty) continue;
        if (!classMap.containsKey(cid)) {
          classMap[cid] = {
            'class_id': cid,
            'name': sub.className,
            'year': sub.year ?? 0,
            'semester': sub.semester ?? 0,
          };
        }
      }

      final sorted = classMap.values.toList()
        ..sort((a, b) {
          final yc = ((a['year'] as int)).compareTo(b['year'] as int);
          if (yc != 0) return yc;
          return ((a['semester'] as int)).compareTo(b['semester'] as int);
        });

      if (mounted) setState(() => _classes = sorted);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingClasses = false);
    }
  }

  Future<void> _fetchSubjectsForClass(String classId) async {
    if (_teacherId == null) return;
    setState(() {
      _loadingSubjects = true;
      _subjects = [];
      _students = [];
      _selectedSubject = null;
    });
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final allAssigned = await repo.getAssignedSubjects(_teacherId!);

      // Filter to only this class, deduplicate by subjectId
      final Map<String, Map<String, dynamic>> seen = {};
      for (final sub in allAssigned) {
        if (sub.classId != classId) continue;
        final sid = sub.subjectId ?? '';
        if (sid.isEmpty || seen.containsKey(sid)) continue;
        seen[sid] = {
          'subject_id': sid,
          'name': sub.name.contains(' - ')
              ? sub.name.split(' - ').first
              : sub.name,
          'code': sub.code,
        };
      }
      if (mounted) setState(() => _subjects = seen.values.toList());
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingSubjects = false);
    }
  }

  Future<void> _fetchStudentAttendance(
      String classId, String subjectId) async {
    setState(() {
      _loadingStudents = true;
      _students = [];
    });
    try {
      // Fetch all attendance for this class+subject
      final attRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('subject_id', subjectId),
          Query.limit(5000),
        ],
      );

      // Group by student_id
      final Map<String, Map<String, dynamic>> stats = {};
      for (final doc in attRes.documents) {
        final d = doc.data;
        final sid = d['student_id'] as String? ?? '';
        if (sid.isEmpty) continue;
        stats.putIfAbsent(
            sid, () => {'student_id': sid, 'total': 0, 'present': 0});
        stats[sid]!['total'] = (stats[sid]!['total'] as int) + 1;
        if (d['status'] == 'present') {
          stats[sid]!['present'] = (stats[sid]!['present'] as int) + 1;
        }
      }

      if (stats.isEmpty) {
        if (mounted) setState(() => _loadingStudents = false);
        return;
      }

      // Resolve names & enrollment numbers
      final studRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.limit(1000)],
      );
      final profRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('role', 'student'),
          Query.limit(500),
        ],
      );

      final studToProfile = {
        for (var d in studRes.documents)
          d.$id: d.data['profile_id'] as String? ?? ''
      };
      final studToRoll = {
        for (var d in studRes.documents)
          d.$id: d.data['enrollment_number'] as String? ?? 'N/A'
      };
      final profileName = {
        for (var d in profRes.documents)
          d.$id: d.data['full_name'] as String? ?? 'Unknown'
      };

      final List<Map<String, dynamic>> result = [];
      for (final s in stats.values) {
        final sid = s['student_id'] as String;
        final pid = studToProfile[sid] ?? '';
        final name = profileName[pid] ?? profileName[sid] ?? 'Unknown';
        final roll = studToRoll[sid] ?? 'N/A';
        final total = s['total'] as int;
        final present = s['present'] as int;
        result.add({
          'student_id': sid,
          'name': name,
          'roll': roll,
          'total': total,
          'present': present,
          'absent': total - present,
          'percentage': total == 0 ? 0.0 : present / total,
        });
      }
      result.sort(
          (a, b) => (a['roll'] as String).compareTo(b['roll'] as String));
      if (mounted) setState(() => _students = result);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingStudents = false);
    }
  }

  // ── NAV ──────────────────────────────────────────────────

  void _selectClass(Map<String, dynamic> cls) {
    setState(() {
      _selectedClass = cls;
      _selectedSubject = null;
      _students = [];
    });
    _fetchSubjectsForClass(cls['class_id'] as String);
  }

  void _selectSubject(Map<String, dynamic> sub) {
    setState(() => _selectedSubject = sub);
    _fetchStudentAttendance(
      _selectedClass!['class_id'] as String,
      sub['subject_id'] as String,
    );
  }

  void _goBackToClasses() => setState(() {
        _selectedClass = null;
        _selectedSubject = null;
        _subjects = [];
        _students = [];
      });

  void _goBackToSubjects() => setState(() {
        _selectedSubject = null;
        _students = [];
      });

  // ── BUILD ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _selectedSubject != null
                  ? _buildStudentsView()
                  : _selectedClass != null
                      ? _buildSubjectsView()
                      : _buildClassesView(),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────

  Widget _buildHeader() {
    String title = 'ATTENDANCE ANALYTICS';
    String subtitle = 'Your assigned classes';
    if (_selectedClass != null && _selectedSubject == null) {
      title = _selectedClass!['name'] ?? 'Class';
      subtitle = 'Select a subject';
    } else if (_selectedSubject != null) {
      title = (_selectedSubject!['name'] as String).split(' - ').first;
      subtitle = _selectedClass!['name'] ?? '';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.teacherPrimary.withValues(alpha: 0.95),
            AppTheme.teacherPrimary.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 16, 14),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: _selectedSubject != null
                  ? _goBackToSubjects
                  : _selectedClass != null
                      ? _goBackToClasses
                      : () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            if (_selectedClass != null)
              _breadcrumb(_selectedClass!['name'] ?? ''),
          ],
        ),
      ),
    );
  }

  Widget _breadcrumb(String label) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      );

  // ─────────────────────────────────────────────────────────
  // LEVEL 1 – CLASSES
  // ─────────────────────────────────────────────────────────

  Widget _buildClassesView() {
    if (_loadingClasses) {
      return const Center(
          child:
              CircularProgressIndicator(color: AppTheme.teacherPrimary));
    }
    if (_classes.isEmpty) {
      return _empty(
          Icons.class_outlined, 'No classes assigned to you yet.');
    }

    // Group by year
    final Map<int, List<Map<String, dynamic>>> byYear = {};
    for (final cls in _classes) {
      byYear.putIfAbsent((cls['year'] as int? ?? 0), () => []).add(cls);
    }
    final years = byYear.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: years.length,
      itemBuilder: (ctx, yi) {
        final year = years[yi];
        final list = byYear[year]!
          ..sort((a, b) => ((a['semester'] as int? ?? 0))
              .compareTo((b['semester'] as int? ?? 0)));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(
                  bottom: 10, top: yi == 0 ? 0 : 16),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.teacherPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color:
                            AppTheme.teacherPrimary.withValues(alpha: 0.4)),
                  ),
                  child: Text('YEAR $year',
                      style: TextStyle(
                          color: AppTheme.teacherPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.5)),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Divider(
                        color: Colors.white.withValues(alpha: 0.1),
                        height: 1)),
              ]),
            ),
            ...list.map(_buildClassCard),
          ],
        );
      },
    );
  }

  Widget _buildClassCard(Map<String, dynamic> cls) {
    final name = cls['name'] ?? 'Unknown Class';
    final semester = (cls['semester'] as int? ?? 0);
    return GestureDetector(
      onTap: () => _selectClass(cls),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppTheme.teacherPrimary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.teacherPrimary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text('S$semester',
                    style: TextStyle(
                        color: AppTheme.teacherPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // LEVEL 2 – SUBJECTS (teacher's only)
  // ─────────────────────────────────────────────────────────

  Widget _buildSubjectsView() {
    if (_loadingSubjects) {
      return const Center(
          child:
              CircularProgressIndicator(color: AppTheme.teacherPrimary));
    }
    if (_subjects.isEmpty) {
      return _empty(Icons.book_outlined,
          'No subjects found for this class.');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _subjects.length,
      itemBuilder: (ctx, i) => _buildSubjectCard(_subjects[i]),
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> sub) {
    final name = sub['name'] ?? 'Unknown';
    final code = sub['code'] ?? '';
    return GestureDetector(
      onTap: () => _selectSubject(sub),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppTheme.teacherSecondary.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.teacherSecondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.menu_book_outlined,
                  color: AppTheme.teacherSecondary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  if (code.isNotEmpty)
                    Text(code,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // LEVEL 3 – STUDENTS
  // ─────────────────────────────────────────────────────────

  Widget _buildStudentsView() {
    if (_loadingStudents) {
      return const Center(
          child:
              CircularProgressIndicator(color: AppTheme.teacherPrimary));
    }
    if (_students.isEmpty) {
      return _empty(Icons.group_outlined,
          'No attendance records for this subject yet.');
    }

    final total = _students.length;
    final good = _students
        .where((s) => (s['percentage'] as double) >= 0.75)
        .length;
    final low = total - good;

    return Column(
      children: [
        // Summary
        Container(
          margin: const EdgeInsets.all(16),
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _chip('Total', '$total', Colors.white70),
              Container(
                  height: 32, width: 1, color: Colors.white12),
              _chip('≥75%', '$good', AppTheme.neonGreen),
              Container(
                  height: 32, width: 1, color: Colors.white12),
              _chip('<75%', '$low', Colors.redAccent),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _students.length,
            itemBuilder: (ctx, i) =>
                _buildStudentCard(_students[i], i + 1),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String value, Color color) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 20)),
          Text(label,
              style:
                  const TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      );

  Widget _buildStudentCard(Map<String, dynamic> s, int index) {
    final pct = s['percentage'] as double;
    final present = s['present'] as int;
    final total = s['total'] as int;
    final absent = s['absent'] as int;
    final name = s['name'] as String;
    final roll = s['roll'] as String;

    final color = pct >= 0.75
        ? AppTheme.neonGreen
        : pct >= 0.60
            ? Colors.orangeAccent
            : Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    roll == 'N/A'
                        ? '$index'
                        : roll.length > 6
                            ? roll.substring(roll.length - 4)
                            : roll,
                    style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    Text('Roll: $roll',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(
                    value: pct,
                    strokeWidth: 4,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                  Center(
                    child: Text(
                      '${(pct * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                          color: color,
                          fontSize: 9,
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _badge('Present', '$present', AppTheme.neonGreen),
              _badge('Absent', '$absent', Colors.redAccent),
              _badge('Total', '$total', Colors.white60),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, String value, Color color) => Row(
        children: [
          Container(
              width: 7,
              height: 7,
              decoration:
                  BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text('$label: ',
              style:
                  const TextStyle(color: Colors.white38, fontSize: 11)),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ],
      );

  Widget _empty(IconData icon, String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: Colors.white12),
              const SizedBox(height: 16),
              Text(msg,
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 14),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
