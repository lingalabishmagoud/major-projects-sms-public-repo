import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:appwrite/appwrite.dart';

class ManageTeachersPage extends StatefulWidget {
  const ManageTeachersPage({super.key});

  @override
  State<ManageTeachersPage> createState() => _ManageTeachersPageState();
}

class _ManageTeachersPageState extends State<ManageTeachersPage> {
  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = true;
  String _searchQuery = '';
  String? _filterDept;
  String? _filterStaffType;
  late final Databases _databases;

  final List<String> _staffTypes = ['Teaching Staff', 'Non-Teaching Staff'];
  List<String> _departmentNames = ['CSE', 'DS', 'CS', 'AIML'];
  List<String> get _departments => ['All', ..._departmentNames];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadTeachers();
  }

  Future<void> _loadTeachers() async {
    setState(() => _loading = true);
    try {
      // Fetch departments first
      try {
        final dRes = await _databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          queries: [Query.limit(100)],
        );
        final names = dRes.documents.map((d) => (d.data['code'] ?? d.data['name']).toString()).toSet().toList();
        if (names.isNotEmpty) {
          _departmentNames = names;
        }
      } catch (_) {}

      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('role', 'teacher'),
          Query.orderDesc(r'$createdAt'),
          Query.limit(500),
        ],
      );
      if (mounted) {
        setState(() {
          _teachers = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _applyFilters();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filtered = _teachers.where((t) {
        final name = (t['full_name'] ?? '').toString().toLowerCase();
        final dept = (t['department'] ?? '').toString();
        final staffType = (t['staff_type'] ?? '').toString();
        final matchSearch = _searchQuery.isEmpty || name.contains(_searchQuery.toLowerCase());
        final matchDept = _filterDept == null || _filterDept == 'All' || dept == _filterDept;
        final matchStaff = _filterStaffType == null || staffType == _filterStaffType;
        return matchSearch && matchDept && matchStaff;
      }).toList();
    });
  }

  Future<void> _editTeacher(Map<String, dynamic> teacher) async {
    final nameController = TextEditingController(text: teacher['full_name'] ?? '');
    String? selectedDept = teacher['department'];
    String? selectedStaffType = teacher['staff_type'];
    final departments = _departmentNames;
    final staffTypes = ['Teaching Staff', 'Non-Teaching Staff'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: const Text('Edit Teacher', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(nameController, 'Full Name', Icons.person_outline),
              const SizedBox(height: 12),
              _dialogDropdown<String>(
                value: selectedDept,
                hint: 'Department',
                items: departments.map((d) => DropdownMenuItem(
                  value: d,
                  child: Text(d, style: const TextStyle(color: Colors.white)),
                )).toList(),
                onChanged: (v) => setDs(() => selectedDept = v),
              ),
              const SizedBox(height: 12),
              _dialogDropdown<String>(
                value: selectedStaffType,
                hint: 'Staff Type',
                items: staffTypes.map((s) => DropdownMenuItem(
                  value: s,
                  child: Text(s, style: const TextStyle(color: Colors.white)),
                )).toList(),
                onChanged: (v) => setDs(() => selectedStaffType = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              onPressed: () async {
                try {
                  await _databases.updateDocument(
                    databaseId: AppwriteConstants.databaseId,
                    collectionId: AppwriteConstants.profilesCollection,
                    documentId: teacher['id'],
                    data: {
                      'full_name': nameController.text.trim(),
                      if (selectedDept != null) 'department': selectedDept,
                      if (selectedStaffType != null) 'staff_type': selectedStaffType,
                    },
                  );
                  Navigator.pop(ctx);
                  _loadTeachers();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teacher updated!')));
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

  Widget _dialogField(TextEditingController controller, String hint, IconData icon) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.white54, size: 18),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
    );
  }

  Widget _dialogDropdown<T>({required T? value, required String hint, required List<DropdownMenuItem<T>> items, required ValueChanged<T?> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint, style: const TextStyle(color: Colors.white38)),
          dropdownColor: AppTheme.backgroundDark,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Teachers', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: _loadTeachers),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                GlassContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.white54),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Search teachers...',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                          onChanged: (v) {
                            _searchQuery = v;
                            _applyFilters();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildFilterWidget('Dept', _filterDept ?? 'All', _departments, (v) {
                      setState(() => _filterDept = v == 'All' ? null : v);
                      _applyFilters();
                    })),
                    const SizedBox(width: 12),
                    Expanded(child: _buildStaffTypeFilter()),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassContainer(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              borderRadius: BorderRadius.circular(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat('Total', '${_teachers.length}', Colors.white),
                  _buildStat('Showing', '${_filtered.length}', AppTheme.adminPrimary),
                  _buildStat('Active', '${_teachers.where((t) => t['is_active'] == true).length}', Colors.greenAccent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                : _filtered.isEmpty
                    ? const Center(child: Text('No teachers found.', style: TextStyle(color: Colors.white54)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _buildTeacherCard(_filtered[index]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ],
    );
  }

  Widget _buildFilterWidget(String label, String current, List<String> options, ValueChanged<String> onChanged) {
    return GestureDetector(
      onTap: () async {
        final val = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(
            backgroundColor: AppTheme.backgroundDark,
            title: Text('Filter by $label', style: const TextStyle(color: Colors.white)),
            children: options.map((o) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, o),
              child: Text(o, style: TextStyle(color: o == current ? AppTheme.adminPrimary : Colors.white70)),
            )).toList(),
          ),
        );
        if (val != null) onChanged(val);
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$label: $current', style: TextStyle(color: current == 'All' ? Colors.white54 : AppTheme.adminPrimary, fontSize: 13)),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white38, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffTypeFilter() {
    final current = _filterStaffType ?? 'All';
    final options = ['All', ..._staffTypes];
    return GestureDetector(
      onTap: () async {
        final val = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(
            backgroundColor: AppTheme.backgroundDark,
            title: const Text('Filter by Staff Type', style: TextStyle(color: Colors.white)),
            children: options.map((o) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, o),
              child: Text(o, style: TextStyle(color: o == current ? AppTheme.adminPrimary : Colors.white70)),
            )).toList(),
          ),
        );
        if (val != null) {
          setState(() => _filterStaffType = val == 'All' ? null : val);
          _applyFilters();
        }
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Type: $current', style: TextStyle(color: _filterStaffType == null ? Colors.white54 : AppTheme.adminPrimary, fontSize: 13), overflow: TextOverflow.ellipsis),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white38, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherCard(Map<String, dynamic> teacher) {
    final name = teacher['full_name'] ?? 'Unknown';
    final email = teacher['email'] ?? '';
    final dept = teacher['department'] ?? 'N/A';
    final staffType = teacher['staff_type'] ?? 'N/A';
    final isActive = teacher['is_active'] == true;
    final isTeaching = staffType == 'Teaching Staff';

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.teacherPrimary.withOpacity(0.2),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'T',
              style: TextStyle(color: AppTheme.teacherPrimary, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(isActive ? 'Active' : 'Inactive',
                          style: TextStyle(color: isActive ? Colors.greenAccent : Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(email, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _tagChip(dept, AppTheme.adminPrimary),
                    const SizedBox(width: 8),
                    _tagChip(isTeaching ? '📚 Teaching' : '🏢 Non-Teaching', isTeaching ? Colors.blueAccent : Colors.orange),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Colors.white54),
            onPressed: () => _editTeacher(teacher),
          ),
        ],
      ),
    );
  }

  Widget _tagChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
