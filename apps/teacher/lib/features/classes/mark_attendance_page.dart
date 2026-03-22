import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class MarkAttendancePage extends ConsumerStatefulWidget {
  final String subjectId;
  final String subjectName;
  final String classId;

  const MarkAttendancePage({
    super.key, 
    required this.subjectId, 
    required this.subjectName,
    required this.classId,
  });

  @override
  ConsumerState<MarkAttendancePage> createState() => _MarkAttendancePageState();
}

class _MarkAttendancePageState extends ConsumerState<MarkAttendancePage> {
  bool _isLoading = true;
  List<EnrolledStudent> _students = [];
  final Map<String, String> _attendanceStatus = {}; // 'present', 'absent', 'late'

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    try {
      final students = await ref.read(teacherRepositoryProvider).getEnrolledStudents(widget.classId);
      setState(() {
        _students = students;
        for (var s in students) {
          _attendanceStatus[s.id] = 'present'; // Default to present
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _saveAttendance() async {
    setState(() => _isLoading = true);
    final date = DateTime.now().toIso8601String().split('T')[0]; // YYYY-MM-DD
    
    // Prepare records
    // Note: In a real app we need to query 'students' table to get the internal ID if 's.id' is the profile ID.
    // Our repository 'getEnrolledStudents' mock currently returns IDs. We'll use them as is.
    
    final records = _students.map((s) {
      return {
        'student_id': s.id, // Ensure this matches a valid UUID in 'students' table
        'subject_id': widget.subjectId,
        'date': date,
        'status': _attendanceStatus[s.id] ?? 'present',
      };
    }).toList();

    try {
      await ref.read(teacherRepositoryProvider).markAttendance(records);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance Marked Successfully!')),
        );
        Navigator.pop(context);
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Attendance - ${widget.subjectName}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: GradientButton(
          onPressed: _isLoading ? () {} : _saveAttendance,
          text: 'Save Attendance',
          gradient: AppTheme.teacherGradient,
          isLoading: _isLoading && _students.isNotEmpty,
        ),
      ),
      body: _isLoading && _students.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _students.length,
              separatorBuilder: (c, i) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final student = _students[index];
                return _buildAttendanceTile(student);
              },
            ),
    );
  }

  Widget _buildAttendanceTile(EnrolledStudent student) {
    final status = _attendanceStatus[student.id];
    
    return StyledCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.teacherPrimary.withOpacity(0.1),
            child: Text(student.name[0], style: const TextStyle(color: AppTheme.teacherPrimary)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          // Toggle Buttons
          Row(
            children: [
              _buildStatusButton(student.id, 'present', 'P', Colors.green),
              const SizedBox(width: 8),
              _buildStatusButton(student.id, 'absent', 'A', Colors.red),
              const SizedBox(width: 8),
              _buildStatusButton(student.id, 'late', 'L', Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusButton(String studentId, String statusKey, String label, Color color) {
    final isSelected = _attendanceStatus[studentId] == statusKey;
    return InkWell(
      onTap: () {
        setState(() {
          _attendanceStatus[studentId] = statusKey;
        });
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          border: Border.all(color: isSelected ? color : Colors.grey.shade300),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
