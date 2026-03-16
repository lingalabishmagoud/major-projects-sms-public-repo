import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:appwrite/appwrite.dart';

class ManageClubsPage extends StatefulWidget {
  const ManageClubsPage({super.key});

  @override
  State<ManageClubsPage> createState() => _ManageClubsPageState();
}

class _ManageClubsPageState extends State<ManageClubsPage> {
  List<Map<String, dynamic>> _clubs = [];
  bool _loading = true;
  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadClubs();
  }

  Future<void> _loadClubs() async {
    setState(() => _loading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.clubsCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _clubs = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteClub(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Club', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this student club?', style: TextStyle(color: Colors.white54)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.clubsCollection,
          documentId: id,
        );
        _loadClubs();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Club deleted')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _showAddUpdateDialog({Map<String, dynamic>? club}) async {
    final nameController = TextEditingController(text: club?['name'] ?? '');
    final descController = TextEditingController(text: club?['description'] ?? '');
    final leadController = TextEditingController(text: club?['lead'] ?? '');
    final categoryController = TextEditingController(text: club?['category'] ?? '');
    final memberCtrl = TextEditingController(text: club?['member_count']?.toString() ?? '0');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: Text(club == null ? 'Add Student Club' : 'Update Club', style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildField(nameController, 'Club Name'),
                const SizedBox(height: 12),
                _buildField(descController, 'Description', maxLines: 3),
                const SizedBox(height: 12),
                _buildField(leadController, 'Club Lead / Head'),
                const SizedBox(height: 12),
                _buildField(categoryController, 'Category (e.g. Technical, Cultural)'),
                const SizedBox(height: 12),
                _buildField(memberCtrl, 'Member Count', isNumber: true),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              onPressed: () async {
                try {
                  final data = {
                    'name': nameController.text.trim(),
                    'description': descController.text.trim(),
                    'lead': leadController.text.trim(),
                    'category': categoryController.text.trim(),
                    'member_count': int.tryParse(memberCtrl.text) ?? 0,
                  };
                  if (club == null) {
                    await _databases.createDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.clubsCollection,
                      documentId: ID.unique(),
                      data: data,
                    );
                  } else {
                    await _databases.updateDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.clubsCollection,
                      documentId: club['id'],
                      data: data,
                    );
                  }
                  Navigator.pop(ctx);
                  _loadClubs();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Club saved successfully!')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String hint, {int maxLines = 1, bool isNumber = false}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      maxLines: maxLines,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Clubs Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: _loadClubs),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.pinkAccent,
        onPressed: () => _showAddUpdateDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
          : _clubs.isEmpty
              ? const Center(child: Text('No clubs found.', style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _clubs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final c = _clubs[index];
                    return GlassContainer(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Colors.pinkAccent.withOpacity(0.2),
                                child: Text(
                                  (c['name'] ?? 'C')[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c['name'] ?? 'Unknown Name',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text('Lead: ${c['lead'] ?? 'N/A'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                    if ((c['category'] ?? '').toString().isNotEmpty)
                                      Text(c['category'], style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                child: Text('${c['member_count'] ?? 0} Members', style: const TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white10),
                          const SizedBox(height: 8),
                          Text(c['description'] ?? 'No description provided.',
                              style: const TextStyle(color: Colors.white54, fontSize: 13), maxLines: 3, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.edit, color: Colors.white54, size: 18),
                                label: const Text('Edit', style: TextStyle(color: Colors.white54)),
                                onPressed: () => _showAddUpdateDialog(club: c),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.delete, color: Colors.redAccent, size: 18),
                                label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                onPressed: () => _deleteClub(c['id']),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
