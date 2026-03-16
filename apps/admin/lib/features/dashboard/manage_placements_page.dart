import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:appwrite/appwrite.dart';
import 'package:intl/intl.dart';

class ManagePlacementsPage extends StatefulWidget {
  const ManagePlacementsPage({super.key});

  @override
  State<ManagePlacementsPage> createState() => _ManagePlacementsPageState();
}

class _ManagePlacementsPageState extends State<ManagePlacementsPage> {
  List<Map<String, dynamic>> _placements = [];
  bool _loading = true;
  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadPlacements();
  }

  Future<void> _loadPlacements() async {
    setState(() => _loading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.placementsCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _placements = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deletePlacement(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Placement Drive', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this placement drive?', style: TextStyle(color: Colors.white54)),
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
          collectionId: AppwriteConstants.placementsCollection,
          documentId: id,
        );
        _loadPlacements();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Placement deleted')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _showAddUpdateDialog({Map<String, dynamic>? placement}) async {
    final companyController = TextEditingController(text: placement?['company_name'] ?? '');
    final roleController = TextEditingController(text: placement?['role'] ?? '');
    final packageController = TextEditingController(text: placement?['package'] ?? '');
    final eligibilityController = TextEditingController(text: placement?['eligibility'] ?? '');
    final descController = TextEditingController(text: placement?['description'] ?? '');
    final locationController = TextEditingController(text: placement?['location'] ?? '');
    String status = placement?['status'] ?? 'Active';
    DateTime selectedDate;
    if (placement?['deadline'] != null) {
      try {
        selectedDate = DateTime.parse(placement!['deadline']);
      } catch (_) {
        selectedDate = DateTime.now().add(const Duration(days: 30));
      }
    } else {
      selectedDate = DateTime.now().add(const Duration(days: 30));
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: Text(placement == null ? 'Add Placement Drive' : 'Update Drive', style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildField(companyController, 'Company Name'),
                const SizedBox(height: 12),
                _buildField(roleController, 'Job Role / Position'),
                const SizedBox(height: 12),
                _buildField(packageController, 'Package (e.g. 12 LPA)'),
                const SizedBox(height: 12),
                _buildField(locationController, 'Location'),
                const SizedBox(height: 12),
                _buildField(eligibilityController, 'Eligibility Criteria'),
                const SizedBox(height: 12),
                _buildField(descController, 'Description', maxLines: 3),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: status,
                      dropdownColor: AppTheme.backgroundDark,
                      isExpanded: true,
                      style: const TextStyle(color: Colors.white),
                      items: ['Active', 'Closed'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (v) => setDs(() => status = v!),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Application Deadline', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  subtitle: Text(DateFormat('MMM dd, yyyy').format(selectedDate), style: const TextStyle(color: Colors.white)),
                  trailing: const Icon(Icons.calendar_today, color: Colors.white54),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) setDs(() => selectedDate = date);
                  },
                ),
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
                    'company_name': companyController.text.trim(),
                    'role': roleController.text.trim(),
                    'package': packageController.text.trim(),
                    'location': locationController.text.trim(),
                    'eligibility': eligibilityController.text.trim(),
                    'description': descController.text.trim(),
                    'status': status,
                    'deadline': DateFormat('yyyy-MM-dd').format(selectedDate),
                  };
                  if (placement == null) {
                    await _databases.createDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.placementsCollection,
                      documentId: ID.unique(),
                      data: data,
                    );
                  } else {
                    await _databases.updateDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.placementsCollection,
                      documentId: placement['id'],
                      data: data,
                    );
                  }
                  Navigator.pop(ctx);
                  _loadPlacements();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Placement saved!')));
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

  Widget _buildField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      maxLines: maxLines,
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
        title: const Text('Placements Cell', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: _loadPlacements),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.tealAccent,
        onPressed: () => _showAddUpdateDialog(),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
          : _placements.isEmpty
              ? const Center(child: Text('No placement drives found.', style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _placements.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final p = _placements[index];
                    return GlassContainer(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(p['company_name'] ?? 'Unknown Company',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: p['status'] == 'Active' ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(p['status'] ?? 'Active', style: TextStyle(
                                  color: p['status'] == 'Active' ? Colors.greenAccent : Colors.redAccent,
                                  fontSize: 12, fontWeight: FontWeight.bold,
                                )),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.work, color: Colors.tealAccent, size: 16),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${p['role'] ?? 'N/A'}', style: const TextStyle(color: Colors.white70, fontSize: 14))),
                          ]),
                          const SizedBox(height: 4),
                          Row(children: [
                            const Icon(Icons.currency_rupee, color: Colors.orangeAccent, size: 16),
                            const SizedBox(width: 8),
                            Text('${p['package'] ?? 'N/A'}', style: const TextStyle(color: Colors.orangeAccent, fontSize: 14)),
                            const SizedBox(width: 16),
                            if ((p['location'] ?? '').toString().isNotEmpty) ...[
                              const Icon(Icons.location_on, color: Colors.white38, size: 14),
                              const SizedBox(width: 4),
                              Text('${p['location']}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          ]),
                          const SizedBox(height: 8),
                          if ((p['eligibility'] ?? '').toString().isNotEmpty)
                            Text('Eligibility: ${p['eligibility']}', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                          const SizedBox(height: 4),
                          if (p['deadline'] != null)
                            Text('Deadline: ${p['deadline']}', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.edit, color: Colors.white54, size: 18),
                                label: const Text('Edit', style: TextStyle(color: Colors.white54)),
                                onPressed: () => _showAddUpdateDialog(placement: p),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.delete, color: Colors.redAccent, size: 18),
                                label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                onPressed: () => _deletePlacement(p['id']),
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
