class LeaveRequest {
  final String id;
  final String userId;
  final String userName;
  final String role;
  final String? classId;
  final String reason;
  final DateTime startDate;
  final DateTime endDate;
  final String status;
  final DateTime createdAt;

  LeaveRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.role,
    this.classId,
    required this.reason,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.createdAt,
  });

  factory LeaveRequest.fromMap(Map<String, dynamic> map) {
    return LeaveRequest(
      id: map['\$id'] ?? '',
      userId: map['user_id'] ?? '',
      userName: map['user_name'] ?? '',
      role: map['role'] ?? '',
      classId: map['class_id'],
      reason: map['reason'] ?? '',
      startDate: DateTime.parse(map['start_date']),
      endDate: DateTime.parse(map['end_date']),
      status: map['status'] ?? 'Pending',
      createdAt: DateTime.parse(map['\$createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'role': role,
      'class_id': classId,
      'reason': reason,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'status': status,
    };
  }
}
