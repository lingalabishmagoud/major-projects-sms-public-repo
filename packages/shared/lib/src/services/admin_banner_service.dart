import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/appwrite_constants.dart';
import 'auth_service.dart';

final adminBannerServiceProvider = Provider<AdminBannerService>((ref) {
  final client = Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId);
  return AdminBannerService(client);
});

class AdminBannerService {
  final Databases _db;

  AdminBannerService(Client client) : _db = Databases(client);

  Future<Map<String, dynamic>?> getActiveBanner() async {
    final res = await _db.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.adminBannersCollection,
      queries: [
        Query.equal('is_active', true),
        Query.orderDesc('\$updatedAt'),
        Query.limit(1),
      ],
    );
    if (res.documents.isEmpty) return null;
    return {'\$id': res.documents.first.$id, ...res.documents.first.data};
  }

  Future<List<Map<String, dynamic>>> getAllBanners() async {
    final res = await _db.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.adminBannersCollection,
      queries: [
        Query.orderDesc('\$createdAt'),
      ],
    );
    return res.documents.map((d) => {'\$id': d.$id, ...d.data}).toList();
  }

  Future<void> createOrUpdateBanner({String? id, required Map<String, dynamic> data}) async {
    if (id == null) {
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminBannersCollection,
        documentId: ID.unique(),
        data: data,
      );
    } else {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminBannersCollection,
        documentId: id,
        data: data,
      );
    }
  }

  Future<void> toggleBannerActive(String id, bool isActive) async {
    // If setting to true, we might want to deactivate others. For simplicity, just update this one.
    // If strict one-active rule is needed, we would list active banners and deactivate them first.
    if (isActive) {
      final active = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminBannersCollection,
        queries: [Query.equal('is_active', true)],
      );
      for (var doc in active.documents) {
        if (doc.$id != id) {
          await _db.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.adminBannersCollection,
            documentId: doc.$id,
            data: {'is_active': false},
          );
        }
      }
    }
    await _db.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.adminBannersCollection,
      documentId: id,
      data: {'is_active': isActive},
    );
  }

  Future<void> deleteBanner(String id) async {
    await _db.deleteDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.adminBannersCollection,
      documentId: id,
    );
  }
}
