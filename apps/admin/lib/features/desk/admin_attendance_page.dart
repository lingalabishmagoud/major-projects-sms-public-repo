import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

// ─────────────────────────────────────────────────────────────
// Admin Attendance  –  3-Level Hierarchical View
//  Level 1 : Classes  (grouped by Year & Semester)
//  Level 2 : Subjects  (in the chosen class)
//  Level 3 : Students  (roll-number-wise attendance for chosen subject)
// ─────────────────────────────────────────────────────────────

class AdminAttendancePage extends ConsumerStatefulWidget {
  const AdminAttendancePage({super.key});

  @override
  ConsumerState<AdminAttendancePage> createState() =>
      _AdminAttendancePageState();
}

class _AdminAttendancePageState
    extends ConsumerState<AdminAttendancePage> {
  // Navigation state
  Map<String, dynamic>? _selectedClass;
  Map<String, dynamic>? _selectedSubject;

  // Level-1: classes
  List<Map<String, dynamic>> _classes = [];
  bool _loadingClasses = true;

  // Level-2: subjects
  List<Map<String, dynamic>> _subjects = [];
  bool _loadingSubjects = false;

  // Level-3: student attendance
  List<Map<String, dynamic>> _students = [];
  bool _loadingStudents = false;

  @override
  void initState() {
    super.initState();
    _fetchClasses();
  }

  // ── DATA LOADERS ──────────────────────────────────────────

  Future<void> _fetchClasses() async {
    setState(() => _loadingClasses = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      final list = await repo.getClasses();
      setState(() => _classes = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingClasses = false);
    }
  }

  Future<void> _fetchSubjects(String classId) async {
    setState(() {
      _loadingSubjects = true;
      _subjects = [];
      _students = [];
      _selectedSubject = null;
    });
    try {
      final repo = ref.read(adminRepositoryProvider);
      final list = await repo.getSubjectsForClass(classId);
      if (mounted) setState(() => _subjects = list);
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
      final repo = ref.read(adminRepositoryProvider);
      final list =
          await repo.getAttendanceBySubject(classId, subjectId);
      if (mounted) setState(() => _students = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingStudents = false);
    }
  }

  // ── NAVIGATION HELPERS ───────────────────────────────────

  void _selectClass(Map<String, dynamic> cls) {
    setState(() {
      _selectedClass = cls;
      _selectedSubject = null;
      _students = [];
    });
    _fetchSubjects(cls['id'] as String);
  }

  void _selectSubject(Map<String, dynamic> sub) {
    setState(() => _selectedSubject = sub);
    _fetchStudentAttendance(
      _selectedClass!['id'] as String,
      sub['subject_id'] as String,
    );
  }

  void _goBackToClasses() {
    setState(() {
      _selectedClass = null;
      _selectedSubject = null;
      _subjects = [];
      _students = [];
    });
  }

  void _goBackToSubjects() {
    setState(() {
      _selectedSubject = null;
      _students = [];
    });
  }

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
    final showBack =
        _selectedClass != null || _selectedSubject != null;

    String title = 'ATTENDANCE';
    String subtitle = 'Select a class to begin';

    if (_selectedClass != null && _selectedSubject == null) {
      title = _selectedClass!['name'] ?? 'Class';
      subtitle = 'Select a subject';
    } else if (_selectedSubject != null) {
      title = _selectedSubject!['name'] ?? 'Subject';
      subtitle = _selectedClass!['name'] ?? '';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.adminPrimary.withOpacity(0.95),
            AppTheme.adminPrimary.withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 16, 14),
        child: Row(
          children: [
            if (showBack)
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: _selectedSubject != null
                    ? _goBackToSubjects
                    : _goBackToClasses,
              )
            else
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
            // Breadcrumb chips
            if (_selectedClass != null)
              _buildBreadcrumb(
                _selectedClass!['name'] ?? 'Class',
                onTap: _selectedSubject != null
                    ? _goBackToSubjects
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // LEVEL 1 – CLASSES VIEW (grouped by year/semester)
  // ─────────────────────────────────────────────────────────

  Widget _buildClassesView() {
    if (_loadingClasses) {
      return const Center(
          child: CircularProgressIndicator(
        color: AppTheme.adminPrimary,
      ));
    }

    if (_classes.isEmpty) {
      return _buildEmptyState(
          Icons.class_outlined, 'No classes found in database');
    }

    // Group by year
    final Map<int, List<Map<String, dynamic>>> byYear = {};
    for (final cls in _classes) {
      final year = (cls['year'] ?? 0) as int;
      byYear.putIfAbsent(year, () => []).add(cls);
    }
    final sortedYears = byYear.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedYears.length,
      itemBuilder: (ctx, yi) {
        final year = sortedYears[yi];
        final yearClasses = byYear[year]!;

        // Sort by semester inside year
        yearClasses
            .sort((a, b) => ((a['semester'] ?? 0) as int).compareTo((b['semester'] ?? 0) as int));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Year header
            Padding(
              padding: EdgeInsets.only(bottom: 10, top: yi == 0 ? 0 : 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.adminPrimary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppTheme.adminPrimary.withOpacity(0.4)),
                    ),
                    child: Text(
                      'YEAR $year',
                      style: TextStyle(
                        color: AppTheme.adminPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Divider(
                        color: Colors.white.withOpacity(0.1), height: 1),
                  ),
                ],
              ),
            ),
            // Classes in this year
            ...yearClasses.map((cls) => _buildClassCard(cls)),
          ],
        );
      },
    );
  }

  Widget _buildClassCard(Map<String, dynamic> cls) {
    final name = cls['name'] ?? 'Unknown Class';
    final semester = (cls['semester'] ?? 0) as int;
    final branch = cls['branch'] ?? '';

    return GestureDetector(
      onTap: () => _selectClass(cls),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppTheme.adminPrimary.withOpacity(0.2), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.adminPrimary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  'S$semester',
                  style: TextStyle(
                    color: AppTheme.adminPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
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
                  const SizedBox(height: 4),
                  Text(
                    branch.isNotEmpty
                        ? 'Semester $semester  •  $branch'
                        : 'Semester $semester',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12),
                  ),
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
  // LEVEL 2 – SUBJECTS VIEW
  // ─────────────────────────────────────────────────────────

  Widget _buildSubjectsView() {
    if (_loadingSubjects) {
      return const Center(
          child: CircularProgressIndicator(
              color: AppTheme.adminPrimary));
    }

    if (_subjects.isEmpty) {
      return _buildEmptyState(Icons.book_outlined,
          'No subjects found for this class.\nMake sure subjects are assigned in Class Subjects.');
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
    final type = sub['type'] ?? '';

    // Subject color based on type
    final color = type == 'lab'
        ? Colors.purpleAccent
        : type == 'elective'
            ? Colors.orangeAccent
            : AppTheme.adminPrimary;

    return GestureDetector(
      onTap: () => _selectSubject(sub),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                type == 'lab'
                    ? Icons.science_outlined
                    : Icons.menu_book_outlined,
                color: color,
                size: 22,
              ),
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (code.isNotEmpty)
                        _tag(code, color),
                      if (type.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _tag(type.toUpperCase(), Colors.white38),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  // ─────────────────────────────────────────────────────────
  // LEVEL 3 – STUDENTS ATTENDANCE VIEW (roll-number wise)
  // ─────────────────────────────────────────────────────────

  Widget _buildStudentsView() {
    if (_loadingStudents) {
      return const Center(
          child: CircularProgressIndicator(
              color: AppTheme.adminPrimary));
    }

    if (_students.isEmpty) {
      return _buildEmptyState(Icons.group_outlined,
          'No attendance records found for this subject.\nAttendance may not have been taken yet.');
    }

    // Summary header
    final total = _students.length;
    final good = _students.where((s) => (s['percentage'] as double) >= 0.75).length;
    final low = total - good;

    return Column(
      children: [
        // Summary bar
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryChip('Total', '$total', Colors.white70),
              _divider(),
              _summaryChip('≥75%', '$good', AppTheme.neonGreen),
              _divider(),
              _summaryChip('<75%', '$low', Colors.redAccent),
            ],
          ),
        ),
        // Student list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _students.length,
            itemBuilder: (ctx, i) {
              final s = _students[i];
              return _buildStudentAttendanceCard(s, i + 1);
            },
          ),
        ),
      ],
    );
  }

  Widget _summaryChip(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 20)),
        Text(label,
            style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ],
    );
  }

  Widget _divider() =>
      Container(height: 30, width: 1, color: Colors.white12);

  Widget _buildStudentAttendanceCard(
      Map<String, dynamic> s, int index) {
    final pct = (s['percentage'] as double);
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

    final pctLabel =
        '${(pct * 100).toStringAsFixed(1)}%';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18), width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Serial / Roll Badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    roll == 'N/A' ? '$index' : roll.length > 8
                        ? roll.substring(roll.length - 4)
                        : roll,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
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
                    Text(
                      roll == 'N/A' ? 'Roll: N/A' : 'Roll: $roll',
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
              // Percentage circle
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: pct,
                      strokeWidth: 4,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                    Center(
                      child: Text(
                        pctLabel,
                        style: TextStyle(
                          color: color,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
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
          // Present / Absent count
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _countBadge('Present', '$present', AppTheme.neonGreen),
              _countBadge('Absent', '$absent', Colors.redAccent),
              _countBadge('Total', '$total', Colors.white60),
            ],
          ),
        ],
      ),
    );
  }

  Widget _countBadge(String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle),
        ),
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
  }

  // ─────────────────────────────────────────────────────────
  // EMPTY STATE
  // ─────────────────────────────────────────────────────────

  Widget _buildEmptyState(IconData icon, String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.white12),
            const SizedBox(height: 16),
            Text(
              msg,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
