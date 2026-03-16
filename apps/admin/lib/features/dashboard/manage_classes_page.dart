import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'class_details_page.dart';

class ManageClassesPage extends ConsumerStatefulWidget {
  const ManageClassesPage({super.key});

  @override
  ConsumerState<ManageClassesPage> createState() => _ManageClassesPageState();
}

class _ManageClassesPageState extends ConsumerState<ManageClassesPage> {
  List<Map<String, dynamic>> _classes = [];
  bool _isLoading = true;

  Databases get _databases => Databases(Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId));

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.orderAsc(r'$createdAt'), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _classes = response.documents
              .map((d) => {'id': d.$id, 'name': d.data['name'] ?? ''})
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _renameClass(String classId, String oldName) async {
    final controller = TextEditingController(text: oldName);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Class Name'),
          content: TextField(
            controller: controller,
            decoration: AppTheme.inputDecoration(
              AppTheme.adminPrimary,
              hintText: 'New Class Name',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              child: const Text('Save'),
            ),
          ],
        );
      }
    );

    if (result != null && result.isNotEmpty && result != oldName) {
      try {
        await _databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: classId,
          data: {'name': result},
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Class renamed successfully!'), backgroundColor: Colors.green),
          );
          await _loadClasses();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to rename: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _createClass() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add New Class'),
          content: TextField(
            controller: controller,
            decoration: AppTheme.inputDecoration(
              AppTheme.adminPrimary,
              hintText: 'E.g., CSE-Section-B',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              child: const Text('Add'),
            ),
          ],
        );
      }
    );

    if (result != null && result.isNotEmpty) {
      try {
        await _databases.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: ID.unique(),
          data: {'name': result},
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Class added successfully!'), backgroundColor: Colors.green),
          );
          await _loadClasses();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _deleteClass(String classId, String className) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Class'),
          content: Text('Are you sure you want to delete the class "$className"? This will also affect enrolled students and schedules.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      }
    );

    if (confirm == true) {
      try {
        await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: classId,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Class deleted successfully!'), backgroundColor: Colors.green),
          );
          await _loadClasses();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                      : _classes.isEmpty
                          ? const Center(child: Text('No classes found in the system.', style: TextStyle(color: Colors.white54)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _classes.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final cl = _classes[index];
                                return GlassContainer(
                                  padding: const EdgeInsets.all(4),
                                  borderRadius: BorderRadius.circular(16),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                    leading: CircleAvatar(
                                      backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
                                      child: const Icon(Icons.class_, color: AppTheme.adminPrimary),
                                    ),
                                    title: Text(cl['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ClassDetailsPage(classId: cl['id'], className: cl['name']),
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit, color: AppTheme.adminPrimary),
                                          onPressed: () => _renameClass(cl['id'], cl['name']),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                          onPressed: () => _deleteClass(cl['id'], cl['name']),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createClass,
        backgroundColor: AppTheme.adminPrimary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Text('Manage Classes', style: AppTheme.titleLarge),
        ],
      ),
    );
  }
}
