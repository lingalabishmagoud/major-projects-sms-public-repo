import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';
import 'package:shared/src/utils/jntu_grading_schema.dart';

part 'regulation.g.dart';

/// Represents a custom regulation (e.g. R22, R18, R27)
/// created by an admin. Stores per-exam-type component configurations.
@JsonSerializable()
class Regulation {
  @JsonKey(name: r'$id')
  final String id;
  final String name;           // "R22", "R18", "R27"
  final String description;
  @JsonKey(name: 'config_json')
  final String configJson;     // JSON: { "mid": {...}, "internal_lab": {...}, ... }
  @JsonKey(name: 'created_by')
  final String createdBy;
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;

  Regulation({
    required this.id,
    required this.name,
    required this.description,
    required this.configJson,
    required this.createdBy,
    this.createdAt,
  });

  factory Regulation.fromJson(Map<String, dynamic> json) =>
      _$RegulationFromJson(json);

  Map<String, dynamic> toJson() => _$RegulationToJson(this);

  /// Decode the config to get a specific exam schema
  JNTUExamSchema? getExamSchema(String examTypeKey) {
    try {
      final config = jsonDecode(configJson) as Map<String, dynamic>;
      final examConfig = config[examTypeKey] as Map<String, dynamic>?;
      if (examConfig == null) return null;

      final totalMarks = (examConfig['totalMarks'] as num).toDouble();
      final compList = examConfig['components'] as List<dynamic>;
      final components = compList.map((c) {
        return JNTUComponent(
          key: c['key'] as String,
          label: c['label'] as String,
          maxMarks: (c['maxMarks'] as num).toDouble(),
        );
      }).toList();

      return JNTUExamSchema(
        key: examTypeKey,
        displayName: JNTUGradingSchema.examTypeLabels[examTypeKey] ?? examTypeKey,
        regulation: name,
        totalMarks: totalMarks,
        components: components,
      );
    } catch (_) {
      return null;
    }
  }

  /// Get all available exam schemas from this regulation
  Map<String, JNTUExamSchema> get allSchemas {
    final result = <String, JNTUExamSchema>{};
    for (final key in JNTUGradingSchema.examTypeLabels.keys) {
      final schema = getExamSchema(key);
      if (schema != null) result[key] = schema;
    }
    return result;
  }

  /// Build a default config JSON for a given seed regulation (R22 or R18)
  static String buildDefaultConfigJson(String seedRegulation) {
    final schemas = JNTUGradingSchema.schemasForRegulation(seedRegulation);
    final config = <String, dynamic>{};
    for (final s in schemas) {
      config[s.key] = {
        'totalMarks': s.totalMarks,
        'components': s.components.map((c) => {
          'key': c.key,
          'label': c.label,
          'maxMarks': c.maxMarks,
        }).toList(),
      };
    }
    return jsonEncode(config);
  }
}
