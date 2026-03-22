import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class ManageSubjectsPage extends StatefulWidget {
  const ManageSubjectsPage({super.key});

  @override
  State<ManageSubjectsPage> createState() => _ManageSubjectsPageState();
}

class _ManageSubjectsPageState extends State<ManageSubjectsPage> {
  List<Map<String, dynamic>> _subjects = [];
  bool _isLoading = true;

  Databases get _databases => Databases(Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId));

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() => _isLoading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.orderAsc(r'$createdAt'), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _subjects = response.documents
              .map((d) => {
                'id': d.$id, 
                'name': d.data['name'] ?? '', 
                'code': d.data['code'] ?? '',
                'credits': d.data['credits'] ?? 3,
                'type': d.data['type'] ?? 'Theory',
                'year': d.data['year'],
                'semester': d.data['semester'],
              })
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showSubjectDialog([Map<String, dynamic>? subject]) async {
    final isEditing = subject != null;
    final nameController = TextEditingController(text: subject?['name']);
    final codeController = TextEditingController(text: subject?['code']);
    final creditsController = TextEditingController(text: subject?['credits']?.toString() ?? '3');
    String selectedType = subject?['type'] ?? 'Theory';
    
    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: GlassContainer(
                padding: const EdgeInsets.all(24),
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Edit Subject' : 'Add New Subject',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: AppTheme.inputDecoration(
                        AppTheme.adminPrimary,
                        hintText: 'Subject Name (e.g. Mathematics)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: codeController,
                      style: const TextStyle(color: Colors.white),
                      decoration: AppTheme.inputDecoration(
                        AppTheme.adminPrimary,
                        hintText: 'Subject Code (e.g. MATH101)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: creditsController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: AppTheme.inputDecoration(
                        AppTheme.adminPrimary,
                        hintText: 'Credits (e.g. 3)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.adminPrimary.withOpacity(0.5)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedType,
                          dropdownColor: AppTheme.backgroundDark,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                          items: ['Theory', 'Lab']
                              .map((type) => DropdownMenuItem(
                                    value: type,
                                    child: Text(type),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setStateDialog(() => selectedType = value);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () {
                            if (nameController.text.trim().isEmpty) return;
                            Navigator.pop(context, {
                              'name': nameController.text.trim(),
                              'code': codeController.text.trim(),
                              'credits': int.tryParse(creditsController.text.trim()) ?? 3,
                              'type': selectedType,
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.adminPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                          child: Text(isEditing ? 'Save' : 'Add', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }
        );
      }
    );

    if (result != null) {
      try {
        if (isEditing) {
          await _databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: subject['id'],
            data: {
              'name': result['name'],
              'code': result['code'],
              'credits': result['credits'],
              'type': result['type'],
            },
          );
        } else {
          await _databases.createDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: ID.unique(),
            data: {
              'name': result['name'],
              'code': result['code'],
              'credits': result['credits'],
              'type': result['type'],
            },
          );
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isEditing ? 'Subject updated successfully!' : 'Subject added successfully!'), 
              backgroundColor: Colors.green
            ),
          );
          await _loadSubjects();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _deleteSubject(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: GlassContainer(
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delete Subject',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  'Are you sure you want to delete "$name"?\n\n⚠️ This will also automatically remove it from:\n• All department curriculums\n• All class assignments\n• All class schedules',
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Delete Everywhere', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }
    );

    if (confirm == true) {
      try {
        // Step 1: Delete from global subjects
        await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.subjectsCollection,
          documentId: id,
        );

        // Step 2: Cascade delete from department_subjects
        try {
          bool hasMore = true;
          while (hasMore) {
            final deptRes = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.departmentSubjectsCollection,
              queries: [Query.equal('subject_id', id), Query.limit(100)],
            );
            for (final doc in deptRes.documents) {
              await _databases.deleteDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.departmentSubjectsCollection,
                documentId: doc.$id,
              );
            }
            hasMore = deptRes.documents.length == 100;
          }
        } catch (_) {}

        // Step 3: Cascade delete from class_subjects
        try {
          bool hasMore = true;
          while (hasMore) {
            final classRes = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classSubjectsCollection,
              queries: [Query.equal('subject_id', id), Query.limit(100)],
            );
            for (final doc in classRes.documents) {
              await _databases.deleteDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.classSubjectsCollection,
                documentId: doc.$id,
              );
            }
            hasMore = classRes.documents.length == 100;
          }
        } catch (_) {}

        // Step 4: Cascade delete from class_schedules
        try {
          bool hasMore = true;
          while (hasMore) {
            final schedRes = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classSchedulesCollection,
              queries: [Query.equal('subject_id', id), Query.limit(100)],
            );
            for (final doc in schedRes.documents) {
              await _databases.deleteDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.classSchedulesCollection,
                documentId: doc.$id,
              );
            }
            hasMore = schedRes.documents.length == 100;
          }
        } catch (_) {}

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Subject deleted from all departments, classes and schedules!'), backgroundColor: Colors.green),
          );
          await _loadSubjects();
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
                      : _subjects.isEmpty
                          ? const Center(child: Text('No subjects found in the system.', style: TextStyle(color: Colors.white54)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _subjects.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final sub = _subjects[index];
                                return GlassContainer(
                                  padding: const EdgeInsets.all(4),
                                  borderRadius: BorderRadius.circular(16),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                    leading: CircleAvatar(
                                      backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
                                      child: Icon(
                                        sub['type'] == 'Lab' ? Icons.science : Icons.book, 
                                        color: AppTheme.adminPrimary
                                      ),
                                    ),
                                    title: Text(sub['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                                    subtitle: Text('${sub['code']} • ${sub['credits']} Credits • ${sub['type']}', style: const TextStyle(color: Colors.white54)),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Colors.white70),
                                          onPressed: () => _showSubjectDialog(sub),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                          onPressed: () => _deleteSubject(sub['id'], sub['name']),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubjectDialog(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Subject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.adminPrimary,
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
          Expanded(child: Text('Manage Subjects', style: AppTheme.titleLarge)),
        ],
      ),
    );
  }
}
