import 'package:json_annotation/json_annotation.dart';

part 'timetable_entry.g.dart';

@JsonSerializable()
class TimetableEntry {
  final String id;
  final String subjectName;
  final String startTime;
  final String endTime;
  final String roomNumber;
  final String teacherName;
  final String dayOfWeek; // Monday, Tuesday, etc.

  TimetableEntry({
    required this.id,
    required this.subjectName,
    required this.startTime,
    required this.endTime,
    required this.roomNumber,
    required this.teacherName,
    required this.dayOfWeek,
  });

  factory TimetableEntry.fromJson(Map<String, dynamic> json) => _$TimetableEntryFromJson(json);
  Map<String, dynamic> toJson() => _$TimetableEntryToJson(this);
}
