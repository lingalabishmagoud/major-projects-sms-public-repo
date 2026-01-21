import 'package:shared/shared.dart';
import 'package:shared/src/models/assigned_subject.dart';
import 'package:shared/src/models/enrolled_student.dart';
import 'package:shared/src/models/attendance_record.dart';

class TeacherRepository {
  final SupabaseClient _supabase;

  TeacherRepository(this._supabase);

  // Get subjects assigned to this teacher
  Future<List<AssignedSubject>> getAssignedSubjects(String teacherId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    
    return [
      AssignedSubject(
        id: 'sub1',
        name: 'Data Structures',
        code: 'CS201',
        studentCount: 45,
        roomNumber: 'Lab A',
        timeSlot: 'Mon 09:00 AM',
      ),
      AssignedSubject(
        id: 'sub2',
        name: 'Algorithms',
        code: 'CS202',
        studentCount: 42,
        roomNumber: 'Room 304',
        timeSlot: 'Tue 11:00 AM',
      ),
      AssignedSubject(
        id: 'sub3',
        name: 'Operating Systems',
        code: 'CS301',
        studentCount: 38,
        roomNumber: 'Lab B',
        timeSlot: 'Wed 02:00 PM',
      ),
    ];
  }

  // Get students enrolled in a specific subject
  Future<List<EnrolledStudent>> getEnrolledStudents(String subjectId) async {
    await Future.delayed(const Duration(milliseconds: 500));

    return [
      EnrolledStudent(
        id: 'e14edc91-6d4a-42e8-9630-1b0a87c87fbb', 
        name: 'Student User',
        enrollmentNumber: 'STU-2026-001',
      ),
      EnrolledStudent(
        id: 'temp2',
        name: 'Alice Johnson',
        enrollmentNumber: 'STU-2026-002',
      ),
      EnrolledStudent(
        id: 'temp3',
        name: 'Bob Smith',
        enrollmentNumber: 'STU-2026-003',
      ),
    ];
  }

  // Mark Attendance
  Future<void> markAttendance(List<Map<String, dynamic>> records) async {
    try {
      await _supabase.from('attendance').upsert(records);
    } catch (e) {
      throw 'Failed to mark attendance: $e';
    }
  }

  // Assign Grade
  Future<void> assignGrade({
    required String studentId,
    required String subjectId,
    required double score,
    required double maxScore,
    required String examType,
  }) async {
    try {
      // Upsert grade
      // We need a unique constraint or just insert. 
      // The schema didn't have UNIQUE(student_id, subject_id, exam_type), but we should assume new entry for each.
      // For a robust system we'd use an ID or update if exists. 
      // Let's just INSERT for now.
      
      await _supabase.from('grades').insert({
        'student_id': studentId,
        'subject_id': subjectId,
        'score': score,
        'max_score': maxScore,
        'exam_type': examType,
        'grade': _calculateLetterGrade(score, maxScore),
      });
    } catch (e) {
      throw 'Failed to save grade: $e';
    }
  }

  String _calculateLetterGrade(double score, double max) {
    final percentage = (score / max) * 100;
    if (percentage >= 90) return 'A';
    if (percentage >= 80) return 'B';
    if (percentage >= 70) return 'C';
    if (percentage >= 60) return 'D';
    return 'F';
  }
}

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  return TeacherRepository(ref.watch(supabaseProvider));
});
