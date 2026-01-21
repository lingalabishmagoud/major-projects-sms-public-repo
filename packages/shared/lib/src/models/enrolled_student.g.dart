// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrolled_student.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnrolledStudent _$EnrolledStudentFromJson(Map<String, dynamic> json) =>
    EnrolledStudent(
      id: json['id'] as String,
      name: json['name'] as String,
      enrollmentNumber: json['enrollmentNumber'] as String,
      avatarUrl: json['avatarUrl'] as String?,
    );

Map<String, dynamic> _$EnrolledStudentToJson(EnrolledStudent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'enrollmentNumber': instance.enrollmentNumber,
      'avatarUrl': instance.avatarUrl,
    };
