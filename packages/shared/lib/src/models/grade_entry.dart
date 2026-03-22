import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'grade_entry.g.dart';

@JsonSerializable()
class GradeEntry {
  @JsonKey(name: r'$id')
  final String? id;
  @JsonKey(name: 'student_id')
  final String? studentId;
  final String? studentName;
  @JsonKey(name: 'template_id')
  final String? templateId;
  final String? status;
  final String? regulation;
  @JsonKey(name: 'subject_id')
  final String subjectName;
  final String grade; // O, A+, A, B+, B, C, P, F
  final double score;
  @JsonKey(name: 'max_score')
  final double maxScore;
  @JsonKey(name: 'exam_type')
  final String examType;
  @JsonKey(name: 'exam_type_key')
  final String? examTypeKey;
  final int credits;
  final String feedback;
  @JsonKey(name: 'components_json')
  final String? componentsJson;
  @JsonKey(name: 'class_id')
  final String? classId;
  @JsonKey(name: 'is_absent')
  final bool isAbsent;
  /// Enrollment / roll number — read from joined student data, not persisted
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? rollNumber;

  GradeEntry({
    this.id,
    this.studentId,
    this.studentName,
    this.templateId,
    this.status,
    this.regulation,
    required this.subjectName,
    required this.grade,
    required this.score,
    required this.maxScore,
    required this.examType,
    this.examTypeKey,
    this.credits = 3,
    this.feedback = '',
    this.componentsJson,
    this.classId,
    this.isAbsent = false,
    this.rollNumber,
  });

  /// Decode components JSON to a map
  Map<String, double> get components {
    if (componentsJson == null || componentsJson!.isEmpty) return {};
    try {
      final decoded = jsonDecode(componentsJson!) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    } catch (_) {
      return {};
    }
  }

  factory GradeEntry.fromJson(Map<String, dynamic> json) =>
      _$GradeEntryFromJson(json);
  Map<String, dynamic> toJson() => _$GradeEntryToJson(this);
}
