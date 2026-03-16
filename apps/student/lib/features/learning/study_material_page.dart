// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

class StudyMaterialPage extends ConsumerStatefulWidget {
  const StudyMaterialPage({super.key});

  @override
  ConsumerState<StudyMaterialPage> createState() => _StudyMaterialPageState();
}

class _StudyMaterialPageState extends ConsumerState<StudyMaterialPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _materials = [];
  bool _hasFetched = false;
  // Track which file is being downloaded
  String? _downloadingId;

  Future<void> _loadMaterials(String userId) async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      String? classId;

      // Try fetching profile by document ID first (mock users: $id == userId)
      try {
        final profileDoc = await databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          documentId: userId,
        );
        classId = profileDoc.data['class_id']?.toString();
      } catch (_) {
        // Fallback: query by user_id field (real Appwrite auth accounts)
        final profileQuery = await databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('user_id', userId), Query.limit(1)],
        );
        if (profileQuery.documents.isNotEmpty) {
          classId = profileQuery.documents.first.data['class_id']?.toString();
        }
      }

      if (classId == null || classId.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final repository = ref.read(studyMaterialRepositoryProvider);
      final fetchedMaterials = await repository.getMaterialsByClass(classId);

      if (mounted) {
        setState(() {
          _materials = fetchedMaterials;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error loading materials: $e');
    }
  }

  /// Downloads directly via Appwrite SDK — no URL exposed in the browser.
  Future<void> _secureDownload(Map<String, dynamic> item) async {
    final fileId = item['file_id'] as String?;
    final title = (item['title'] as String?) ?? 'file';
    final fileType = (item['type'] as String?)?.toLowerCase() ?? 'bin';
    final docId = item[r'$id'] as String? ?? fileId ?? 'file';

    if (fileId == null || fileId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No file attached to this material.')),
        );
      }
      return;
    }

    if (mounted) setState(() => _downloadingId = docId);

    try {
      final repository = ref.read(studyMaterialRepositoryProvider);
      // SDK fetches bytes using the authenticated session — URL never reaches browser
      final bytes = await repository.downloadFileBytes(fileId);
      final uint8 = Uint8List.fromList(bytes);

      // Create a blob and trigger download entirely in-browser
      final blob = html.Blob([uint8]);
      final blobUrl = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: blobUrl)
        ..setAttribute('download', '$title.$fileType')
        ..style.display = 'none';
      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      html.Url.revokeObjectUrl(blobUrl);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.greenAccent, size: 18),
                const SizedBox(width: 10),
                Text('Downloaded: $title'),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  IconData _iconForType(String? type) {
    final t = type?.toLowerCase() ?? '';
    if (t.contains('pdf')) return Icons.picture_as_pdf;
    if (t.contains('mp4') || t.contains('video')) return Icons.video_file;
    if (t.contains('ppt') || t.contains('odp')) return Icons.co_present;
    if (t.contains('zip')) return Icons.folder_zip;
    if (t.contains('doc')) return Icons.description;
    return Icons.insert_drive_file;
  }

  Color _colorForType(String? type) {
    final t = type?.toLowerCase() ?? '';
    if (t.contains('pdf')) return Colors.redAccent;
    if (t.contains('mp4') || t.contains('video')) return Colors.purpleAccent;
    if (t.contains('ppt') || t.contains('odp')) return Colors.orangeAccent;
    if (t.contains('zip')) return Colors.amber;
    return AppTheme.neonCyan;
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Text('STUDY MATERIAL', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: userAsync.when(
                    data: (user) {
                      if (user == null) {
                        return const Center(child: Text('Not authenticated.', style: TextStyle(color: Colors.white70)));
                      }
                      if (!_hasFetched) {
                        _hasFetched = true;
                        _loadMaterials(user.$id);
                      }

                      if (_isLoading) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan));
                      }

                      if (_materials.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.folder_open, color: Colors.white24, size: 72),
                              const SizedBox(height: 16),
                              const Text('No study materials yet.', style: TextStyle(color: Colors.white54, fontSize: 16)),
                              const SizedBox(height: 8),
                              const Text(
                                'Your teacher hasn\'t uploaded any\nmaterials for your class yet.',
                                style: TextStyle(color: Colors.white38, fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              SpringButton(
                                onTap: () {
                                  setState(() { _hasFetched = false; });
                                  _loadMaterials(user.$id);
                                },
                                child: GlassContainer(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                  borderRadius: BorderRadius.circular(20),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.refresh, color: AppTheme.neonCyan, size: 18),
                                      SizedBox(width: 8),
                                      Text('Refresh', style: TextStyle(color: AppTheme.neonCyan)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return RefreshIndicator(
                        color: AppTheme.neonCyan,
                        onRefresh: () async {
                          setState(() { _hasFetched = false; _materials = []; });
                          await _loadMaterials(user.$id);
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          itemCount: _materials.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final item = _materials[index];
                            final type = item['type']?.toString();
                            final description = item['description']?.toString() ?? '';
                            final docId = item[r'$id'] as String? ?? '';
                            final isDownloading = _downloadingId == docId;

                            String dateStr = '';
                            if (item[r'$createdAt'] != null) {
                              try {
                                final date = DateTime.parse(item[r'$createdAt']);
                                dateStr = '${date.day}/${date.month}/${date.year}';
                              } catch (_) {}
                            }

                            return SpringButton(
                              onTap: isDownloading ? null : () => _secureDownload(item),
                              child: GlassContainer(
                                padding: const EdgeInsets.all(16),
                                borderRadius: BorderRadius.circular(20),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: _colorForType(type).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: _colorForType(type).withOpacity(0.3)),
                                      ),
                                      child: Icon(_iconForType(type), color: _colorForType(type), size: 28),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['title'] ?? 'Unknown',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item['type'] ?? 'FILE'} • ${item['size'] ?? ''}${dateStr.isNotEmpty ? ' • $dateStr' : ''}',
                                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                                          ),
                                          if (description.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              description,
                                              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (isDownloading)
                                      const SizedBox(
                                        width: 36, height: 36,
                                        child: CircularProgressIndicator(
                                          color: AppTheme.neonCyan,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    else
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppTheme.neonCyan.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
                                        ),
                                        child: const Icon(Icons.download_rounded, color: AppTheme.neonCyan, size: 20),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                    error: (e, st) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
