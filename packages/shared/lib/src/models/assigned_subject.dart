import 'package:json_annotation/json_annotation.dart';

part 'assigned_subject.g.dart';

@JsonSerializable()
class AssignedSubject {
  final String id; // This will map to class_subjects.id
  final String? subjectId; // Real subjects.id
  final String name;
  final String code;
  final int studentCount;
  final String roomNumber;
  final String timeSlot;
  final String? classId;
  final String? className;
  final int? year;
  final int? semester;
  final String? branch;
  final String? type;

  AssignedSubject({
    required this.id,
    this.subjectId,
    required this.name,
    required this.code,
    this.studentCount = 0,
    this.roomNumber = 'TBD',
    this.timeSlot = 'TBD',
    this.classId,
    this.className,
    this.year,
    this.semester,
    this.branch,
    this.type,
  });

  factory AssignedSubject.fromJson(Map<String, dynamic> json) => _$AssignedSubjectFromJson(json);
  Map<String, dynamic> toJson() => _$AssignedSubjectToJson(this);
}
