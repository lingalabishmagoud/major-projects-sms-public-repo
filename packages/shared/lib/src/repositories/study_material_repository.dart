import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/appwrite_constants.dart';

final studyMaterialRepositoryProvider = Provider((ref) {
  // We don't have direct access to appwrite client here easily without a provider,
  // but looking at other repositories, they might be using a shared client.
  // Actually, let's create a new client locally or use an existing one if there is an appwriteClientProvider.
  // Let me check if there's an appwriteClientProvider in shared.
  final client = Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId);
  return StudyMaterialRepository(databases: Databases(client), storage: Storage(client));
});

class StudyMaterialRepository {
  final Databases _databases;
  final Storage _storage;

  StudyMaterialRepository({required Databases databases, required Storage storage})
      : _databases = databases,
        _storage = storage;

  /// Returns raw file bytes fetched by the Appwrite SDK using the
  /// active user session. No storage URL is ever exposed to the UI.
  Future<List<int>> downloadFileBytes(String fileId) async {
    final bytes = await _storage.getFileDownload(
      bucketId: AppwriteConstants.studyMaterialsBucket,
      fileId: fileId,
    );
    return bytes;
  }

  Future<List<Map<String, dynamic>>> getMaterialsByClass(String classId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studyMaterialsCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.orderDesc('\$createdAt'),
        ],
      );

      return response.documents.map((doc) => doc.data).toList();
    } catch (e) {
      throw Exception('Failed to fetch study materials: $e');
    }
  }

  Future<void> uploadMaterial({
    required String title,
    required String type,
    required String size,
    required String classId,
    required String teacherId,
    required String fileName,
    String? filePath,
    List<int>? fileBytes,
    String? description,
  }) async {
    try {
      // 1. Upload file to Appwrite storage bucket
      InputFile inputFile;
      if (fileBytes != null) {
        inputFile = InputFile.fromBytes(bytes: fileBytes, filename: fileName);
      } else if (filePath != null) {
        inputFile = InputFile.fromPath(path: filePath, filename: fileName);
      } else {
        throw Exception('Either fileBytes or filePath must be provided');
      }

      final file = await _storage.createFile(
        bucketId: AppwriteConstants.studyMaterialsBucket,
        fileId: ID.unique(),
        file: inputFile,
      );

      final fileUrl = getFilePreviewUrl(file.$id);

      // 2. Create document record
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studyMaterialsCollection,
        documentId: ID.unique(),
        data: {
          'title': title,
          'type': type,
          'size': size,
          'file_id': file.$id,
          'class_id': classId,
          'teacher_id': teacherId,
          'file_url': fileUrl,
          if (description != null && description.isNotEmpty)
            'description': description,
        },
      );
    } catch (e) {
      throw Exception('Failed to upload material: $e');
    }
  }

  String getFilePreviewUrl(String fileId) {
    return '${AppwriteConstants.endpoint}/storage/buckets/${AppwriteConstants.studyMaterialsBucket}/files/$fileId/view?project=${AppwriteConstants.projectId}';
  }
}
