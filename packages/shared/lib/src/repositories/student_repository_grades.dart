import 'package:shared/shared.dart';
import 'package:shared/src/models/grade_entry.dart';

extension StudentRepositoryGrades on StudentRepository {
  Future<List<GradeEntry>> getGrades(String userId) async {
    // Real query placeholder:
    // SELECT subjects.name, grades.grade, grades.score ...
    
    await Future.delayed(const Duration(milliseconds: 500));

    return [
      GradeEntry(
        subjectName: 'Data Structures',
        grade: 'A',
        score: 92,
        maxScore: 100,
        examType: 'Midterm',
      ),
      GradeEntry(
        subjectName: 'Database Systems',
        grade: 'B+',
        score: 88,
        maxScore: 100,
        examType: 'Midterm',
      ),
      GradeEntry(
        subjectName: 'Mobile Development',
        grade: 'A-',
        score: 90,
        maxScore: 100,
        examType: 'Assignment 1',
        feedback: 'Great UI work!',
      ),
       GradeEntry(
        subjectName: 'Algorithms',
        grade: 'B',
        score: 82,
        maxScore: 100,
        examType: 'Midterm',
      ),
    ];
  }
}
