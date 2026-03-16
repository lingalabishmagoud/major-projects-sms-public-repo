import 'dart:convert';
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
  AssignedSubject? _selectedSubject;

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

      final futures = await Future.wait([
        repo.getGradingTemplates(),
        repo.getAssignedSubjects(user!.$id),
      ]);

      setState(() {
        _templates = futures[0] as List<GradingTemplate>;
        _subjects = futures[1] as List<AssignedSubject>;
        if (_templates.isNotEmpty) _selectedTemplate = _templates.first;
        if (_subjects.isNotEmpty) _selectedSubject = _subjects.first;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
        title: const Text('New Grade Submission',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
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
          Icon(Icons.school_outlined,
              size: 72, color: Colors.white.withOpacity(0.2)),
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
    final schema = _selectedTemplate != null
        ? JNTUGradingSchema.getSchema(
            _selectedTemplate!.regulation, _selectedTemplate!.examTypeKey)
        : null;
    final color = _selectedTemplate != null
        ? _examTypeColor(_selectedTemplate!.examTypeKey)
        : Colors.grey;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section: Select Subject
          _sectionLabel('Select Subject', Icons.book),
          const SizedBox(height: 10),
          if (_subjects.isEmpty)
            const Text('No subjects assigned to you.',
                style: TextStyle(color: Colors.white38))
          else
            ..._subjects.map((s) {
              final sel = _selectedSubject?.id == s.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedSubject = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: sel
                        ? AppTheme.teacherPrimary.withOpacity(0.15)
                        : Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: sel ? AppTheme.teacherPrimary : Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.book_outlined,
                          color: sel ? AppTheme.teacherPrimary : Colors.white38,
                          size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(s.name,
                            style: TextStyle(
                                color: sel ? Colors.white : Colors.white70,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.normal)),
                      ),
                      if (sel)
                        const Icon(Icons.check_circle,
                            color: AppTheme.teacherPrimary, size: 18),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),

          // Section: Select Template
          _sectionLabel('Select Exam Template', Icons.assignment),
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
                                  color:
                                      sel ? Colors.white : Colors.white70,
                                  fontWeight: FontWeight.w600)),
                          Row(
                            children: [
                              _miniChip(t.regulation, AppTheme.teacherPrimary),
                              const SizedBox(width: 4),
                              _miniChip(
                                  JNTUGradingSchema.examTypeLabels[
                                          t.examTypeKey] ??
                                      t.examTypeKey,
                                  tColor),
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
                            style: TextStyle(
                                color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

          // Schema preview card
          if (schema != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.info_outline, color: color, size: 16),
                    const SizedBox(width: 8),
                    Text('${schema.components.length} Score Components',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ]),
                  const SizedBox(height: 10),
                  ...schema.components.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(Icons.chevron_right,
                                color: color.withOpacity(0.5), size: 16),
                            Expanded(
                                child: Text(c.label,
                                    style: const TextStyle(
                                        color: Colors.white60, fontSize: 12))),
                            Text('/${c.maxMarks.toInt()}',
                                style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ],
                        ),
                      )),
                  const Divider(color: Colors.white10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w600)),
                      Text('${schema.totalMarks.toInt()} marks',
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),

          Opacity(
            opacity: (_selectedTemplate == null || _selectedSubject == null)
                ? 0.4
                : 1.0,
            child: GradientButton(
              text: 'Start Entering Grades →',
              onPressed: () {
                if (_selectedTemplate == null || _selectedSubject == null)
                  return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EnterGradesPage(
                      subject: _selectedSubject!,
                      template: _selectedTemplate!,
                    ),
                  ),
                );
              },
              gradient: AppTheme.teacherGradient,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.teacherSecondary, size: 18),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15)),
      ],
    );
  }

  Widget _miniChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      margin: const EdgeInsets.only(top: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 9, fontWeight: FontWeight.w600)),
    );
  }
}
