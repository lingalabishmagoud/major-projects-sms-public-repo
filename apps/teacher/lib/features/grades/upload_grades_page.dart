import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/teacher_repository_grades.dart';
import 'enter_grades_page.dart';

class UploadGradesPage extends ConsumerStatefulWidget {
  const UploadGradesPage({super.key});

  @override
  ConsumerState<UploadGradesPage> createState() => _UploadGradesPageState();
}

class _UploadGradesPageState extends ConsumerState<UploadGradesPage> {
  bool _isLoading = true;
  List<GradingTemplate> _templates = [];
  List<AssignedSubject> _subjects = [];
  GradingTemplate? _selectedTemplate;

  // Submission status cache: subjectId+templateId -> GradeSubmission?
  final Map<String, GradeSubmission?> _submissionCache = {};
  String? _teacherId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final user = await ref.read(currentUserProvider.future);
      _teacherId = user!.$id;

      final futures = await Future.wait([
        repo.getGradingTemplates(),
        repo.getAssignedSubjects(user.$id),
      ]);

      final templates = futures[0] as List<GradingTemplate>;
      final subjects = futures[1] as List<AssignedSubject>;

      setState(() {
        _templates = templates;
        _subjects = subjects;
        if (_templates.isNotEmpty) _selectedTemplate = _templates.first;
        _isLoading = false;
      });

      // Load submission statuses in background
      _loadSubmissionStatuses(repo, templates, subjects);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSubmissionStatuses(
    TeacherRepository repo,
    List<GradingTemplate> templates,
    List<AssignedSubject> subjects,
  ) async {
    for (final t in templates) {
      for (final s in _filteredSubjectsFor(t, subjects)) {
        final key = _cacheKey(t.id, s.classId ?? '', s.subjectId ?? s.name);
        final submission = await repo.getExistingSubmission(
          templateId: t.id,
          classId: s.classId ?? '',
          subjectId: s.subjectId ?? s.name,
          teacherId: _teacherId ?? '',
        );
        if (mounted) {
          setState(() => _submissionCache[key] = submission);
        }
      }
    }
  }

  String _cacheKey(String templateId, String classId, String subjectId) =>
      '$templateId|$classId|$subjectId';

  List<AssignedSubject> _filteredSubjectsFor(
      GradingTemplate t, List<AssignedSubject> subjects) {
    return subjects.where((s) {
      if (t.year != null && t.semester != null) {
        if (s.year != t.year || s.semester != t.semester) return false;
      }

      // JNTU Rule: Mid exams are ONLY for Theory subjects.
      if (t.examTypeKey == 'mid' && s.type != 'Theory') return false;

      // JNTU Rule: Lab exams are ONLY for Lab subjects.
      if ((t.examTypeKey == 'internal_lab' || t.examTypeKey == 'external_lab') && s.type != 'Lab') return false;

      return true;
    }).toList();
  }

