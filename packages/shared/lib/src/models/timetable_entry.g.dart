// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timetable_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TimetableEntry _$TimetableEntryFromJson(Map<String, dynamic> json) =>
    TimetableEntry(
      id: json['id'] as String,
      subjectName: json['subjectName'] as String,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      roomNumber: json['roomNumber'] as String,
      teacherName: json['teacherName'] as String,
      dayOfWeek: json['dayOfWeek'] as String,
    );

Map<String, dynamic> _$TimetableEntryToJson(TimetableEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subjectName': instance.subjectName,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'roomNumber': instance.roomNumber,
      'teacherName': instance.teacherName,
      'dayOfWeek': instance.dayOfWeek,
    };
