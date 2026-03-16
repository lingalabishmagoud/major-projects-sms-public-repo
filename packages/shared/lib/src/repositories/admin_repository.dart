import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/system_stats.dart';
import 'package:shared/src/models/app_user.dart';
import 'package:shared/src/services/auth_service.dart';

class AdminRepository {
  final Databases _databases;
  final Account _account;

  AdminRepository(this._databases, this._account);

  Databases get databases => _databases;
  Account get account => _account;

  Future<SystemStats> getSystemStats() async {
    try {
      final studentList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'student'), Query.limit(1000)],
      );
      final teacherList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'teacher'), Query.limit(1000)],
      );
      final allList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.limit(1000)],
      );

      return SystemStats(
        totalStudents: studentList.total,
        totalTeachers: teacherList.total,
        totalUsers: allList.total,
        activeNow: 1,
      );
    } catch (e) {
      return SystemStats(
        totalStudents: 0,
        totalTeachers: 0,
        totalUsers: 0,
        activeNow: 0,
      );
    }
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.orderDesc('\$createdAt'),
          Query.limit(50),
        ],
      );

      return response.documents.map((doc) {
        final e = doc.data;
        return AppUser(
          id: doc.$id,
          email: e['email'] ?? 'No Email',
          fullName: e['full_name'] ?? 'Unknown',
          role: e['role'] ?? 'student',
          subRole: e['sub_role'] ?? 'none',
          isActive: e['is_active'] ?? true,
          classId: e['class_id'],
          createdAt: DateTime.tryParse(doc.$createdAt),
        );
      }).toList();
    } catch (e) {
      return [
        AppUser(id: '1', email: 'admin@school.com', fullName: 'Admin User', role: 'admin'),
        AppUser(id: '2', email: 'teacher@school.com', fullName: 'Teacher User', role: 'teacher'),
        AppUser(id: '3', email: 'student@school.com', fullName: 'Student User', role: 'student'),
      ];
    }
  }

  Future<void> createUser({
    required String email,
    required String password,
    required String role,
    required String fullName,
  }) async {
    // Create user account
    final user = await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: fullName,
    );

    // Create user profile document
    await _databases.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.profilesCollection,
      documentId: user.$id,
      data: {
        'email': email,
        'full_name': fullName,
        'role': role,
        'sub_role': 'none',
        'is_active': true,
      },
    );
  }

  Future<void> updateUserProfile({
    required String userId,
    required bool isActive,
    required String subRole,
  }) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: userId,
        data: {
          'is_active': isActive,
          'sub_role': subRole,
        },
      );
    } catch (e) {
      throw 'Failed to update user profile: $e';
    }
  }

  Future<void> createAnnouncement(
      String title, String content, String? targetRole) async {
    try {
      final user = await _account.get();
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: ID.unique(),
        data: {
          'title': title,
          'content': content,
          'target_role': targetRole == 'all' ? null : targetRole,
          'created_by': user.$id,
        },
      );
    } catch (e) {
      throw 'Failed to create announcement: $e';
    }
  }

  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [Query.orderDesc('\$createdAt'), Query.limit(100)],
      );
      return res.documents.map((d) => {'id': d.$id, ...d.data}).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> updateAnnouncement(String id, String title, String content, String? targetRole) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: id,
        data: {
          'title': title,
          'content': content,
          'target_role': targetRole == 'all' ? null : targetRole,
        },
      );
    } catch(e) {
      throw 'Failed to update announcement: $e';
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      await _databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: id,
      );
    } catch(e) {
      throw 'Failed to delete announcement: $e';
    }
  }

  Future<void> scheduleClass({
    required String classId,
    required String subjectId,
    required String teacherId,
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required String roomNumber,
  }) async {
    try {
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        documentId: ID.unique(),
        data: {
          'class_id': classId,
          'subject_id': subjectId,
          'teacher_id': teacherId,
          'day_of_week': dayOfWeek,
          'start_time': startTime,
          'end_time': endTime,
          'room_number': roomNumber,
        },
      );
    } catch (e) {
      throw 'Failed to schedule class: $e';
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    ref.watch(appwriteDatabasesProvider),
    ref.watch(appwriteAccountProvider),
  );
});
