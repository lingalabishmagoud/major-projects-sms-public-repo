// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'student_stats.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StudentStats _$StudentStatsFromJson(Map<String, dynamic> json) => StudentStats(
  attendancePercentage:
      (json['attendancePercentage'] as num?)?.toDouble() ?? 0.0,
  cgpa: (json['cgpa'] as num?)?.toDouble() ?? 0.0,
  nextClassName: json['nextClassName'] as String? ?? 'No classes',
  nextClassTime: json['nextClassTime'] as String? ?? '',
  recentAnnouncementTitle:
      json['recentAnnouncementTitle'] as String? ?? 'No new announcements',
);

Map<String, dynamic> _$StudentStatsToJson(StudentStats instance) =>
    <String, dynamic>{
      'attendancePercentage': instance.attendancePercentage,
      'cgpa': instance.cgpa,
      'nextClassName': instance.nextClassName,
      'nextClassTime': instance.nextClassTime,
      'recentAnnouncementTitle': instance.recentAnnouncementTitle,
    };
