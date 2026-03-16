import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared/shared.dart';

class UploadStudyMaterialPage extends ConsumerStatefulWidget {
  const UploadStudyMaterialPage({super.key});

  @override
  ConsumerState<UploadStudyMaterialPage> createState() => _UploadStudyMaterialPageState();
}

class _UploadStudyMaterialPageState extends ConsumerState<UploadStudyMaterialPage> {
  bool _isLoading = true;
  bool _isUploading = false;
  List<Map<String, dynamic>> _myUploads = [];
  bool _hasFetched = false;

  Future<void> _loadMyUploads(String teacherId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Get materials filtered by teacherId
      final res = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studyMaterialsCollection,
        queries: [
          Query.equal('teacher_id', teacherId),
          Query.orderDesc('\$createdAt'),
        ],
      );

      if (mounted) {
        setState(() {
          _myUploads = res.documents.map((d) => d.data).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error loading uploads: $e');
    }
  }

  Future<void> _pickAndUploadFile(String teacherId) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true, // Crucial for Web support
      );

      if (result != null && result.files.isNotEmpty) {
        final platformFile = result.files.single;
        final filePath = platformFile.path;
        final fileBytes = platformFile.bytes;
        final fileName = platformFile.name;
        final sizeBytes = platformFile.size;

        if (filePath == null && fileBytes == null) {
          throw Exception('Could not read file data or path');
        }
        
        // Calculate readable size
        String sizeStr;
        if (sizeBytes < 1024 * 1024) {
          sizeStr = '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
        } else {
          sizeStr = '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
        }

        // Determine type from extension
        final extension = platformFile.extension?.toUpperCase() ?? 'FILE';

        // Prompt for title and class
        if (!mounted) return;
        final details = await _showUploadDialog(fileName);
        
        if (details != null && mounted) {
          setState(() => _isUploading = true);
          
          final repository = ref.read(studyMaterialRepositoryProvider);
          await repository.uploadMaterial(
            title: details['title']!,
            type: extension,
            size: sizeStr,
            classId: details['classId']!,
            teacherId: teacherId,
            filePath: filePath,
            fileBytes: fileBytes,
            fileName: fileName,
            description: details['description'],
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Material uploaded successfully!')),
            );
            // Refresh list
            _loadMyUploads(teacherId);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<Map<String, String?>?> _showUploadDialog(String defaultTitle) async {
    final titleController = TextEditingController(text: defaultTitle);
    final descriptionController = TextEditingController();
    const selectedClassId = "69b25a3f98d506126b7b";

    return showDialog<Map<String, String?>>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.upload_file, color: AppTheme.teacherSecondary),
              SizedBox(width: 10),
              Text('Upload Details', style: TextStyle(color: Colors.white, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.teacherSecondary)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comments / Description (optional)',
                  labelStyle: TextStyle(color: Colors.white54),
                  alignLabelWithHint: true,
                  hintText: 'e.g. Chapter 3 notes, refer to page 42...',
                  hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.teacherSecondary)),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.class_, color: AppTheme.teacherSecondary, size: 16),
                    SizedBox(width: 8),
                    Text('Class: CS101 (Default)', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.teacherSecondary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (titleController.text.trim().isEmpty) return;
                Navigator.pop(context, {
                  'title': titleController.text.trim(),
                  'classId': selectedClassId,
                  'description': descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                });
              },
              child: const Text('Upload'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _downloadOrViewFile(Map<String, dynamic> item) async {
    final fileUrl = item['file_url'] as String?;
    final fileId = item['file_id'] as String?;

    String? finalUrl;
    if (fileUrl != null && fileUrl.isNotEmpty) {
      finalUrl = fileUrl;
    } else if (fileId != null && fileId.isNotEmpty) {
      final repository = ref.read(studyMaterialRepositoryProvider);
      finalUrl = repository.getFilePreviewUrl(fileId);
    }

    if (finalUrl != null) {
      final uri = Uri.parse(finalUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file URL')),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No file linked to this material')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(
        children: [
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
                        return const Center(child: Text('Not authenticated', style: TextStyle(color: Colors.white54)));
                      }

                      if (!_hasFetched) {
                        _hasFetched = true;
                        _loadMyUploads(user.$id);
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            SpringButton(
                              onTap: _isUploading ? null : () => _pickAndUploadFile(user.$id),
                              child: GlassContainer(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                borderRadius: BorderRadius.circular(24),
                                opacity: 0.05,
                                border: Border.all(color: AppTheme.teacherSecondary.withOpacity(0.3), width: 2, style: BorderStyle.solid),
                                child: Column(
                                  children: [
                                    if (_isUploading)
                                      const CircularProgressIndicator(color: AppTheme.teacherSecondary)
                                    else ...[
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(color: AppTheme.teacherPrimary.withOpacity(0.2), shape: BoxShape.circle),
                                        child: const Icon(Icons.cloud_upload_outlined, size: 40, color: AppTheme.teacherSecondary),
                                      ),
                                      const SizedBox(height: 16),
                                      Text('Upload New Material', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                                      const SizedBox(height: 8),
                                      const Text('Supported: PDF, DOCX, PPTX, MP4', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    ]
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Recent Uploads', style: AppTheme.titleLarge.copyWith(fontSize: 16)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (_isLoading)
                              const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
                            else if (_myUploads.isEmpty)
                              const Expanded(child: Center(child: Text("You haven't uploaded any materials yet.", style: TextStyle(color: Colors.white54))))
                            else
                              Expanded(
                                child: ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: _myUploads.length,
                                  separatorBuilder: (c, i) => const Divider(color: Colors.white10),
                                  itemBuilder: (context, index) {
                                    final mat = _myUploads[index];
                                    final title = mat['title'] ?? 'Unknown';
                                    final type = mat['type']?.toString().toLowerCase() ?? '';
                                    final size = mat['size'] ?? 'Unknown';
                                    
                                    // Parse date
                                    String dateStr = 'Unknown Date';
                                    if (mat['\$createdAt'] != null) {
                                      try {
                                        final date = DateTime.parse(mat['\$createdAt']);
                                        dateStr = '${date.day}/${date.month}/${date.year}';
                                      } catch (_) {}
                                    }

                                    IconData fileIcon = Icons.description;
                                    if (type.contains('pdf')) fileIcon = Icons.picture_as_pdf;
                                    else if (type.contains('mp4')) fileIcon = Icons.video_file;
                                    else if (type.contains('ppt')) fileIcon = Icons.co_present;

                                    return ListTile(
                                      onTap: () => _downloadOrViewFile(mat),
                                      contentPadding: EdgeInsets.zero,
                                      leading: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                                        child: Icon(fileIcon, color: AppTheme.teacherSecondary),
                                      ),
                                      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      subtitle: Text('$type • $size • $dateStr', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                      trailing: const Icon(Icons.download, color: AppTheme.teacherSecondary, size: 20),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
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
