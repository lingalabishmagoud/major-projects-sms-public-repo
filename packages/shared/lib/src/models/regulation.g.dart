// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'regulation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Regulation _$RegulationFromJson(Map<String, dynamic> json) => Regulation(
  id: json[r'$id'] as String,
  name: json['name'] as String,
  description: json['description'] as String,
  configJson: json['config_json'] as String,
  createdBy: json['created_by'] as String,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$RegulationToJson(Regulation instance) =>
    <String, dynamic>{
      r'$id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'config_json': instance.configJson,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt?.toIso8601String(),
    };
