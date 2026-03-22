// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grade_submission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GradeSubmission _$GradeSubmissionFromJson(Map<String, dynamic> json) =>
    GradeSubmission(
      id: json[r'$id'] as String,
      templateId: json['template_id'] as String,
      classId: json['class_id'] as String,
      subjectId: json['subject_id'] as String,
      teacherId: json['teacher_id'] as String,
      status: json['status'] as String? ?? 'pending',
      className: json['class_name'] as String?,
      subjectName: json['subject_name'] as String?,
      branch: json['branch'] as String?,
      year: (json['year'] as num?)?.toInt(),
      semester: (json['semester'] as num?)?.toInt(),
      regulation: json['regulation'] as String?,
      examTypeKey: json['exam_type_key'] as String?,
      studentCount: (json['student_count'] as num?)?.toInt(),
      editRequested: json['edit_requested'] as bool? ?? false,
      createdAt: json[r'$createdAt'] == null
          ? null
          : DateTime.parse(json[r'$createdAt'] as String),
    );

Map<String, dynamic> _$GradeSubmissionToJson(GradeSubmission instance) =>
    <String, dynamic>{
      r'$id': instance.id,
      'template_id': instance.templateId,
      'class_id': instance.classId,
      'subject_id': instance.subjectId,
      'teacher_id': instance.teacherId,
      'status': instance.status,
      'class_name': instance.className,
      'subject_name': instance.subjectName,
      'branch': instance.branch,
      'year': instance.year,
      'semester': instance.semester,
      'regulation': instance.regulation,
      'exam_type_key': instance.examTypeKey,
      'student_count': instance.studentCount,
      'edit_requested': instance.editRequested,
      r'$createdAt': instance.createdAt?.toIso8601String(),
    };
