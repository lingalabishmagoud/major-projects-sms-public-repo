import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'class_details_page.dart';
import 'manage_departments_page.dart';

class ManageClassesPage extends ConsumerStatefulWidget {
  const ManageClassesPage({super.key});

  @override
  ConsumerState<ManageClassesPage> createState() => _ManageClassesPageState();
}

class _ManageClassesPageState extends ConsumerState<ManageClassesPage> {
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _branches = [];
  bool _isLoading = true;
  String _searchQuery = '';

  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    _databases = Databases(
      Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId),
    );
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);

    // Fetch branches and classes independently so one failure doesn't block the other
    final results = await Future.wait([
      _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.departmentsCollection,
        queries: [Query.limit(100)],
      ).catchError((_) => null),
      _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.orderAsc(r'$createdAt'), Query.limit(200)],
      ).catchError((_) => null),
    ]);

    if (mounted) {
      setState(() {
        final bRes = results[0];
        final cRes = results[1];
        if (bRes != null) {
          _branches = bRes.documents
              .map((d) => {
                    'id': d.$id,
                    'name': (d.data['code']?.toString().isNotEmpty == true)
                        ? d.data['code']
                        : (d.data['name'] ?? ''),
                  })
              .toList();
        }
        if (cRes != null) {
          _classes = cRes.documents
              .map((d) => {
                    'id': d.$id,
                    'name': d.data['name'] ?? '',
                    'branch': d.data['branch'] ?? 'None',
                    'year': d.data['year'] ?? 1,
                    'semester': d.data['semester'] ?? 1,
                  })
              .toList();
        }
        _isLoading = false;
      });
    }
  }


  Future<void> _createClass() async {
    final nameCtrl = TextEditingController();
    String? selectedBranch;
    int selectedYear = 1;
    int selectedSem = 1;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                    color: AppTheme.adminPrimary.withOpacity(0.4))),
            title: const Text('Add New Class',
                style: TextStyle(color: Colors.white)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: AppTheme.inputDecoration(
                        AppTheme.adminPrimary,
                        hintText: 'e.g., Section A'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Branch',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    dropdownColor: const Color(0xFF1A1A2E),
                    value: selectedBranch,
                    items: _branches
                        .map((b) => DropdownMenuItem(
                            value: b['name'] as String,
                            child: Text(b['name'],
                                style: const TextStyle(color: Colors.white))))
                        .toList(),
                    onChanged: (v) => setDlg(() => selectedBranch = v),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary,
                        hintText: 'Select Branch'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Year',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              dropdownColor: const Color(0xFF1A1A2E),
                              value: selectedYear,
                              items: [1, 2, 3, 4]
                                  .map((y) => DropdownMenuItem(
                                      value: y,
                                      child: Text('Year $y',
                                          style: const TextStyle(
                                              color: Colors.white))))
                                  .toList(),
                              onChanged: (v) =>
                                  setDlg(() => selectedYear = v!),
                              decoration: AppTheme.inputDecoration(
                                  AppTheme.adminPrimary,
                                  hintText: ''),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Semester',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              dropdownColor: const Color(0xFF1A1A2E),
                              value: selectedSem,
                              items: [1, 2]
                                  .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text('Sem $s',
                                          style: const TextStyle(
                                              color: Colors.white))))
                                  .toList(),
                              onChanged: (v) =>
                                  setDlg(() => selectedSem = v!),
                              decoration: AppTheme.inputDecoration(
                                  AppTheme.adminPrimary,
                                  hintText: ''),
                            ),
                          ],
                        ),
                      ),
                    ],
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
              GradientButton(
                text: 'Create',
                onPressed: () {
                  if (nameCtrl.text.isEmpty || selectedBranch == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                        content: Text('Name and Branch required')));
                    return;
                  }
                  Navigator.pop(ctx, {
                    'name': nameCtrl.text.trim(),
                    'branch': selectedBranch,
                    'year': selectedYear,
                    'semester': selectedSem,
                  });
                },
                gradient: AppTheme.adminGradient,
              ),
            ],
          ),
        );
      },
    );

    if (result != null) {
      try {
        await _databases.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: ID.unique(),
          data: result,
        );
        _loadAll();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _editClass(Map<String, dynamic> currentClass) async {
    final nameCtrl = TextEditingController(text: currentClass['name']);
    String? selectedBranch = _branches.any((b) => b['name'] == currentClass['branch']) ? currentClass['branch'] : null;
    int selectedYear = currentClass['year'] ?? 1;
    int selectedSem = currentClass['semester'] ?? 1;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                    color: AppTheme.adminPrimary.withOpacity(0.4))),
            title: const Text('Edit Class',
                style: TextStyle(color: Colors.white)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: AppTheme.inputDecoration(
                        AppTheme.adminPrimary,
                        hintText: 'e.g., Section A'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Branch',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    dropdownColor: const Color(0xFF1A1A2E),
                    value: selectedBranch,
                    items: _branches
                        .map((b) => DropdownMenuItem(
                            value: b['name'] as String,
                            child: Text(b['name'],
                                style: const TextStyle(color: Colors.white))))
                        .toList(),
                    onChanged: (v) => setDlg(() => selectedBranch = v),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary,
                        hintText: 'Select Branch'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Year',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              dropdownColor: const Color(0xFF1A1A2E),
                              value: selectedYear,
                              items: [1, 2, 3, 4]
                                  .map((y) => DropdownMenuItem(
                                      value: y,
                                      child: Text('Year $y',
                                          style: const TextStyle(
                                              color: Colors.white))))
                                  .toList(),
                              onChanged: (v) =>
                                  setDlg(() => selectedYear = v!),
                              decoration: AppTheme.inputDecoration(
                                  AppTheme.adminPrimary,
                                  hintText: ''),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Semester',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              dropdownColor: const Color(0xFF1A1A2E),
                              value: selectedSem,
                              items: [1, 2]
                                  .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text('Sem $s',
                                          style: const TextStyle(
                                              color: Colors.white))))
                                  .toList(),
                              onChanged: (v) =>
                                  setDlg(() => selectedSem = v!),
                              decoration: AppTheme.inputDecoration(
                                  AppTheme.adminPrimary,
                                  hintText: ''),
                            ),
                          ],
                        ),
                      ),
                    ],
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
              GradientButton(
                text: 'Save',
                onPressed: () {
                  if (nameCtrl.text.isEmpty || selectedBranch == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                        content: Text('Name and Branch required')));
                    return;
                  }
                  Navigator.pop(ctx, {
                    'name': nameCtrl.text.trim(),
                    'branch': selectedBranch,
                    'year': selectedYear,
                    'semester': selectedSem,
                  });
                },
                gradient: AppTheme.adminGradient,
              ),
            ],
          ),
        );
      },
    );

    if (result != null) {
      try {
        await _databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: currentClass['id'],
          data: result,
        );
        _loadAll();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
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
            content: Text('Are you sure you want to delete "$className"?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Delete')),
            ],
          );
        });

    if (confirm == true) {
      try {
        await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          documentId: classId,
        );
        _loadAll();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  Future<void> _promoteClassesForm() async {
    String? selectedBranch;
    int fromYear = 1;
    int toYear = 2; // Default next year

    if (_branches.isEmpty) return;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDlg) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Promote Year', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Branch', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF1A1A2E),
                  value: selectedBranch,
                  items: _branches
                      .map((b) => DropdownMenuItem(
                          value: b['name'] as String,
                          child: Text(b['name'],
                              style: const TextStyle(color: Colors.white))))
                      .toList(),
                  onChanged: (v) => setDlg(() => selectedBranch = v),
                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Branch'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('From Year', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            dropdownColor: const Color(0xFF1A1A2E),
                            value: fromYear,
                            items: [1, 2, 3].map((y) => DropdownMenuItem(
                                value: y, child: Text('Year $y', style: const TextStyle(color: Colors.white)))).toList(),
                            onChanged: (v) => setDlg(() {
                              fromYear = v!;
                              toYear = fromYear + 1;
                            }),
                            decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: ''),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('To Year', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            dropdownColor: const Color(0xFF1A1A2E),
                            value: toYear,
                            items: [2, 3, 4].map((y) => DropdownMenuItem(
                                value: y, child: Text('Year $y', style: const TextStyle(color: Colors.white)))).toList(),
                            onChanged: (v) => setDlg(() => toYear = v!),
                            decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: ''),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
              GradientButton(
                text: 'Promote',
                gradient: AppTheme.adminGradient,
                onPressed: () async {
                  if (selectedBranch == null) return;
                  Navigator.pop(ctx, true);
                },
              ),
            ],
          );
        });
      },
    );

    if (result == true && selectedBranch != null) {
      setState(() => _isLoading = true);
      try {
        final toPromote = _classes.where((c) =>
            c['branch'] == selectedBranch && c['year'] == fromYear).toList();
        
        for (var c in toPromote) {
           await _databases.updateDocument(
             databaseId: AppwriteConstants.databaseId,
             collectionId: AppwriteConstants.classesCollection,
             documentId: c['id'],
             data: {'year': toYear, 'semester': 1}, // resets to sem 1 of new year
           );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Classes promoted successfully!')));
        }
        _loadAll();
      } catch(e) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
           setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _classes.where((c) {
      final q = _searchQuery.toLowerCase();
      final text = '${c['name']} ${c['branch']} Yr${c['year']} S${c['semester']}'.toLowerCase();
      return text.contains(q);
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                if (_classes.isNotEmpty) ...[
                   Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 16),
                     child: TextField(
                       style: const TextStyle(color: Colors.white),
                       onChanged: (v) => setState(() => _searchQuery = v),
                       decoration: AppTheme.inputDecoration(
                         AppTheme.adminPrimary,
                         hintText: 'Search by name, branch, year...',
                         prefixIcon: Icons.search,
                       ),
                     ),
                   ),
                   const SizedBox(height: 16),
                ],
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                      : filtered.isEmpty
                          ? const Center(child: Text('No classes found.', style: TextStyle(color: Colors.white54)))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16,0,16,100),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final cl = filtered[index];
                                return GlassContainer(
                                  padding: const EdgeInsets.all(12),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ClassDetailsPage(classId: cl['id'], className: cl['name']),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 24,
                                          backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
                                          child: Text('${cl['year']}', style: const TextStyle(color: AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 18)),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(cl['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(Icons.account_tree, size: 12, color: Colors.white.withOpacity(0.5)),
                                                  const SizedBox(width: 4),
                                                  Text('${cl['branch']} · Year ${cl['year']} · Sem ${cl['semester']}', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, color: AppTheme.adminPrimary),
                                            onPressed: () => _editClass(cl),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createClass,
        backgroundColor: AppTheme.adminPrimary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Class', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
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
              Text('Classes', style: AppTheme.titleLarge),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_upward, color: Colors.white70),
                tooltip: 'Promote Year',
                onPressed: _promoteClassesForm,
              ),
              IconButton(
                icon: const Icon(Icons.account_tree_outlined, color: Colors.white70),
                tooltip: 'Manage Departments',
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageDepartmentsPage()));
                  _loadAll(); // reload branches/departments
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
