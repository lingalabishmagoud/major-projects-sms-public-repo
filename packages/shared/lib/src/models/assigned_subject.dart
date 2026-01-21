import 'package:json_annotation/json_annotation.dart';

part 'assigned_subject.g.dart';

@JsonSerializable()
class AssignedSubject {
  final String id;
  final String name;
  final String code;
  final int studentCount;
  final String roomNumber;
  final String timeSlot;

  AssignedSubject({
    required this.id,
    required this.name,
    required this.code,
    this.studentCount = 0,
    this.roomNumber = 'TBD',
    this.timeSlot = 'TBD',
  });

  factory AssignedSubject.fromJson(Map<String, dynamic> json) => _$AssignedSubjectFromJson(json);
  Map<String, dynamic> toJson() => _$AssignedSubjectToJson(this);
}
