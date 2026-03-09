import 'package:shared/shared.dart';
import 'package:shared/src/models/grade_entry.dart';

extension StudentRepositoryGrades on StudentRepository {
  Future<List<GradeEntry>> getGrades(String userId) async {
    try {
      final supabase = Supabase.instance.client;
      // First find the student ID
      final studentResp = await supabase
          .from('students')
          .select('id')
          .eq('profile_id', userId)
          .maybeSingle();

      if (studentResp == null) return [];
      
      final studentId = studentResp['id'];

      // Then fetch their grades linked with subject name
      final response = await supabase
          .from('grades')
          .select('*, subjects!inner(name)')
          .eq('student_id', studentId)
          .order('created_at', ascending: false);

      return (response as List).map((e) => GradeEntry(
        subjectName: e['subjects']['name'],
        grade: e['grade']?.toString() ?? 'N/A',
        score: double.tryParse(e['score'].toString()) ?? 0.0,
        maxScore: double.tryParse(e['max_score'].toString()) ?? 100.0,
        examType: e['exam_type']?.toString() ?? 'Exam',
      )).toList();
    } catch (e) {
      return [];
    }
  }
}
