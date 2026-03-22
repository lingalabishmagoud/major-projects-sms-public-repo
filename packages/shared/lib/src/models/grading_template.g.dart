// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grading_template.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GradingTemplate _$GradingTemplateFromJson(Map<String, dynamic> json) =>
    GradingTemplate(
      id: json[r'$id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      maxMarks: (json['max_marks'] as num).toDouble(),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      createdBy: json['created_by'] as String,
      regulation: json['regulation'] as String,
      examTypeKey: json['exam_type_key'] as String,
      regulationId: json['regulation_id'] as String?,
      year: (json['year'] as num?)?.toInt(),
      semester: (json['semester'] as num?)?.toInt(),
    );

Map<String, dynamic> _$GradingTemplateToJson(GradingTemplate instance) =>
    <String, dynamic>{
      r'$id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'max_marks': instance.maxMarks,
      'created_at': instance.createdAt?.toIso8601String(),
      'created_by': instance.createdBy,
      'regulation': instance.regulation,
      'exam_type_key': instance.examTypeKey,
      'regulation_id': instance.regulationId,
      'year': instance.year,
      'semester': instance.semester,
    };
