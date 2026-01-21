// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_stats.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SystemStats _$SystemStatsFromJson(Map<String, dynamic> json) => SystemStats(
  totalStudents: (json['totalStudents'] as num?)?.toInt() ?? 0,
  totalTeachers: (json['totalTeachers'] as num?)?.toInt() ?? 0,
  totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
  activeNow: (json['activeNow'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$SystemStatsToJson(SystemStats instance) =>
    <String, dynamic>{
      'totalStudents': instance.totalStudents,
      'totalTeachers': instance.totalTeachers,
      'totalUsers': instance.totalUsers,
      'activeNow': instance.activeNow,
    };
