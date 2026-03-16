import 'package:json_annotation/json_annotation.dart';

part 'admin_notification.g.dart';

@JsonSerializable()
class AdminNotification {
  @JsonKey(name: r'$id')
  final String id;
  final String title;
  final String message;
  final String type;   // 'grade_submission', 'all_submitted', etc.
  @JsonKey(name: 'is_read')
  final bool isRead;
  @JsonKey(name: 'data_json')
  final String? dataJson;
  @JsonKey(name: r'$createdAt')
  final String? createdAt;

  AdminNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    this.dataJson,
    this.createdAt,
  });

  factory AdminNotification.fromJson(Map<String, dynamic> json) =>
      _$AdminNotificationFromJson(json);

  Map<String, dynamic> toJson() => _$AdminNotificationToJson(this);
}
