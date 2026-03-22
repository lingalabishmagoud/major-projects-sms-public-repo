import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'mark_attendance_page.dart';
import 'attendance_history_page.dart';

class StudentListPage extends ConsumerWidget {
  final AssignedSubject subject;

  const StudentListPage({super.key, required this.subject});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(subject.name),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppTheme.teacherPrimary),
            tooltip: 'View Attendance History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => AttendanceHistoryPage(
                      subjectId: subject.subjectId ?? subject.id,
                      subjectName: subject.name,
                    ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.check_circle_outline, color: AppTheme.teacherPrimary),
            tooltip: 'Mark Attendance',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => MarkAttendancePage(
                      subjectId: subject.subjectId ?? subject.id,
                      subjectName: subject.name,
                      classId: subject.classId ?? '',
                    ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<EnrolledStudent>>(
        future: ref.read(teacherRepositoryProvider).getEnrolledStudents(subject.classId ?? ''),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final students = snapshot.data ?? [];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: GradientButton(
                  text: 'View Attendance History',
                  gradient: AppTheme.teacherGradient,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => AttendanceHistoryPage(
                            subjectId: subject.subjectId ?? subject.id,
                            subjectName: subject.name,
                          ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: students.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final student = students[index];
                    return _buildStudentTile(context, student);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStudentTile(BuildContext context, EnrolledStudent student) {
    return StyledCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppTheme.teacherPrimary.withOpacity(0.1),
          child: Text(
            student.name.substring(0, 1),
            style: const TextStyle(
              color: AppTheme.teacherPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            student.enrollmentNumber,
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ),
        trailing: _SmallGradientButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => _GradeEntryModal(
                studentName: student.name,
                studentId: student.id,
                subjectId: subject.subjectId ?? subject.id,
              ),
            );
          },
          text: 'Grade',
        ),
      ),
    );
  }
}

// Custom smaller button for list item
class _SmallGradientButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  
  const _SmallGradientButton({required this.onPressed, required this.text});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppTheme.teacherGradient,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }
}

// Updating to use the small button in the tile
/*
  trailing: _SmallGradientButton(
    onPressed: () { ... },
    text: 'Grade',
  ),
*/

class _GradeEntryModal extends ConsumerStatefulWidget {
  final String studentName;
  final String studentId;
  final String subjectId;

  const _GradeEntryModal({
    required this.studentName,
    required this.studentId,
    required this.subjectId,
  });

  @override
  ConsumerState<_GradeEntryModal> createState() => _GradeEntryModalState();
}

class _GradeEntryModalState extends ConsumerState<_GradeEntryModal> {
  final _scoreController = TextEditingController();
  bool _isLoading = false;
  
  Future<void> _saveGrade() async {
    final score = double.tryParse(_scoreController.text);
    if (score == null) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(teacherRepositoryProvider).assignGrade(
        studentId: widget.studentId,
        subjectId: widget.subjectId,
        score: score,
        maxScore: 100, // Default for now
        examType: 'assignment', // Default for now
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Grade Updated Successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.teacherPrimary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit, color: AppTheme.teacherPrimary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Enter Grade', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    Text(widget.studentName, style: AppTheme.titleLarge),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _scoreController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: '00',
              suffixText: '/100',
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(
            onPressed: _isLoading ? () {} : _saveGrade,
            text: 'Save Grade',
            gradient: AppTheme.teacherGradient,
            isLoading: _isLoading,
          ),
        ],
      ),
    );
  }
}
