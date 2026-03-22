// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grade_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GradeEntry _$GradeEntryFromJson(Map<String, dynamic> json) => GradeEntry(
      id: json[r'$id'] as String?,
      studentId: json['student_id'] as String?,
      studentName: json['studentName'] as String?,
      templateId: json['template_id'] as String?,
      status: json['status'] as String?,
      regulation: json['regulation'] as String?,
      subjectName: json['subject_id'] as String,
      grade: json['grade'] as String,
      score: (json['score'] as num).toDouble(),
      maxScore: (json['max_score'] as num).toDouble(),
      examType: json['exam_type'] as String,
      examTypeKey: json['exam_type_key'] as String?,
      credits: (json['credits'] as num?)?.toInt() ?? 3,
      feedback: json['feedback'] as String? ?? '',
      componentsJson: json['components_json'] as String?,
      classId: json['class_id'] as String?,
      isAbsent: json['is_absent'] as bool? ?? false,
    );

Map<String, dynamic> _$GradeEntryToJson(GradeEntry instance) =>
    <String, dynamic>{
      r'$id': instance.id,
      'student_id': instance.studentId,
      'studentName': instance.studentName,
      'template_id': instance.templateId,
      'status': instance.status,
      'regulation': instance.regulation,
      'subject_id': instance.subjectName,
      'grade': instance.grade,
      'score': instance.score,
      'max_score': instance.maxScore,
      'exam_type': instance.examType,
      'exam_type_key': instance.examTypeKey,
      'credits': instance.credits,
      'feedback': instance.feedback,
      'components_json': instance.componentsJson,
      'class_id': instance.classId,
      'is_absent': instance.isAbsent,
    };
