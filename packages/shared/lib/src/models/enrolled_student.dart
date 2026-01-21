import 'package:json_annotation/json_annotation.dart';

part 'enrolled_student.g.dart';

@JsonSerializable()
class EnrolledStudent {
  final String id;
  final String name;
  final String enrollmentNumber;
  final String? avatarUrl;

  EnrolledStudent({
    required this.id,
    required this.name,
    required this.enrollmentNumber,
    this.avatarUrl,
  });

  factory EnrolledStudent.fromJson(Map<String, dynamic> json) => _$EnrolledStudentFromJson(json);
  Map<String, dynamic> toJson() => _$EnrolledStudentToJson(this);
}