  List<AssignedSubject> get _filteredSubjects =>
      _selectedTemplate != null
          ? _filteredSubjectsFor(_selectedTemplate!, _subjects)
          : [];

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Grade Submission',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white54),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherPrimary))
          : _templates.isEmpty
              ? _buildEmpty()
              : _buildContent(),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 72, color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 16),
          const Text('No grading templates',
              style: TextStyle(color: Colors.white38, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Ask your admin to create JNTU grading templates first.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white24, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Template selector
          _sectionLabel('1. Select Exam Template', Icons.assignment),
          const SizedBox(height: 10),
          ..._templates.map((t) {
            final sel = _selectedTemplate?.id == t.id;
            final tColor = _examTypeColor(t.examTypeKey);
            return GestureDetector(
              onTap: () => setState(() => _selectedTemplate = t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: sel
                      ? tColor.withOpacity(0.12)
                      : Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: sel ? tColor : Colors.white12, width: sel ? 1.5 : 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: tColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(_examTypeIcon(t.examTypeKey),
                          color: tColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name,
                              style: TextStyle(
                                  color: sel ? Colors.white : Colors.white70,
                                  fontWeight: FontWeight.w600)),
                          Wrap(
                            spacing: 4,
                            children: [
                              _miniChip(t.regulation, AppTheme.teacherPrimary),
                              _miniChip(
                                  JNTUGradingSchema.examTypeLabels[t.examTypeKey] ??
                                      t.examTypeKey,
                                  tColor),
                              if (t.year != null && t.semester != null)
                                _miniChip('Y${t.year}-S${t.semester}', tColor),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${t.maxMarks.toInt()}',
                            style: TextStyle(
                                color: tColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                        const Text('marks',
                            style: TextStyle(color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 20),

          // Subject list
          _sectionLabel('2. Select Subject to Grade', Icons.book),
          const SizedBox(height: 10),

          if (_filteredSubjects.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  _selectedTemplate?.year != null
                      ? 'No subjects assigned for Y${_selectedTemplate!.year}-S${_selectedTemplate!.semester}'
                      : 'No subjects assigned',
                  style: const TextStyle(color: Colors.white38),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ..._filteredSubjects.map((s) => _buildSubjectCard(s)),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(AssignedSubject s) {
    final template = _selectedTemplate!;
    final key = _cacheKey(
        template.id, s.classId ?? '', s.subjectId ?? s.name);
    final submission = _submissionCache[key];
    final hasSubmission = submission != null;
    final isVerified = submission?.isVerified ?? false;
    final isPublished = submission?.isPublished ?? false;
    final editRequested = submission?.editRequested ?? false;
    final canEdit = submission?.teacherCanEdit ?? true;

    Color statusColor = AppTheme.teacherPrimary;
    String statusLabel = 'Not submitted';
    IconData statusIcon = Icons.upload_outlined;

    if (isPublished) {
      statusColor = Colors.teal;
      statusLabel = 'Published';
      statusIcon = Icons.check_circle;
    } else if (isVerified) {
      statusColor = Colors.green;
      statusLabel = 'Verified by Admin';
      statusIcon = Icons.verified;
    } else if (editRequested) {
      statusColor = Colors.orange;
      statusLabel = 'Edit Requested';
      statusIcon = Icons.edit_note;
    } else if (hasSubmission) {
      statusColor = Colors.blue;
      statusLabel = 'Submitted · Pending review';
      statusIcon = Icons.hourglass_top;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          // Subject header
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(statusIcon, color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600)),
                      Text('${s.className ?? s.code} · ${s.studentCount} students',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12)),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(statusLabel,
                            style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Action buttons
          const Divider(height: 1, color: Colors.white10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPublished)
                  const Text('Results published to students.',
                      style: TextStyle(color: Colors.teal, fontSize: 12))
                else if (isVerified && !editRequested)
                  _actionButton(
                    label: 'Request Edit',
                    icon: Icons.edit_note,
                    color: Colors.orange,
                    onTap: () => _requestEdit(submission!),
                  )
                else if (canEdit || !hasSubmission)
                  _actionButton(
                    label: hasSubmission ? 'Edit & Resubmit' : 'Enter Marks',
                    icon: hasSubmission ? Icons.edit : Icons.add_circle_outline,
                    color: AppTheme.teacherPrimary,
                    onTap: () => _openGradeEntry(s, template, submission),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.8), color],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Future<void> _openGradeEntry(
    AssignedSubject subject,
    GradingTemplate template,
    GradeSubmission? existing,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EnterGradesPage(
          subject: subject,
          template: template,
          existingSubmission: existing,
        ),
      ),
    );
    if (result == true) {
      // Refresh statuses after submission
      _loadData();
    }
  }

  Future<void> _requestEdit(GradeSubmission submission) async {
    final repo = ref.read(teacherRepositoryProvider);
    try {
      await repo.requestEdit(submission.id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✅ Edit request sent to Admin.'),
        backgroundColor: Colors.orange,
      ));
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')));
    }
  }

  Widget _sectionLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.teacherPrimary, size: 18),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15)),
      ],
    );
  }

  Widget _miniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}
