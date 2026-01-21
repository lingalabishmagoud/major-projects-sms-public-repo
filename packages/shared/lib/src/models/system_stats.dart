import 'package:json_annotation/json_annotation.dart';

part 'system_stats.g.dart';

@JsonSerializable()
class SystemStats {
  final int totalStudents;
  final int totalTeachers;
  final int totalUsers;
  final int activeNow;

  SystemStats({
    this.totalStudents = 0,
    this.totalTeachers = 0,
    this.totalUsers = 0,
    this.activeNow = 0,
  });

  factory SystemStats.fromJson(Map<String, dynamic> json) => _$SystemStatsFromJson(json);
  Map<String, dynamic> toJson() => _$SystemStatsToJson(this);
}
