import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/teacher_repository_grades.dart';

class EnterGradesPage extends ConsumerStatefulWidget {
  final AssignedSubject subject;
  final GradingTemplate template;

  const EnterGradesPage({
    super.key,
    required this.subject,
    required this.template,
  });

  @override
  ConsumerState<EnterGradesPage> createState() => _EnterGradesPageState();
}

class _EnterGradesPageState extends ConsumerState<EnterGradesPage> {
  bool _isLoading = true;
  List<EnrolledStudent> _students = [];
  bool _isSubmitting = false;

  late JNTUExamSchema _schema;
  // studentId -> componentKey -> controller
  final Map<String, Map<String, TextEditingController>> _controllers = {};

  @override
  void initState() {
    super.initState();
    // Resolve schema
    final schema = JNTUGradingSchema.getSchema(
      widget.template.regulation,
      widget.template.examTypeKey,
    );
    // Fallback: single-score mode if schema not found
    _schema = schema ?? JNTUExamSchema(
      key: widget.template.examTypeKey,
      displayName: widget.template.name,
      regulation: widget.template.regulation,
      totalMarks: widget.template.maxMarks,
      components: [
        JNTUComponent(key: 'score', label: 'Score', maxMarks: widget.template.maxMarks),
      ],
    );
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final students = await repo.getEnrolledStudents(widget.subject.id);
      setState(() {
        _students = students;
        for (final s in students) {
          _controllers[s.id] = {};
          for (final c in _schema.components) {
            _controllers[s.id]![c.key] = TextEditingController();
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    for (final m in _controllers.values) {
      for (final c in m.values) c.dispose();
    }
    super.dispose();
  }

  double _totalForStudent(String studentId) {
    final map = _controllers[studentId];
    if (map == null) return 0;
    double total = 0;
    for (final c in _schema.components) {
      total += double.tryParse(map[c.key]?.text ?? '') ?? 0;
    }
    return total;
  }

  Map<String, double> _componentsForStudent(String studentId) {
    final map = _controllers[studentId];
    if (map == null) return {};
    return {
      for (final c in _schema.components)
        c.key: double.tryParse(map[c.key]?.text ?? '') ?? 0,
    };
  }

  bool _isValidScore(String studentId) {
    // Check each component doesn't exceed max
    final map = _controllers[studentId];
    if (map == null) return true;
    for (final c in _schema.components) {
      final val = double.tryParse(map[c.key]?.text ?? '');
      if (val != null && val > c.maxMarks) return false;
    }
    return true;
  }

  Future<void> _submitGrades() async {
    // Validate
    for (final s in _students) {
      if (!_isValidScore(s.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Score exceeds maximum for ${s.name}. Please check values.'),
              backgroundColor: Colors.red),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final List<GradeEntry> gradesToSubmit = [];

      for (final student in _students) {
        final components = _componentsForStudent(student.id);
        final total = components.values.fold(0.0, (a, b) => a + b);
        // Skip if all zero
        if (total == 0 &&
            !_controllers[student.id]!.values.any((c) => c.text.isNotEmpty)) {
          continue;
        }

        final pct = (total / _schema.totalMarks) * 100;
        final grade = JNTUGradingSchema.calculateGrade(pct);

        gradesToSubmit.add(GradeEntry(
          studentId: student.id,
          studentName: student.name,
          templateId: widget.template.id,
          subjectName: widget.subject.subjectId ?? widget.subject.name,
          grade: grade,
          score: total,
          maxScore: _schema.totalMarks,
          examType: _schema.displayName,
          examTypeKey: _schema.key,
          regulation: _schema.regulation,
          componentsJson: jsonEncode(components),
        ));
      }

      if (gradesToSubmit.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please enter scores for at least one student.')),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      await repo.submitGrades(gradesToSubmit);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Grades submitted for Admin verification!',
                style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
        setState(() => _isSubmitting = false);
      }
    }
  }

  Color get _accentColor {
    switch (_schema.key) {
      case 'mid': return Colors.blue;
      case 'internal_lab': return Colors.green;
      case 'external_lab': return Colors.orange;
      case 'semester': return Colors.purple;
      default: return AppTheme.teacherPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.template.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            Text('${widget.subject.name} · ${widget.template.regulation}',
                style:
                    const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.teacherPrimary))
          : Column(
              children: [
                // Header info bar
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _accentColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _accentColor.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: _accentColor, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_schema.components.length} components · Total: ${_schema.totalMarks.toInt()} marks · Pass: ≥40%',
                          style: TextStyle(
                              color: _accentColor.withOpacity(0.9),
                              fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Component headers
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const SizedBox(
                          width: 160,
                          child: Text('Student',
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600))),
                      ..._schema.components.map((c) => Expanded(
                            child: Column(
                              children: [
                                Text(
                                    c.label
                                        .split('(')
                                        .first
                                        .trim()
                                        .split(' ')
                                        .take(2)
                                        .join(' '),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white38,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600)),
                                Text('/${c.maxMarks.toInt()}',
                                    style: TextStyle(
                                        color: _accentColor,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )),
                      const SizedBox(
                          width: 60,
                          child: Text('Total',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600))),
                      const SizedBox(
                          width: 36,
                          child: Text('Grd',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
                const Divider(color: Colors.white12),
                // Student rows
                Expanded(
                  child: _students.isEmpty
                      ? const Center(
                          child: Text('No students enrolled.',
                              style: TextStyle(color: Colors.white38)))
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _students.length,
                          separatorBuilder: (_, __) =>
                              const Divider(color: Colors.white10, height: 1),
                          itemBuilder: (context, index) {
                            final student = _students[index];
                            return _StudentScoreRow(
                              student: student,
                              schema: _schema,
                              controllers: _controllers[student.id] ?? {},
                              accentColor: _accentColor,
                              onChanged: () => setState(() {}),
                            );
                          },
                        ),
                ),
                // Submit button
                if (_students.isNotEmpty)
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Opacity(
                        opacity: _isSubmitting ? 0.6 : 1.0,
                        child: GradientButton(
                          text: 'Submit to Admin for Verification →',
                          onPressed: () {
                            if (!_isSubmitting) _submitGrades();
                          },
                          gradient: AppTheme.teacherGradient,
                          isLoading: _isSubmitting,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Row widget for one student — shows component score fields
// ─────────────────────────────────────────────────────────
class _StudentScoreRow extends StatefulWidget {
  final EnrolledStudent student;
  final JNTUExamSchema schema;
  final Map<String, TextEditingController> controllers;
  final Color accentColor;
  final VoidCallback onChanged;

  const _StudentScoreRow({
    required this.student,
    required this.schema,
    required this.controllers,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  State<_StudentScoreRow> createState() => _StudentScoreRowState();
}

class _StudentScoreRowState extends State<_StudentScoreRow> {
  double get _total {
    double t = 0;
    for (final c in widget.schema.components) {
      t += double.tryParse(widget.controllers[c.key]?.text ?? '') ?? 0;
    }
    return t;
  }

  String get _grade {
    final pct = (widget.schema.totalMarks > 0)
        ? (_total / widget.schema.totalMarks) * 100
        : 0.0;
    return JNTUGradingSchema.calculateGrade(pct);
  }

  Color _gradeColor(String g) {
    switch (g) {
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

  bool _hasError(JNTUComponent c) {
    final val = double.tryParse(widget.controllers[c.key]?.text ?? '');
    return val != null && val > c.maxMarks;
  }

  @override
  Widget build(BuildContext context) {
    final grade = _grade;
    final total = _total;
    final anyFilled = widget.controllers.values.any((c) => c.text.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Student info
          SizedBox(
            width: 160,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: widget.accentColor.withOpacity(0.15),
                  child: Text(
                      widget.student.name.isNotEmpty
                          ? widget.student.name[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                          color: widget.accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.student.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 11),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Component score fields
          ...widget.schema.components.map((c) {
            final hasErr = _hasError(c);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: TextField(
                  controller: widget.controllers[c.key],
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: hasErr ? Colors.red : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                  onChanged: (_) {
                    setState(() {});
                    widget.onChanged();
                  },
                  decoration: InputDecoration(
                    hintText: '-',
                    hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
                    filled: true,
                    fillColor: hasErr
                        ? Colors.red.withOpacity(0.1)
                        : Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: widget.accentColor),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    isDense: true,
                  ),
                ),
              ),
            );
          }),
          // Total
          SizedBox(
            width: 60,
            child: Column(
              children: [
                Text(
                  anyFilled ? total.toStringAsFixed(0) : '-',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: anyFilled
                          ? (total < widget.schema.totalMarks * 0.4
                              ? Colors.red
                              : Colors.white)
                          : Colors.white38,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
                Text('/${widget.schema.totalMarks.toInt()}',
                    style: const TextStyle(
                        color: Colors.white24, fontSize: 9)),
              ],
            ),
          ),
          // Grade
          SizedBox(
            width: 36,
            child: Text(
              anyFilled ? grade : '-',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: anyFilled ? _gradeColor(grade) : Colors.white24,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
