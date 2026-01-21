// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grade_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GradeEntry _$GradeEntryFromJson(Map<String, dynamic> json) => GradeEntry(
  subjectName: json['subjectName'] as String,
  grade: json['grade'] as String,
  score: (json['score'] as num).toDouble(),
  maxScore: (json['maxScore'] as num).toDouble(),
  examType: json['examType'] as String,
  feedback: json['feedback'] as String? ?? '',
);

Map<String, dynamic> _$GradeEntryToJson(GradeEntry instance) =>
    <String, dynamic>{
      'subjectName': instance.subjectName,
      'grade': instance.grade,
      'score': instance.score,
      'maxScore': instance.maxScore,
      'examType': instance.examType,
      'feedback': instance.feedback,
    };
