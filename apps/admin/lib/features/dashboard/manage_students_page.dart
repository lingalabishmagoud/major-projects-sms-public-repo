import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:appwrite/appwrite.dart';

class ManageStudentsPage extends StatefulWidget {
  const ManageStudentsPage({super.key});

  @override
  State<ManageStudentsPage> createState() => _ManageStudentsPageState();
}

class _ManageStudentsPageState extends State<ManageStudentsPage> {
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = true;
  String _searchQuery = '';
  String? _filterBranch;
  int? _filterYear;
  late final Databases _databases;

  final List<String> _branches = ['All', 'CSE', 'DS', 'CS', 'AIML'];
  final List<int> _years = [1, 2, 3, 4];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _loading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('role', 'student'),
          Query.orderDesc(r'$createdAt'),
          Query.limit(500),
        ],
      );
      if (mounted) {
        setState(() {
          _students = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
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
      _filtered = _students.where((s) {
        final name = (s['full_name'] ?? '').toString().toLowerCase();
        final roll = (s['roll_number'] ?? '').toString().toLowerCase();
        final branch = (s['branch'] ?? '').toString();
        final year = s['year'];
        final matchSearch = _searchQuery.isEmpty ||
            name.contains(_searchQuery.toLowerCase()) ||
            roll.contains(_searchQuery.toLowerCase());
        final matchBranch = _filterBranch == null || _filterBranch == 'All' || branch == _filterBranch;
        final matchYear = _filterYear == null || year == _filterYear;
        return matchSearch && matchBranch && matchYear;
      }).toList();
    });
  }

  Future<void> _editStudent(Map<String, dynamic> student) async {
    final nameController = TextEditingController(text: student['full_name'] ?? '');
    final rollController = TextEditingController(text: student['roll_number'] ?? '');
    int? selectedYear = student['year'] is int ? student['year'] : null;
    int? selectedSemester = student['semester'] is int ? student['semester'] : null;
    String? selectedBranch = student['branch'];
    final branches = ['CSE', 'DS', 'CS', 'AIML'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: const Text('Edit Student', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nameController, 'Full Name', Icons.person_outline),
                const SizedBox(height: 12),
                _dialogField(rollController, 'Roll Number', Icons.numbers),
                const SizedBox(height: 12),
                _dialogDropdown<int>(
                  value: selectedYear,
                  hint: 'Year',
                  items: [1, 2, 3, 4].map((y) => DropdownMenuItem(
                    value: y,
                    child: Text('Year $y', style: const TextStyle(color: Colors.white)),
                  )).toList(),
                  onChanged: (v) => setDs(() => selectedYear = v),
                ),
                const SizedBox(height: 12),
                _dialogDropdown<String>(
                  value: selectedBranch,
                  hint: 'Branch',
                  items: branches.map((b) => DropdownMenuItem(
                    value: b,
                    child: Text(b, style: const TextStyle(color: Colors.white)),
                  )).toList(),
                  onChanged: (v) => setDs(() => selectedBranch = v),
                ),
                const SizedBox(height: 12),
                _dialogDropdown<int>(
                  value: selectedSemester,
                  hint: 'Semester',
                  items: [1, 2].map((s) => DropdownMenuItem(
                    value: s,
                    child: Text('Semester $s', style: const TextStyle(color: Colors.white)),
                  )).toList(),
                  onChanged: (v) => setDs(() => selectedSemester = v),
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
                  await _databases.updateDocument(
                    databaseId: AppwriteConstants.databaseId,
                    collectionId: AppwriteConstants.profilesCollection,
                    documentId: student['id'],
                    data: {
                      'full_name': nameController.text.trim(),
                      'roll_number': rollController.text.trim(),
                      if (selectedYear != null) 'year': selectedYear,
                      if (selectedBranch != null) 'branch': selectedBranch,
                      if (selectedSemester != null) 'semester': selectedSemester,
                    },
                  );
                  Navigator.pop(ctx);
                  _loadStudents();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student updated!')));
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
        title: const Text('Manage Students', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: _loadStudents),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                // Search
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
                            hintText: 'Search by name or roll number...',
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
                // Filters Row
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterChip('Branch', _filterBranch ?? 'All', _branches, (v) {
                        setState(() => _filterBranch = v == 'All' ? null : v);
                        _applyFilters();
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildYearFilter(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Stats row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassContainer(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              borderRadius: BorderRadius.circular(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat('Total', '${_students.length}', Colors.white),
                  _buildStat('Showing', '${_filtered.length}', AppTheme.adminPrimary),
                  _buildStat('Active', '${_students.where((s) => s['is_active'] == true).length}', Colors.greenAccent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                : _filtered.isEmpty
                    ? const Center(child: Text('No students found.', style: TextStyle(color: Colors.white54)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildStudentCard(_filtered[index]);
                        },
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

  Widget _buildFilterChip(String label, String current, List<String> options, ValueChanged<String> onChanged) {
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

  Widget _buildYearFilter() {
    final current = _filterYear == null ? 'All' : 'Year $_filterYear';
    return GestureDetector(
      onTap: () async {
        final val = await showDialog<int?>(
          context: context,
          builder: (ctx) => SimpleDialog(
            backgroundColor: AppTheme.backgroundDark,
            title: const Text('Filter by Year', style: TextStyle(color: Colors.white)),
            children: [
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, null),
                child: const Text('All Years', style: TextStyle(color: Colors.white70)),
              ),
              ..._years.map((y) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, y),
                child: Text('Year $y', style: TextStyle(color: _filterYear == y ? AppTheme.adminPrimary : Colors.white70)),
              )),
            ],
          ),
        );
        setState(() => _filterYear = val);
        _applyFilters();
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Year: $current', style: TextStyle(color: _filterYear == null ? Colors.white54 : AppTheme.adminPrimary, fontSize: 13)),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white38, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final name = student['full_name'] ?? 'Unknown';
    final email = student['email'] ?? '';
    final roll = student['roll_number'] ?? 'N/A';
    final year = student['year'];
    final branch = student['branch'] ?? 'N/A';
    final isActive = student['is_active'] == true;

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'S',
              style: TextStyle(color: AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 18),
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
                    _tagChip('Roll: $roll', Colors.blueAccent),
                    const SizedBox(width: 8),
                    if (year != null) _tagChip('Year $year', Colors.orange),
                    const SizedBox(width: 8),
                    _tagChip(branch, AppTheme.adminPrimary),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Colors.white54),
            onPressed: () => _editStudent(student),
          ),
        ],
      ),
    );
  }

  Widget _tagChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
