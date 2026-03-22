import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/appwrite_constants.dart';
import 'auth_service.dart';

final campusNewsServiceProvider = Provider<CampusNewsService>((ref) {
  final client = Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId);
  return CampusNewsService(client);
});

class CampusNewsService {
  final Databases _db;

  CampusNewsService(Client client) : _db = Databases(client);

  Future<List<Map<String, dynamic>>> getNewsFeed() async {
    final res = await _db.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.campusNewsCollection,
      queries: [
        Query.orderDesc('\$createdAt'),
      ],
    );
    return res.documents.map((d) => {'\$id': d.$id, ...d.data}).toList();
  }

  Future<void> createNewsPost(Map<String, dynamic> data) async {
    await _db.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.campusNewsCollection,
      documentId: ID.unique(),
      data: data,
    );
  }

  Future<void> deleteNewsPost(String documentId) async {
    await _db.deleteDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.campusNewsCollection,
      documentId: documentId,
    );
  }
}
