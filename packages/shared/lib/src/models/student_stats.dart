import 'package:json_annotation/json_annotation.dart';

part 'student_stats.g.dart';

@JsonSerializable()
class StudentStats {
  final double attendancePercentage;
  final double cgpa;
  final String nextClassName;
  final String nextClassTime;
  final String recentAnnouncementTitle;

  StudentStats({
    this.attendancePercentage = 0.0,
    this.cgpa = 0.0,
    this.nextClassName = 'No classes',
    this.nextClassTime = '',
    this.recentAnnouncementTitle = 'No new announcements',
  });

  factory StudentStats.fromJson(Map<String, dynamic> json) => _$StudentStatsFromJson(json);
  Map<String, dynamic> toJson() => _$StudentStatsToJson(this);
}
