import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final client = Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId);
  return NotificationService(Databases(client));
});

class NotificationService {
  final Databases _db;

  NotificationService(this._db);

  Future<void> sendNotification({
    required String userId, // 'all', 'all_students', 'all_teachers', 'all_admins', or specific user ID
    required String title,
    required String message,
    required String senderId,
    required String senderName,
    String type = 'info',
  }) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.notificationsCollection,
        documentId: ID.unique(),
        data: {
          'user_id': userId,
          'title': title,
          'message': message,
          'sender_id': senderId,
          'sender_name': senderName,
          'is_read': false,
          'type': type,
        },
      );
    } catch (e) {
      // Ignore or log error
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotifications(String currentUserId, String userRole) async {
    try {
      // Fetch personal and role-based notifications
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.notificationsCollection,
        queries: [
          Query.orderDesc('\$createdAt'),
          Query.limit(50)
        ],
      );

      final docs = res.documents.where((doc) {
        final uid = doc.data['user_id'];
        return uid == currentUserId || 
               uid == 'all' || 
               uid == 'all_${userRole}s';
      }).toList();

      return docs.map((d) => {
        'id': d.$id,
        ...d.data
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.notificationsCollection,
        documentId: notificationId,
        data: {
          'is_read': true,
        },
      );
    } catch (e) {
      // Ignore error
    }
  }
}
