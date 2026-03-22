import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class DepartmentCurriculumPage extends StatefulWidget {
  final Map<String, dynamic> dept;
  final Databases db;
  const DepartmentCurriculumPage(
      {super.key, required this.dept, required this.db});

  @override
  State<DepartmentCurriculumPage> createState() =>
      _DepartmentCurriculumPageState();
}

class _DepartmentCurriculumPageState extends State<DepartmentCurriculumPage> {
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _globalSubjects = [];

  /// All mappings for this department (all years/sems)
  List<Map<String, dynamic>> _allMappings = [];

  int _selectedYear = 1;
  int _selectedSemester = 1;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      // Load subjects and dept mappings in parallel
      final subjectsRes = await widget.db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.limit(500)],
      );

      final mappingsRes = await widget.db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.departmentSubjectsCollection,
        queries: [
          Query.equal('department_id', widget.dept['id']),
          Query.limit(500),
        ],
      );

      if (mounted) {
        setState(() {
          _globalSubjects = subjectsRes.documents
              .map((d) => {
                    'id': d.$id,
                    'name': d.data['name'] ?? 'Unknown',
                    'code': d.data['code'] ?? '',
                    'type': d.data['type'] ?? 'Theory',
                    'credits': d.data['credits'] ?? 3,
                  })
              .toList()
            ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

          _allMappings = mappingsRes.documents
              .map((d) => {
                    'id': d.$id,
                    'subject_id': d.data['subject_id'],
                    'year': d.data['year'],
                    'semester': d.data['semester'],
                  })
              .toList();

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  /// Returns mappings for the currently selected year/semester
  List<Map<String, dynamic>> get _currentMappings => _allMappings
      .where((m) =>
          m['year'] == _selectedYear && m['semester'] == _selectedSemester)
      .toList();

  /// Returns subject IDs already assigned to current year/sem
  Set<String> get _assignedSubjectIds =>
      _currentMappings.map((m) => m['subject_id'] as String).toSet();

  // ─── BULK ADD DIALOG ───────────────────────────────────────────────────────
  void _showBulkAddDialog() {
    final selectedIds = <String>{};

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final alreadyAssigned = _assignedSubjectIds;

          return AlertDialog(
            backgroundColor: const Color(0xFF0F1B35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side:
                  BorderSide(color: AppTheme.adminPrimary.withOpacity(0.5)),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.library_add,
                        color: AppTheme.adminPrimary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Add Subjects — Year $_selectedYear, Sem $_selectedSemester',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.dept['name']} • ${selectedIds.length} selected',
                  style: TextStyle(
                      color: AppTheme.adminPrimary.withOpacity(0.8),
                      fontSize: 12),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 420,
              child: Column(
                children: [
                  // Select All / Clear All row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.select_all,
                            size: 16, color: AppTheme.adminPrimary),
                        label: const Text('Select All',
                            style: TextStyle(
                                color: AppTheme.adminPrimary, fontSize: 12)),
                        onPressed: () {
                          setDlg(() {
                            // Select all NOT already assigned
                            selectedIds.addAll(_globalSubjects
                                .where(
                                    (s) => !alreadyAssigned.contains(s['id']))
                                .map((s) => s['id'] as String));
                          });
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.deselect,
                            size: 16, color: Colors.white54),
                        label: const Text('Clear',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12)),
                        onPressed: () => setDlg(() => selectedIds.clear()),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _globalSubjects.length,
                      separatorBuilder: (_, __) =>
                          const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, index) {
                        final sub = _globalSubjects[index];
                        final subId = sub['id'] as String;
                        final alreadyIn = alreadyAssigned.contains(subId);
                        final isSelected = selectedIds.contains(subId);
                        final typeColor = sub['type'] == 'Lab'
                            ? Colors.orangeAccent
                            : Colors.cyanAccent;

                        return CheckboxListTile(
                          value: alreadyIn ? true : isSelected,
                          tristate: false,
                          activeColor: alreadyIn
                              ? Colors.green
                              : AppTheme.adminPrimary,
                          checkColor: Colors.white,
                          title: Text(
                            sub['name'],
                            style: TextStyle(
                                color: alreadyIn
                                    ? Colors.white38
                                    : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                          subtitle: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: typeColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(sub['type'],
                                    style: TextStyle(
                                        color: typeColor, fontSize: 10)),
                              ),
                              const SizedBox(width: 8),
                              Text('${sub['code']} • ${sub['credits']} Cr',
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 11)),
                              if (alreadyIn) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text('Added',
                                      style: TextStyle(
                                          color: Colors.green, fontSize: 10)),
                                ),
                              ],
                            ],
                          ),
                          onChanged: alreadyIn
                              ? null // already assigned, can't toggle here
                              : (val) {
                                  setDlg(() {
                                    if (val == true) {
                                      selectedIds.add(subId);
                                    } else {
                                      selectedIds.remove(subId);
                                    }
                                  });
                                },
                          controlAffinity: ListTileControlAffinity.leading,
                          tileColor: alreadyIn
                              ? Colors.green.withOpacity(0.04)
                              : isSelected
                                  ? AppTheme.adminPrimary.withOpacity(0.08)
                                  : null,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white54)),
              ),
              if (selectedIds.isNotEmpty)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.adminPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.check, color: Colors.white, size: 18),
                  label: Text('Assign ${selectedIds.length} Subject(s)',
                      style: const TextStyle(color: Colors.white)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _bulkAssign(selectedIds.toList());
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  // ─── BULK ASSIGN ──────────────────────────────────────────────────────────
  Future<void> _bulkAssign(List<String> subjectIds) async {
    setState(() => _isSaving = true);
    int successCount = 0;
    for (final sid in subjectIds) {
      try {
        final doc = await widget.db.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentSubjectsCollection,
          documentId: ID.unique(),
          data: {
            'department_id': widget.dept['id'],
            'branch': widget.dept['code'],
            'subject_id': sid,
            'year': _selectedYear,
            'semester': _selectedSemester,
          },
        );
        _allMappings.add({
          'id': doc.$id,
          'subject_id': sid,
          'year': _selectedYear,
          'semester': _selectedSemester,
        });
        successCount++;
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '$successCount subject(s) assigned to Year $_selectedYear, Sem $_selectedSemester!'),
        backgroundColor: Colors.green,
      ));
    }
  }

  // ─── BULK REMOVE DIALOG ───────────────────────────────────────────────────
  void _showBulkRemoveDialog() {
    final assigned = _currentMappings;
    if (assigned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No subjects assigned to this Year/Semester yet.'),
      ));
      return;
    }

    final selectedMappingIds = <String>{};

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF1A0B0B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.remove_circle_outline,
                      color: Colors.redAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Remove Subjects — Year $_selectedYear, Sem $_selectedSemester',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.dept['name']} • ${selectedMappingIds.length} selected for removal',
                style: TextStyle(
                    color: Colors.redAccent.withOpacity(0.8), fontSize: 12),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 380,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.select_all,
                          size: 16, color: Colors.redAccent),
                      label: const Text('Select All',
                          style:
                              TextStyle(color: Colors.redAccent, fontSize: 12)),
                      onPressed: () => setDlg(() => selectedMappingIds
                          .addAll(assigned.map((m) => m['id'] as String))),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.deselect,
                          size: 16, color: Colors.white54),
                      label: const Text('Clear',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 12)),
                      onPressed: () =>
                          setDlg(() => selectedMappingIds.clear()),
                    ),
                  ],
                ),
                const Divider(color: Colors.white10),
                Expanded(
                  child: ListView.separated(
                    itemCount: assigned.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final mapping = assigned[index];
                      final mappingId = mapping['id'] as String;
                      final sub = _globalSubjects.firstWhere(
                        (g) => g['id'] == mapping['subject_id'],
                        orElse: () => {'name': 'Unknown', 'code': '', 'type': ''},
                      );
                      final isSelected = selectedMappingIds.contains(mappingId);

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: Colors.redAccent,
                        checkColor: Colors.white,
                        title: Text(
                          sub['name'],
                          style: TextStyle(
                              color: isSelected ? Colors.redAccent : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                        subtitle: Text(
                          '${sub['code']} • ${sub['type']}',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 11),
                        ),
                        onChanged: (val) {
                          setDlg(() {
                            if (val == true) {
                              selectedMappingIds.add(mappingId);
                            } else {
                              selectedMappingIds.remove(mappingId);
                            }
                          });
                        },
                        controlAffinity: ListTileControlAffinity.leading,
                        tileColor: isSelected
                            ? Colors.redAccent.withOpacity(0.08)
                            : null,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54)),
            ),
            if (selectedMappingIds.isNotEmpty)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon:
                    const Icon(Icons.delete, color: Colors.white, size: 18),
                label: Text(
                    'Remove ${selectedMappingIds.length} Subject(s)',
                    style: const TextStyle(color: Colors.white)),
                onPressed: () {
                  Navigator.pop(ctx);
                  _bulkRemove(selectedMappingIds.toList());
                },
              ),
          ],
        ),
      ),
    );
  }

  // ─── BULK REMOVE ─────────────────────────────────────────────────────────
  Future<void> _bulkRemove(List<String> mappingIds) async {
    setState(() => _isSaving = true);
    int count = 0;
    for (final mid in mappingIds) {
      try {
        await widget.db.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentSubjectsCollection,
          documentId: mid,
        );
        _allMappings.removeWhere((m) => m['id'] == mid);
        count++;
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$count subject(s) removed from curriculum!'),
        backgroundColor: Colors.orange,
      ));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final currentMappings = _currentMappings;
    final displaySubjects = currentMappings.map((m) {
      final global = _globalSubjects.firstWhere(
        (g) => g['id'] == m['subject_id'],
        orElse: () => {},
      );
      return {'mapping_id': m['id'], ...global};
    }).where((s) => s.isNotEmpty).toList();

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 8),
                _buildYearSemSelector(),
                const SizedBox(height: 4),
                // Stats row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.book, size: 14, color: AppTheme.adminPrimary.withOpacity(0.8)),
                      const SizedBox(width: 6),
                      Text(
                        '${displaySubjects.length} subject(s) in Year $_selectedYear, Sem $_selectedSemester',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.adminPrimary))
                      : _errorMessage != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                                    const SizedBox(height: 12),
                                    const Text('Error loading subjects', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 8),
                                    Text(_errorMessage!, style: const TextStyle(color: Colors.white54, fontSize: 12), textAlign: TextAlign.center),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(onPressed: _loadData, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                                  ],
                                ),
                              ),
                            )
                      : displaySubjects.isEmpty
                          ? _buildEmpty()
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                              itemCount: displaySubjects.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final sub = displaySubjects[index];
                                final typeColor = sub['type'] == 'Lab'
                                    ? Colors.orangeAccent
                                    : Colors.cyanAccent;
                                return GlassContainer(
                                  padding: const EdgeInsets.all(14),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppTheme.adminPrimary.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.menu_book,
                                            color: AppTheme.adminPrimary),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              sub['name'] ?? 'Unknown',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: typeColor.withOpacity(0.12),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    sub['type'] ?? '',
                                                    style: TextStyle(color: typeColor, fontSize: 10),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '${sub['code']} • ${sub['credits']} Credits',
                                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
          if (_isSaving)
            Container(
              color: Colors.black45,
              child: const Center(
                  child: CircularProgressIndicator(color: AppTheme.adminPrimary)),
            ),
        ],
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (displaySubjects.isNotEmpty)
            FloatingActionButton.extended(
              heroTag: 'remove',
              onPressed: _showBulkRemoveDialog,
              backgroundColor: Colors.redAccent,
              icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
              label: const Text('Remove Subjects',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(width: 12),
          FloatingActionButton.extended(
            heroTag: 'add',
            onPressed: _showBulkAddDialog,
            backgroundColor: AppTheme.adminPrimary,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Add Subjects',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_stories, size: 70, color: Colors.white.withOpacity(0.15)),
          const SizedBox(height: 16),
          const Text(
            'No subjects assigned yet.',
            style: TextStyle(color: Colors.white54, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap "Add Subjects" to assign subjects to Year $_selectedYear, Sem $_selectedSemester.',
            style: const TextStyle(color: Colors.white30, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Curriculum', style: AppTheme.titleLarge),
              Text(
                widget.dept['name'],
                style: const TextStyle(
                    color: AppTheme.adminPrimary, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Spacer(),
          GlassContainer(
            padding: const EdgeInsets.all(8),
            borderRadius: BorderRadius.circular(10),
            child: IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white70),
              onPressed: _loadData,
              tooltip: 'Refresh',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearSemSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: _buildDropdown('Year', _selectedYear, [1, 2, 3, 4],
              (val) => setState(() => _selectedYear = val!))),
          const SizedBox(width: 16),
          Expanded(
              child: _buildDropdown('Semester', _selectedSemester, [1, 2],
                  (val) => setState(() => _selectedSemester = val!))),
        ],
      ),
    );
  }

  Widget _buildDropdown(
      String label, int value, List<int> items, ValueChanged<int?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Text('$label: ',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Expanded(
            child: DropdownButton<int>(
              value: value,
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down,
                  color: AppTheme.adminPrimary),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
              items: items
                  .map((i) => DropdownMenuItem(
                      value: i,
                      child: Text(
                          label == 'Year' ? 'Year $i' : 'Semester $i')))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
