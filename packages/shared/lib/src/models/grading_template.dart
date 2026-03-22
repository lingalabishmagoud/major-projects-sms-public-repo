import 'package:json_annotation/json_annotation.dart';

part 'grading_template.g.dart';

@JsonSerializable()
class GradingTemplate {
  @JsonKey(name: r'$id')
  final String id;
  final String name;
  final String description;
  @JsonKey(name: 'max_marks')
  final double maxMarks;
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;
  @JsonKey(name: 'created_by')
  final String createdBy;
  /// Display name of the regulation, e.g. 'R22'
  final String regulation;
  /// 'mid', 'internal_lab', 'external_lab', 'semester'
  @JsonKey(name: 'exam_type_key')
  final String examTypeKey;
  /// ID of the custom Regulation document (if created via Regulation Editor)
  @JsonKey(name: 'regulation_id')
  final String? regulationId;
  @JsonKey(name: 'year')
  final int? year;
  @JsonKey(name: 'semester')
  final int? semester;

  GradingTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.maxMarks,
    this.createdAt,
    required this.createdBy,
    required this.regulation,
    required this.examTypeKey,
    this.regulationId,
    this.year,
    this.semester,
  });

  factory GradingTemplate.fromJson(Map<String, dynamic> json) =>
      _$GradingTemplateFromJson(json);

  Map<String, dynamic> toJson() => _$GradingTemplateToJson(this);
}
