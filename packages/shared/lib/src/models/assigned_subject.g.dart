// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assigned_subject.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssignedSubject _$AssignedSubjectFromJson(Map<String, dynamic> json) =>
    AssignedSubject(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      roomNumber: json['roomNumber'] as String? ?? 'TBD',
      timeSlot: json['timeSlot'] as String? ?? 'TBD',
    );

Map<String, dynamic> _$AssignedSubjectToJson(AssignedSubject instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'code': instance.code,
      'studentCount': instance.studentCount,
      'roomNumber': instance.roomNumber,
      'timeSlot': instance.timeSlot,
    };
