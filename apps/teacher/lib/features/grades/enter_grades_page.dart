import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/teacher_repository_grades.dart';

class EnterGradesPage extends ConsumerStatefulWidget {
  final AssignedSubject subject;
  final GradingTemplate template;
  /// If editing, the existing submission is passed so we know it's a re-submission
  final GradeSubmission? existingSubmission;

  const EnterGradesPage({
    super.key,
    required this.subject,
    required this.template,
    this.existingSubmission,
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
  // studentId -> isAbsent
  final Map<String, bool> _absentMap = {};

  bool get _isEdit => widget.existingSubmission != null;

  @override
  void initState() {
    super.initState();
    _schema = JNTUExamSchema(
      key: widget.template.examTypeKey,
      displayName: widget.template.name,
      regulation: widget.template.regulation,
      totalMarks: widget.template.maxMarks,
      components: [
        JNTUComponent(key: 'score', label: 'Score', maxMarks: widget.template.maxMarks),
      ],
    );
    _loadAll();
  }

  Future<void> _loadAll() async {
    final repo = ref.read(teacherRepositoryProvider);
    try {
      JNTUExamSchema? resolvedSchema;

      if (widget.template.regulationId != null) {
        final regulation = await repo.getRegulationForTemplate(widget.template);
        if (regulation != null) {
          resolvedSchema = regulation.getExamSchema(widget.template.examTypeKey);
        }
      }

      resolvedSchema ??= JNTUGradingSchema.getSchema(
        widget.template.regulation,
        widget.template.examTypeKey,
      );

      resolvedSchema ??= JNTUExamSchema(
        key: widget.template.examTypeKey,
        displayName: widget.template.name,
        regulation: widget.template.regulation,
        totalMarks: widget.template.maxMarks,
        components: [
          JNTUComponent(key: 'score', label: 'Score', maxMarks: widget.template.maxMarks),
        ],
      );

      final students = await repo.getEnrolledStudents(widget.subject.classId ?? '');

      List<GradeEntry> existingGrades = [];
      if (widget.existingSubmission != null) {
         existingGrades = await repo.getSubmittedGrades(
          templateId: widget.template.id,
          classId: widget.subject.classId ?? '',
          subjectId: widget.subject.subjectId ?? widget.subject.name,
        );
      }

      if (!mounted) return;
      setState(() {
        _schema = resolvedSchema!;
        _students = students;
        for (final s in students) {
          final existingGrade = existingGrades.where((g) => g.studentId == s.id).firstOrNull;
          _absentMap[s.id] = existingGrade?.isAbsent ?? false;
          _controllers[s.id] = {};

          Map<String, dynamic> priorComponents = {};
          if (existingGrade?.componentsJson != null) {
            try {
              priorComponents = jsonDecode(existingGrade!.componentsJson!);
            } catch (_) {}
          }

          for (final c in _schema.components) {
            String initialText = '';
            if (priorComponents.containsKey(c.key)) {
               final double val = double.tryParse(priorComponents[c.key].toString()) ?? 0;
               if (val > 0 || priorComponents[c.key] != null) {
                  // only show decimal if it is a float. Display int otherwise.
                 initialText = val == val.roundToDouble() ? val.toInt().toString() : val.toStringAsFixed(1);
               }
            }
            _controllers[s.id]![c.key] = TextEditingController(text: initialText);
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
    if (_absentMap[studentId] == true) return 0;
    final map = _controllers[studentId];
    if (map == null) return 0;
    double total = 0;
    for (final c in _schema.components) {
      total += double.tryParse(map[c.key]?.text ?? '') ?? 0;
    }
    return total;
  }

  Map<String, double> _componentsForStudent(String studentId) {
    if (_absentMap[studentId] == true) {
      return {for (final c in _schema.components) c.key: 0.0};
    }
    final map = _controllers[studentId];
    if (map == null) return {};
    return {
      for (final c in _schema.components)
        c.key: double.tryParse(map[c.key]?.text ?? '') ?? 0,
    };
  }

  bool _isValidScore(String studentId) {
    if (_absentMap[studentId] == true) return true;
    final map = _controllers[studentId];
    if (map == null) return true;
    for (final c in _schema.components) {
      final val = double.tryParse(map[c.key]?.text ?? '');
      if (val != null && val > c.maxMarks) return false;
    }
    return true;
  }

  bool _hasDataEntered(String studentId) {
    if (_absentMap[studentId] == true) return true; // absent counts as entered
    final map = _controllers[studentId];
    if (map == null) return false;
    return map.values.any((c) => c.text.isNotEmpty);
  }

  Future<void> _submitGrades({bool isDraft = false}) async {
    // Check all students have data or are marked absent (skip for drafts)
    if (!isDraft) {
      final missing = _students.where((s) => !_hasDataEntered(s.id)).toList();
      if (missing.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${missing.length} student(s) have no marks. Enter marks or mark them Absent.'),
          backgroundColor: Colors.orange,
        ));
        return;
      }
    }

    // Validate max per component (always validate format/max even for draft)
    for (final s in _students) {
      if (!_isValidScore(s.id)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Score exceeds maximum for ${s.name}. Check values in red.'),
          backgroundColor: Colors.red,
        ));
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(teacherRepositoryProvider);
      final user = await ref.read(currentUserProvider.future);
      final teacherId = user!.$id;

      final List<GradeEntry> gradesToSubmit = _students.map((student) {
        final absent = _absentMap[student.id] ?? false;
        final components = _componentsForStudent(student.id);
        final total = absent ? 0.0 : components.values.fold(0.0, (a, b) => a + b);
        final pct = absent ? 0.0 : (_schema.totalMarks > 0 ? (total / _schema.totalMarks) * 100 : 0.0);
        final grade = absent ? 'Ab' : JNTUGradingSchema.calculateGrade(pct);

        return GradeEntry(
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
          isAbsent: absent,
          classId: widget.subject.classId,
        );
      }).toList();

      await repo.submitGrades(
        grades: gradesToSubmit,
        classId: widget.subject.classId ?? '',
        className: widget.subject.name,
        subjectId: widget.subject.subjectId ?? widget.subject.name,
        subjectName: widget.subject.name,
        templateId: widget.template.id,
        year: widget.template.year,
        semester: widget.template.semester,
        regulation: widget.template.regulation,
        examTypeKey: widget.template.examTypeKey,
        branch: widget.subject.branch ?? '',
        isDraft: isDraft,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isDraft ? '✅ Draft saved locally' : '✅ Grades submitted for Admin verification!',
              style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.green,
        ));
        Navigator.pop(context, true); // return true to indicate resubmission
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
            Text(
              _isEdit ? '✏️ Edit: ${widget.template.name}' : widget.template.name,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text('${widget.subject.name} · ${widget.template.regulation}',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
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
                // Info banner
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
                          '${_schema.components.length} components · Total: ${_schema.totalMarks.toInt()} marks · Use Absent toggle for absent students',
                          style: TextStyle(
                              color: _accentColor.withOpacity(0.9), fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Column headers
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Roll + Name
                      const SizedBox(
                          width: 140,
                          child: Text('Roll / Name',
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600))),
                      // Component headers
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
                          width: 52,
                          child: Text('Total',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600))),
                      const SizedBox(
                          width: 42,
                          child: Text('Abs',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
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
                            final isAbsent = _absentMap[student.id] ?? false;
                            final total = _totalForStudent(student.id);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  // Roll + Name
                                  SizedBox(
                                    width: 140,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          student.enrollmentNumber.isNotEmpty
                                              ? student.enrollmentNumber
                                              : '—',
                                          style: TextStyle(
                                              color: _accentColor,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          student.name,
                                          style: TextStyle(
                                            color: isAbsent
                                                ? Colors.white30
                                                : Colors.white70,
                                            fontSize: 11,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Component inputs
                                  ..._schema.components.map((c) {
                                    final ctrl = _controllers[student.id]?[c.key];
                                    final val = double.tryParse(ctrl?.text ?? '');
                                    final isError = val != null && val > c.maxMarks;
                                    
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 3),
                                        child: TextFormField(
                                          controller: ctrl,
                                          enabled: !isAbsent,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: isError ? Colors.redAccent : (isAbsent ? Colors.white24 : Colors.white),
                                              fontSize: 13,
                                              fontWeight: isError ? FontWeight.bold : FontWeight.normal),
                                          decoration: InputDecoration(
                                            hintText: '—',
                                            hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
                                            filled: true,
                                            fillColor: isAbsent
                                                ? Colors.white.withOpacity(0.02)
                                                : _accentColor.withOpacity(0.06),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(8),
                                              borderSide: isError ? BorderSide(color: Colors.redAccent.withOpacity(0.5)) : BorderSide.none,
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(
                                                vertical: 8, horizontal: 4),
                                          ),
                                          onChanged: (_) => setState(() {}),
                                        ),
                                      ),
                                    );
                                  }),
                                  // Total
                                  SizedBox(
                                    width: 52,
                                    child: Text(
                                      isAbsent ? 'Ab' : total.toStringAsFixed(1),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: isAbsent
                                              ? Colors.orange
                                              : _accentColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13),
                                    ),
                                  ),
                                  // Absent toggle
                                  SizedBox(
                                    width: 42,
                                    child: Transform.scale(
                                      scale: 0.8,
                                      child: Switch(
                                        value: isAbsent,
                                        onChanged: (v) {
                                          setState(() {
                                            _absentMap[student.id] = v;
                                            if (v) {
                                              // Clear inputs when marked absent
                                              for (final ctrl in _controllers[student.id]!.values) {
                                                ctrl.clear();
                                              }
                                            }
                                          });
                                        },
                                        activeColor: Colors.orange,
                                        inactiveThumbColor: Colors.white30,
                                        inactiveTrackColor: Colors.white10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
                        child: Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: TextButton(
                                onPressed: _isSubmitting ? null : () => _submitGrades(isDraft: true),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  backgroundColor: Colors.white.withOpacity(0.1),
                                ),
                                child: const Text('Save as Draft', style: TextStyle(color: Colors.white70)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: GradientButton(
                                text: _isEdit
                                    ? 'Resubmit to Admin →'
                                    : 'Submit to Admin →',
                                onPressed: () {
                                  if (!_isSubmitting) _submitGrades(isDraft: false);
                                },
                                gradient: AppTheme.teacherGradient,
                                isLoading: _isSubmitting,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
