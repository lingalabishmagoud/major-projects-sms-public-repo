import 'package:shared/shared.dart';
import 'package:shared/src/models/assigned_subject.dart';
import 'package:shared/src/models/enrolled_student.dart';
import 'package:shared/src/models/attendance_record.dart';

class TeacherRepository {
  final SupabaseClient _supabase;

  TeacherRepository(this._supabase);

  // Get subjects assigned to this teacher
  Future<List<AssignedSubject>> getAssignedSubjects(String teacherId) async {
    try {
      final teacherResp = await _supabase.from('teachers').select('id').eq('profile_id', teacherId).maybeSingle();
      if (teacherResp == null) return [];
      
      final String tId = teacherResp['id'];

      // Join class_subjects with subjects and classes
      final response = await _supabase
          .from('class_subjects')
          .select('id, subjects!inner(*), classes!inner(id, name)')
          .eq('teacher_id', tId);
      
      final List<AssignedSubject> subjects = [];
      for (final row in (response as List)) {
        final subject = row['subjects'];
        final aClass = row['classes'];
        if (subject == null || aClass == null) continue;
        
        // Count enrollments via profile class_id directly
        final studentsInClass = await _supabase
            .from('profiles')
            .select('id')
            .eq('class_id', aClass['id'])
            .eq('role', 'student');
        
        final count = (studentsInClass as List).length;
        
        // Get schedule if any
        final scheduleResp = await _supabase
            .from('class_schedules')
            .select()
            .eq('subject_id', subject['id'])
            .eq('class_id', aClass['id'])
            .limit(1)
            .maybeSingle();

        subjects.add(AssignedSubject(
          id: row['id'], // map to class_subjects.id
          subjectId: subject['id'],
          name: '${subject['name']} - ${aClass['name']}',
          code: subject['code'] ?? 'N/A',
          studentCount: count,
          roomNumber: scheduleResp != null ? scheduleResp['room_number'] ?? 'TBD' : 'TBD',
          timeSlot: scheduleResp != null 
              ? '${scheduleResp['day_of_week']} ${scheduleResp['start_time'].toString().substring(0, 5)}' 
              : 'TBD',
          classId: aClass['id'],
          className: aClass['name'],
        ));
      }
      return subjects;
    } catch (e) {
      return [];
    }
  }

  // Get students enrolled in a specific class
  Future<List<EnrolledStudent>> getEnrolledStudents(String classSubjectId) async {
    try {
      final classSubj = await _supabase.from('class_subjects').select('class_id').eq('id', classSubjectId).maybeSingle();
      if (classSubj == null) return [];
      
      final classId = classSubj['class_id'];

      // Fetch students from profiles + students table who belong to that class_id
      final response = await _supabase
          .from('profiles')
          .select('id, full_name, students!inner(id, enrollment_number)')
          .eq('class_id', classId)
          .eq('role', 'student');
      
      return (response as List).map((row) {
        // Handle inner join which could be a list or an object based on Supabase reflection.
        final studObj = row['students'];
        final student = studObj is List ? (studObj.isNotEmpty ? studObj[0] : null) : studObj;
        return EnrolledStudent(
          id: student != null ? student['id'] : row['id'], 
          name: row['full_name'] ?? 'Unknown',
          enrollmentNumber: student != null ? student['enrollment_number'] : 'N/A',
        );
      }).toList();
    } catch (e) {
      print('getEnrolledStudents err $e');
      return [];
    }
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
