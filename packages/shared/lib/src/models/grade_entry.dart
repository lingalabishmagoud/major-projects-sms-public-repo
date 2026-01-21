import 'package:json_annotation/json_annotation.dart';

part 'grade_entry.g.dart';

@JsonSerializable()
class GradeEntry {
  final String subjectName;
  final String grade; // A, B, C...
  final double score;
  final double maxScore;
  final String examType; // Midterm, Final...
  final String feedback;

  GradeEntry({
    required this.subjectName,
    required this.grade,
    required this.score,
    required this.maxScore,
    required this.examType,
    this.feedback = '',
  });

  factory GradeEntry.fromJson(Map<String, dynamic> json) => _$GradeEntryFromJson(json);
  Map<String, dynamic> toJson() => _$GradeEntryToJson(this);
}
