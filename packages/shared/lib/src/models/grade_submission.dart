import 'package:json_annotation/json_annotation.dart';

part 'grade_submission.g.dart';

/// Tracks the submission of grades for a specific (template, class, subject).
/// Created by the teacher when they submit grades.
/// Updated by admin when they verify or request edit.
@JsonSerializable()
class GradeSubmission {
  @JsonKey(name: r'$id')
  final String id;

  @JsonKey(name: 'template_id')
  final String templateId;

  @JsonKey(name: 'class_id')
  final String classId;

  @JsonKey(name: 'subject_id')
  final String subjectId;

  @JsonKey(name: 'teacher_id')
  final String teacherId;

  /// 'pending' | 'verified' | 'published'
  final String status;

  @JsonKey(name: 'class_name')
  final String? className;

  @JsonKey(name: 'subject_name')
  final String? subjectName;

  final String? branch;
  final int? year;
  final int? semester;
  final String? regulation;

  @JsonKey(name: 'exam_type_key')
  final String? examTypeKey;

  @JsonKey(name: 'student_count')
  final int? studentCount;

  @JsonKey(name: 'edit_requested')
  final bool editRequested;

  @JsonKey(name: r'$createdAt')
  final DateTime? createdAt;

  GradeSubmission({
    required this.id,
    required this.templateId,
    required this.classId,
    required this.subjectId,
    required this.teacherId,
    this.status = 'pending',
    this.className,
    this.subjectName,
    this.branch,
    this.year,
    this.semester,
    this.regulation,
    this.examTypeKey,
    this.studentCount,
    this.editRequested = false,
    this.createdAt,
  });

  bool get isPending => status == 'pending';
  bool get isVerified => status == 'verified';
  bool get isPublished => status == 'published';
  bool get teacherCanEdit => isPending || editRequested;

  factory GradeSubmission.fromJson(Map<String, dynamic> json) =>
      _$GradeSubmissionFromJson(json);
  Map<String, dynamic> toJson() => _$GradeSubmissionToJson(this);
}
