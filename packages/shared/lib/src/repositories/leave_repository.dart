import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/appwrite_constants.dart';
import '../models/leave_request.dart';
import '../services/auth_service.dart';

final leaveRepositoryProvider = Provider<LeaveRepository>((ref) {
  return LeaveRepository(ref.watch(appwriteDatabasesProvider));
});

class LeaveRepository {
  final Databases _databases;

  LeaveRepository(this._databases);

  Future<LeaveRequest> createLeaveRequest({
    required String userId,
    required String userName,
    required String role,
    String? classId,
    required String reason,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final doc = await _databases.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      documentId: ID.unique(),
      data: {
        'user_id': userId,
        'user_name': userName,
        'role': role,
        if (classId != null) 'class_id': classId,
        'reason': reason,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'status': 'Pending',
      },
    );
    return LeaveRequest.fromMap(doc.data);
  }

  Future<List<LeaveRequest>> getMyLeaves(String userId) async {
    final response = await _databases.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      queries: [
        Query.equal('user_id', userId),
        Query.orderDesc('\$createdAt'),
      ],
    );
    return response.documents.map((d) => LeaveRequest.fromMap(d.data)).toList();
  }

  Future<List<LeaveRequest>> getPendingLeavesByRole(String role) async {
    final response = await _databases.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      queries: [
        Query.equal('role', role),
        Query.equal('status', 'Pending'),
        Query.orderDesc('\$createdAt'),
      ],
    );
    return response.documents.map((d) => LeaveRequest.fromMap(d.data)).toList();
  }

  Future<void> updateLeaveStatus({
    required String leaveId,
    required String status,
  }) async {
    await _databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      documentId: leaveId,
      data: {'status': status},
    );
  }

  Future<void> deleteLeaveRequest(String leaveId) async {
    await _databases.deleteDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      documentId: leaveId,
    );
  }

  Future<void> updateLeaveRequest({
    required String leaveId,
    required String reason,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.leaveRequestsCollection,
      documentId: leaveId,
      data: {
        'reason': reason,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
      },
    );
  }
}
