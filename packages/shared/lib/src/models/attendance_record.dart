import 'package:json_annotation/json_annotation.dart';

part 'attendance_record.g.dart';

@JsonSerializable()
class AttendanceRecord {
  final String? id;
  @JsonKey(name: 'student_id')
  final String studentId;
  @JsonKey(name: 'subject_id')
  final String subjectId;
  final DateTime date;
  final String status;

  AttendanceRecord({
    this.id,
    required this.studentId,
    required this.subjectId,
    required this.date,
    required this.status,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => _$AttendanceRecordFromJson(json);
  Map<String, dynamic> toJson() => _$AttendanceRecordToJson(this);
}
