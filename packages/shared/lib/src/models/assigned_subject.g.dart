// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assigned_subject.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssignedSubject _$AssignedSubjectFromJson(Map<String, dynamic> json) =>
    AssignedSubject(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String?,
      name: json['name'] as String,
      code: json['code'] as String,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      roomNumber: json['roomNumber'] as String? ?? 'TBD',
      timeSlot: json['timeSlot'] as String? ?? 'TBD',
      classId: json['classId'] as String?,
      className: json['className'] as String?,
      year: (json['year'] as num?)?.toInt(),
      semester: (json['semester'] as num?)?.toInt(),
      branch: json['branch'] as String?,
      type: json['type'] as String?,
    );

Map<String, dynamic> _$AssignedSubjectToJson(AssignedSubject instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subjectId': instance.subjectId,
      'name': instance.name,
      'code': instance.code,
      'studentCount': instance.studentCount,
      'roomNumber': instance.roomNumber,
      'timeSlot': instance.timeSlot,
      'classId': instance.classId,
      'className': instance.className,
      'year': instance.year,
      'semester': instance.semester,
      'branch': instance.branch,
      'type': instance.type,
    };
