import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'class_details_page.dart';

class ManageBranchesPage extends ConsumerStatefulWidget {
  const ManageBranchesPage({super.key});

  @override
  ConsumerState<ManageBranchesPage> createState() => _ManageBranchesPageState();
}

class _ManageBranchesPageState extends ConsumerState<ManageBranchesPage> {
  List<Map<String, dynamic>> _branches = [];
  bool _isLoading = true;

  Databases get _databases => Databases(Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId));

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    setState(() => _isLoading = true);
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.branchesCollection,
        queries: [Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _branches = res.documents
              .map((d) => {'id': d.$id, 'name': d.data['name']})
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createBranch() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Branch'),
        content: TextField(
          controller: ctrl,
          decoration: AppTheme.inputDecoration(
            AppTheme.adminPrimary,
            hintText: 'e.g. CSE, IT, ECE',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.adminPrimary),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await _databases.createDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.branchesCollection,
            documentId: ID.unique(),
            data: {'name': result});
        _loadBranches();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  Future<void> _deleteBranch(String id) async {
    try {
      await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.branchesCollection,
          documentId: id);
      _loadBranches();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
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
                Padding(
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
                      Text('Manage Branches', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.adminPrimary))
                      : _branches.isEmpty
                          ? const Center(
                              child: Text('No branches found.',
                                  style: TextStyle(color: Colors.white54)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _branches.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (ctx, i) {
                                final b = _branches[i];
                                return GlassContainer(
                                  padding: const EdgeInsets.all(4),
                                  borderRadius: BorderRadius.circular(16),
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: AppTheme.adminPrimary,
                                      child: Icon(Icons.account_tree,
                                          color: Colors.white),
                                    ),
                                    title: Text(b['name'],
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.redAccent),
                                      onPressed: () => _deleteBranch(b['id']),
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
        onPressed: _createBranch,
        backgroundColor: AppTheme.adminPrimary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
