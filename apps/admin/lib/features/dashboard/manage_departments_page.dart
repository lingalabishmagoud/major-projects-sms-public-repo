import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'department_curriculum_page.dart';

class ManageDepartmentsPage extends ConsumerStatefulWidget {
  const ManageDepartmentsPage({super.key});

  @override
  ConsumerState<ManageDepartmentsPage> createState() =>
      _ManageDepartmentsPageState();
}

class _ManageDepartmentsPageState
    extends ConsumerState<ManageDepartmentsPage> {
  List<Map<String, dynamic>> _departments = [];
  List<Map<String, dynamic>> _teachers = [];
  bool _isLoading = true;

  Databases get _db => Databases(Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId));

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    await Future.wait([_loadDepartments(), _loadTeachers()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadDepartments() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.departmentsCollection,
        queries: [Query.orderAsc('name'), Query.limit(200)],
      );
      if (mounted) {
        _departments = res.documents
            .map((d) => {
                  'id': d.$id,
                  'name': d.data['name'] ?? '',
                  'code': d.data['code'] ?? '',
                  'hod_id': d.data['hod_id'] ?? '',
                  'hod_name': d.data['hod_name'] ?? '',
                  'asst_hod_id': d.data['asst_hod_id'] ?? '',
                  'asst_hod_name': d.data['asst_hod_name'] ?? '',
                  'description': d.data['description'] ?? '',
                })
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _loadTeachers() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'teacher'), Query.limit(500)],
      );
      if (mounted) {
        _teachers = res.documents
            .map((d) => {
                  'id': d.$id,
                  'name': d.data['full_name'] ?? 'Unknown',
                  'branch': d.data['branch'] ?? '',
                  'department': d.data['department'] ?? '',
                })
            .toList();
      }
    } catch (_) {}
  }

  // ── Dialog helper InputDecoration with visible white text ─────────────────
  InputDecoration _dlgInput(String hint) => InputDecoration(
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white24)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white24)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: AppTheme.adminPrimary, width: 2)),
      );

  // ─── CREATE DEPARTMENT ─────────────────────────────────────────────────────
  Future<void> _createDepartment() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? hodId;
    String? asstHodId;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side:
                BorderSide(color: AppTheme.adminPrimary.withOpacity(0.5)),
          ),
          title: const Text('Create Department',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _dlgInput('Department Name (e.g., Computer Science)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.characters,
                  decoration: _dlgInput('Code (e.g., CSE, ECE)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 2,
                  decoration: _dlgInput('Description (optional)'),
                ),
                const SizedBox(height: 16),
                const Text('Head of Department (HOD)',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF16213E),
                  value: hodId,
                  style: const TextStyle(color: Colors.white),
                  hint: const Text('Select HOD (optional)',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  items: _teachers
                      .map((t) => DropdownMenuItem(
                          value: t['id'] as String,
                          child: Text(t['name'],
                              style: const TextStyle(color: Colors.white))))
                      .toList(),
                  onChanged: (v) => setDlg(() => hodId = v),
                  decoration: _dlgInput(''),
                ),
                const SizedBox(height: 12),
                const Text('Assistant HOD',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF16213E),
                  value: asstHodId,
                  style: const TextStyle(color: Colors.white),
                  hint: const Text('Select Assistant HOD (optional)',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  items: _teachers
                      .map((t) => DropdownMenuItem(
                          value: t['id'] as String,
                          child: Text(t['name'],
                              style: const TextStyle(color: Colors.white))))
                      .toList(),
                  onChanged: (v) => setDlg(() => asstHodId = v),
                  decoration: _dlgInput(''),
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
              gradient: AppTheme.adminGradient,
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    codeCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                      content: Text('Name and Code are required')));
                  return;
                }
                Navigator.pop(ctx, true);
              },
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        final hodName = hodId != null
            ? (_teachers.where((t) => t['id'] == hodId).isNotEmpty
                ? _teachers.firstWhere((t) => t['id'] == hodId)['name']
                : '')
            : '';
        final asstHodName = asstHodId != null
            ? (_teachers.where((t) => t['id'] == asstHodId).isNotEmpty
                ? _teachers.firstWhere((t) => t['id'] == asstHodId)['name']
                : '')
            : '';
        await _db.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          documentId: ID.unique(),
          data: {
            'name': nameCtrl.text.trim(),
            'code': codeCtrl.text.trim().toUpperCase(),
            'description': descCtrl.text.trim(),
            'hod_id': hodId ?? '',
            'hod_name': hodName,
            'asst_hod_id': asstHodId ?? '',
            'asst_hod_name': asstHodName,
          },
        );
        await _loadAll();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Department created!'),
              backgroundColor: Colors.green));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  // ─── EDIT DEPARTMENT ───────────────────────────────────────────────────────
  Future<void> _editDepartment(Map<String, dynamic> dept) async {
    final nameCtrl = TextEditingController(text: dept['name']);
    final codeCtrl = TextEditingController(text: dept['code']);
    final descCtrl = TextEditingController(text: dept['description']);
    String? hodId =
        dept['hod_id'].toString().isEmpty ? null : dept['hod_id'];
    String? asstHodId =
        dept['asst_hod_id'].toString().isEmpty ? null : dept['asst_hod_id'];

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side:
                BorderSide(color: AppTheme.adminPrimary.withOpacity(0.5)),
          ),
          title: Text('Edit: ${dept['code']}',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _dlgInput('Department Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.characters,
                  decoration: _dlgInput('Department Code'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 2,
                  decoration: _dlgInput('Description'),
                ),
                const SizedBox(height: 16),
                const Text('Head of Department (HOD)',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF16213E),
                  value: hodId,
                  style: const TextStyle(color: Colors.white),
                  hint: const Text('Select HOD',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  items: [
                    const DropdownMenuItem(
                        value: null,
                        child: Text('None',
                            style: TextStyle(color: Colors.white54))),
                    ..._teachers.map((t) => DropdownMenuItem(
                        value: t['id'] as String,
                        child: Text(t['name'],
                            style: const TextStyle(color: Colors.white)))),
                  ],
                  onChanged: (v) => setDlg(() => hodId = v),
                  decoration: _dlgInput(''),
                ),
                const SizedBox(height: 12),
                const Text('Assistant HOD',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF16213E),
                  value: asstHodId,
                  style: const TextStyle(color: Colors.white),
                  hint: const Text('Select Asst. HOD',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  items: [
                    const DropdownMenuItem(
                        value: null,
                        child: Text('None',
                            style: TextStyle(color: Colors.white54))),
                    ..._teachers.map((t) => DropdownMenuItem(
                        value: t['id'] as String,
                        child: Text(t['name'],
                            style: const TextStyle(color: Colors.white)))),
                  ],
                  onChanged: (v) => setDlg(() => asstHodId = v),
                  decoration: _dlgInput(''),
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
              gradient: AppTheme.adminGradient,
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    codeCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                      content: Text('Name and Code are required')));
                  return;
                }
                Navigator.pop(ctx, true);
              },
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        final hodName = hodId != null
            ? (_teachers.where((t) => t['id'] == hodId).isNotEmpty
                ? _teachers.firstWhere((t) => t['id'] == hodId)['name']
                : '')
            : '';
        final asstHodName = asstHodId != null
            ? (_teachers.where((t) => t['id'] == asstHodId).isNotEmpty
                ? _teachers.firstWhere((t) => t['id'] == asstHodId)['name']
                : '')
            : '';
        await _db.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          documentId: dept['id'],
          data: {
            'name': nameCtrl.text.trim(),
            'code': codeCtrl.text.trim().toUpperCase(),
            'description': descCtrl.text.trim(),
            'hod_id': hodId ?? '',
            'hod_name': hodName,
            'asst_hod_id': asstHodId ?? '',
            'asst_hod_name': asstHodName,
          },
        );
        await _loadAll();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Department updated!'),
              backgroundColor: Colors.green));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  // ─── DELETE DEPARTMENT ─────────────────────────────────────────────────────
  Future<void> _deleteDepartment(Map<String, dynamic> dept) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Department?',
            style: TextStyle(color: Colors.white)),
        content: Text(
            'Are you sure you want to delete "${dept['name']}" (${dept['code']})? This cannot be undone.',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _db.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          documentId: dept['id'],
        );
        await _loadAll();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Department deleted.'),
              backgroundColor: Colors.orange));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  // ─── OPEN DEPARTMENT DETAILS ───────────────────────────────────────────────
  void _openDeptDetails(Map<String, dynamic> dept) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DepartmentDetailPage(dept: dept, db: _db),
      ),
    ).then((_) => _loadAll());
  }

  // ─── SWAP DIALOG ───────────────────────────────────────────────────────────
  Future<void> _openSwapDialog() async {
    // We support two swap types: Teacher ↔ Teacher, Student ↔ Student
    final type = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('What do you want to swap?',
            style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(
                  backgroundColor: Colors.purpleAccent,
                  child: Icon(Icons.swap_horiz, color: Colors.white)),
              title: const Text('Swap Teachers',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text('Between departments (HOD/Asst.HOD roles)',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () => Navigator.pop(ctx, 'teacher'),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const CircleAvatar(
                  backgroundColor: Colors.tealAccent,
                  child: Icon(Icons.swap_vert, color: Colors.black)),
              title: const Text('Move / Swap Students',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                  'Move a student to a different class or department',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () => Navigator.pop(ctx, 'student'),
            ),
          ],
        ),
      ),
    );

    if (type == 'teacher') {
      await _openSwapTeachersDialog();
    } else if (type == 'student') {
      await _openMoveStudentDialog();
    }
  }

  // ─── SWAP TEACHERS ─────────────────────────────────────────────────────────
  Future<void> _openSwapTeachersDialog() async {
    if (_departments.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Need at least 2 departments to swap.')));
      return;
    }
    String? deptAId;
    String? teacherAId;
    String? deptBId;
    String? teacherBId;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) {
        final deptAData = deptAId != null
            ? _departments.firstWhere((d) => d['id'] == deptAId,
                orElse: () => {})
            : <String, dynamic>{};
        final deptBData = deptBId != null
            ? _departments.firstWhere((d) => d['id'] == deptBId,
                orElse: () => {})
            : <String, dynamic>{};

        List<Map<String, dynamic>> _roleOptions(Map<String, dynamic> deptData) {
          final opts = <Map<String, dynamic>>[];
          if (deptData.isNotEmpty) {
            if ((deptData['hod_id'] ?? '').isNotEmpty)
              opts.add({
                'id': deptData['hod_id'],
                'name': '${deptData['hod_name']} (HOD)'
              });
            if ((deptData['asst_hod_id'] ?? '').isNotEmpty)
              opts.add({
                'id': deptData['asst_hod_id'],
                'name': '${deptData['asst_hod_name']} (Asst. HOD)'
              });
          }
          return opts;
        }

        final deptAOptions = _roleOptions(deptAData);
        final deptBOptions = _roleOptions(deptBData);

        return AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.orangeAccent.withOpacity(0.4)),
          ),
          title: Row(children: [
            const Icon(Icons.swap_horiz, color: Colors.orangeAccent),
            const SizedBox(width: 8),
            const Text('Swap Teachers',
                style: TextStyle(color: Colors.white)),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _swapSection(
                label: 'Department A',
                color: Colors.blueAccent,
                deptValue: deptAId,
                deptItems: _departments,
                onDeptChanged: (v) => setDlg(() {
                  deptAId = v;
                  teacherAId = null;
                }),
                teacherValue: teacherAId,
                teacherItems: deptAOptions,
                onTeacherChanged: (v) => setDlg(() => teacherAId = v),
              ),
              const SizedBox(height: 12),
              const Center(
                  child: Icon(Icons.swap_vert,
                      color: Colors.orangeAccent, size: 32)),
              const SizedBox(height: 12),
              _swapSection(
                label: 'Department B',
                color: Colors.purpleAccent,
                deptValue: deptBId,
                deptItems:
                    _departments.where((d) => d['id'] != deptAId).toList(),
                onDeptChanged: (v) => setDlg(() {
                  deptBId = v;
                  teacherBId = null;
                }),
                teacherValue: teacherBId,
                teacherItems: deptBOptions,
                onTeacherChanged: (v) => setDlg(() => teacherBId = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white54))),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orangeAccent,
                  foregroundColor: Colors.black),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Swap',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed:
                  teacherAId != null && teacherBId != null
                      ? () => Navigator.pop(ctx, true)
                      : null,
            ),
          ],
        );
      }),
    );

    if (result == true &&
        deptAId != null &&
        deptBId != null &&
        teacherAId != null &&
        teacherBId != null) {
      await _performTeacherSwap(
          deptAId: deptAId!,
          deptBId: deptBId!,
          teacherAId: teacherAId!,
          teacherBId: teacherBId!);
    }
  }

  Widget _swapSection({
    required String label,
    required Color color,
    required String? deptValue,
    required List<Map<String, dynamic>> deptItems,
    required ValueChanged<String?> onDeptChanged,
    required String? teacherValue,
    required List<Map<String, dynamic>> teacherItems,
    required ValueChanged<String?> onTeacherChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            dropdownColor: const Color(0xFF16213E),
            value: deptValue,
            style: const TextStyle(color: Colors.white),
            hint: Text('Select Department',
                style: TextStyle(color: Colors.white38, fontSize: 13)),
            items: deptItems
                .map((d) => DropdownMenuItem(
                    value: d['id'] as String,
                    child: Text('${d['code']} — ${d['name']}',
                        style: const TextStyle(color: Colors.white))))
                .toList(),
            onChanged: onDeptChanged,
            decoration: _dlgInput(''),
          ),
          if (deptValue != null) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              dropdownColor: const Color(0xFF16213E),
              value: teacherValue,
              style: const TextStyle(color: Colors.white),
              hint: Text(
                  teacherItems.isEmpty
                      ? 'No HOD/Asst.HOD assigned'
                      : 'Select Teacher',
                  style: const TextStyle(color: Colors.white38, fontSize: 13)),
              items: teacherItems
                  .map((t) => DropdownMenuItem(
                      value: t['id'] as String,
                      child: Text(t['name'],
                          style: const TextStyle(color: Colors.white))))
                  .toList(),
              onChanged: teacherItems.isEmpty ? null : onTeacherChanged,
              decoration: _dlgInput(''),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _performTeacherSwap({
    required String deptAId,
    required String deptBId,
    required String teacherAId,
    required String teacherBId,
  }) async {
    setState(() => _isLoading = true);
    try {
      final deptA = _departments.firstWhere((d) => d['id'] == deptAId,
          orElse: () => {});
      final deptB = _departments.firstWhere((d) => d['id'] == deptBId,
          orElse: () => {});
      final tAName = _teachers.where((t) => t['id'] == teacherAId).isNotEmpty
          ? _teachers.firstWhere((t) => t['id'] == teacherAId)['name']
          : '';
      final tBName = _teachers.where((t) => t['id'] == teacherBId).isNotEmpty
          ? _teachers.firstWhere((t) => t['id'] == teacherBId)['name']
          : '';

      Map<String, dynamic> updA = {};
      Map<String, dynamic> updB = {};

      if (deptA['hod_id'] == teacherAId) {
        updA['hod_id'] = teacherBId;
        updA['hod_name'] = tBName;
      } else if (deptA['asst_hod_id'] == teacherAId) {
        updA['asst_hod_id'] = teacherBId;
        updA['asst_hod_name'] = tBName;
      }

      if (deptB['hod_id'] == teacherBId) {
        updB['hod_id'] = teacherAId;
        updB['hod_name'] = tAName;
      } else if (deptB['asst_hod_id'] == teacherBId) {
        updB['asst_hod_id'] = teacherAId;
        updB['asst_hod_name'] = tAName;
      }

      if (updA.isNotEmpty) {
        await _db.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          documentId: deptAId,
          data: updA,
        );
      }
      if (updB.isNotEmpty) {
        await _db.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.departmentsCollection,
          documentId: deptBId,
          data: updB,
        );
      }
      await _loadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Teachers swapped successfully!'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Swap failed: $e'),
                backgroundColor: Colors.red));
      }
    }
  }

  // ─── MOVE / SWAP STUDENTS ──────────────────────────────────────────────────
  Future<void> _openMoveStudentDialog() async {
    List<Map<String, dynamic>> allStudents = [];
    List<Map<String, dynamic>> allClasses = [];
    setState(() => _isLoading = true);
    try {
      final sRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('role', 'student'),
          Query.equal('is_active', true),
          Query.limit(500)
        ],
      );
      final cRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(200)],
      );
      allStudents = sRes.documents
          .map((d) => {
                'id': d.$id,
                'name': d.data['full_name'] ?? 'Unknown',
                'branch': d.data['branch'] ?? '',
                'class_id': d.data['class_id'] ?? '',
                'year': d.data['year'] ?? '',
              })
          .toList();
      allClasses = cRes.documents
          .map((d) => {
                'id': d.$id,
                'name': d.data['name'] ?? '',
                'branch': d.data['branch'] ?? '',
                'year': d.data['year'] ?? '',
              })
          .toList();
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);

    if (!mounted) return;

    String? selectedStudentId;
    String? newBranch;
    String? newClassId;

    final branches = _departments.map((d) => d['code'] as String).toList();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) {
        final filteredClasses = newBranch != null
            ? allClasses.where((c) => c['branch'] == newBranch).toList()
            : allClasses;

        final selectedStudent = selectedStudentId != null
            ? allStudents
                .firstWhere((s) => s['id'] == selectedStudentId,
                    orElse: () => {})
            : <String, dynamic>{};

        return AlertDialog(
          backgroundColor: const Color(0xFF16213E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.tealAccent.withOpacity(0.4)),
          ),
          title: Row(children: [
            const Icon(Icons.swap_vert, color: Colors.tealAccent),
            const SizedBox(width: 8),
            const Text('Move Student',
                style: TextStyle(color: Colors.white)),
          ]),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Student',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF16213E),
                  value: selectedStudentId,
                  style: const TextStyle(color: Colors.white),
                  isExpanded: true,
                  hint: const Text('Pick a student',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  items: allStudents
                      .map((s) => DropdownMenuItem(
                          value: s['id'] as String,
                          child: Text(
                              '${s['name']} (${s['branch']})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white))))
                      .toList(),
                  onChanged: (v) => setDlg(() {
                    selectedStudentId = v;
                    newBranch = null;
                    newClassId = null;
                  }),
                  decoration: _dlgInput(''),
                ),
                if (selectedStudent.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current: ${selectedStudent['branch']} branch',
                            style: const TextStyle(
                                color: Colors.tealAccent, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(
                            'Class ID: ${selectedStudent['class_id'].isEmpty ? 'None' : selectedStudent['class_id']}',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Move to Department (Branch)',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    dropdownColor: const Color(0xFF16213E),
                    value: newBranch,
                    style: const TextStyle(color: Colors.white),
                    hint: const Text('Select new department',
                        style: TextStyle(color: Colors.white38, fontSize: 13)),
                    items: branches
                        .map((b) => DropdownMenuItem(
                            value: b,
                            child: Text(b,
                                style: const TextStyle(color: Colors.white))))
                        .toList(),
                    onChanged: (v) => setDlg(() {
                      newBranch = v;
                      newClassId = null;
                    }),
                    decoration: _dlgInput(''),
                  ),
                  if (newBranch != null) ...[
                    const SizedBox(height: 12),
                    const Text('Move to Class (optional)',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      dropdownColor: const Color(0xFF16213E),
                      value: newClassId,
                      style: const TextStyle(color: Colors.white),
                      hint: Text(
                          filteredClasses.isEmpty
                              ? 'No classes found in $newBranch'
                              : 'Select class',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 13)),
                      items: filteredClasses
                          .map((c) => DropdownMenuItem(
                              value: c['id'] as String,
                              child: Text(
                                  '${c['name']} (Yr ${c['year']})',
                                  style: const TextStyle(color: Colors.white))))
                          .toList(),
                      onChanged:
                          filteredClasses.isEmpty ? null : (v) => setDlg(() => newClassId = v),
                      decoration: _dlgInput(''),
                    ),
                  ],
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white54))),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
                  foregroundColor: Colors.black),
              icon: const Icon(Icons.check),
              label: const Text('Move',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: selectedStudentId != null && newBranch != null
                  ? () => Navigator.pop(ctx)
                  : null,
            ),
          ],
        );
      }),
    );

    if (selectedStudentId != null && newBranch != null) {
      await _performStudentMove(
          studentId: selectedStudentId!,
          newBranch: newBranch!,
          newClassId: newClassId);
    }
  }

  Future<void> _performStudentMove({
    required String studentId,
    required String newBranch,
    String? newClassId,
  }) async {
    setState(() => _isLoading = true);
    try {
      final data = <String, dynamic>{'branch': newBranch};
      if (newClassId != null) data['class_id'] = newClassId;

      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: studentId,
        data: data,
      );
      await _loadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Student moved to $newBranch${newClassId != null ? ' & new class' : ''}!'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  // ─── BUILD ─────────────────────────────────────────────────────────────────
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
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.adminPrimary))
                      : _departments.isEmpty
                          ? _buildEmpty()
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 8, 16, 120),
                              itemCount: _departments.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildDeptCard(_departments[index]),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'swap',
            onPressed: _openSwapDialog,
            backgroundColor: Colors.orangeAccent,
            tooltip: 'Swap / Move',
            child: const Icon(Icons.swap_horiz, color: Colors.black),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'add',
            onPressed: _createDepartment,
            backgroundColor: AppTheme.adminPrimary,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Add Department',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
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
          Text('Departments', style: AppTheme.titleLarge),
          const Spacer(),
          Text('${_departments.length}',
              style: const TextStyle(
                  color: AppTheme.adminPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
          const SizedBox(width: 4),
          const Text('depts',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.account_balance,
              size: 64, color: AppTheme.adminPrimary.withOpacity(0.4)),
          const SizedBox(height: 16),
          const Text('No departments yet.',
              style: TextStyle(color: Colors.white54, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Tap "Add Department" to get started.',
              style: TextStyle(color: Colors.white38, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildDeptCard(Map<String, dynamic> dept) {
    final hasHod = (dept['hod_name'] ?? '').toString().isNotEmpty;
    final hasAsstHod = (dept['asst_hod_name'] ?? '').toString().isNotEmpty;

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _openDeptDetails(dept),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: AppTheme.adminGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(dept['code'],
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dept['name'],
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      if ((dept['description'] ?? '').toString().isNotEmpty)
                        Text(dept['description'],
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.menu_book,
                      color: Colors.greenAccent, size: 20),
                  tooltip: 'Curriculum',
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DepartmentCurriculumPage(dept: dept, db: _db),
                    ));
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.edit,
                      color: AppTheme.adminPrimary, size: 20),
                  onPressed: () => _editDepartment(dept),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.redAccent, size: 20),
                  onPressed: () => _deleteDepartment(dept),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(color: Colors.white10),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                    child: _roleBadge('HOD',
                        hasHod ? dept['hod_name'] : 'Not Assigned',
                        Icons.person_pin,
                        hasHod ? Colors.tealAccent : Colors.white24)),
                const SizedBox(width: 10),
                Expanded(
                    child: _roleBadge(
                        'Asst. HOD',
                        hasAsstHod ? dept['asst_hod_name'] : 'Not Assigned',
                        Icons.person_outline,
                        hasAsstHod ? Colors.purpleAccent : Colors.white24)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.arrow_forward_ios,
                    size: 11, color: Colors.white38),
                const SizedBox(width: 4),
                Text('Tap to view members',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleBadge(String label, String name, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.bold)),
                Text(name,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── DEPARTMENT DETAIL PAGE ────────────────────────────────────────────────────
class _DepartmentDetailPage extends StatefulWidget {
  final Map<String, dynamic> dept;
  final Databases db;
  const _DepartmentDetailPage({required this.dept, required this.db});

  @override
  State<_DepartmentDetailPage> createState() => _DepartmentDetailPageState();
}

class _DepartmentDetailPageState extends State<_DepartmentDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _teachers = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMembers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoading = true);
    final code = widget.dept['code'] as String;
    try {
      final results = await Future.wait([
        widget.db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
            queries: [
            Query.equal('role', 'student'),
            Query.equal('branch', code),
            Query.equal('is_active', true),
            Query.limit(500)
          ],
        ),
        widget.db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [
            Query.equal('role', 'teacher'),
            Query.limit(500)
          ],
        ),
      ]);

      if (mounted) {
        setState(() {
          _students = results[0].documents.map((d) => {
            'id': d.$id,
            'name': d.data['full_name'] ?? 'Unknown',
            'roll': d.data['roll_number'] ?? '',
            'year': d.data['year'] ?? '',
            'class_id': d.data['class_id'] ?? '',
            'branch': d.data['branch'] ?? '',
          }).toList();

          // Teachers: those whose profile has the matching department OR those assigned as HOD/AHOD
          final hodId = widget.dept['hod_id'] ?? '';
          final aHodId = widget.dept['asst_hod_id'] ?? '';
          _teachers = results[1].documents
              .where((d) =>
                  d.data['department'] == code ||
                  d.data['department'] == widget.dept['name'] ||
                  d.$id == hodId ||
                  d.$id == aHodId)
              .map((d) {
            String role = 'Faculty';
            if (d.$id == hodId) role = 'HOD';
            if (d.$id == aHodId) role = 'Asst. HOD';
            return {
              'id': d.$id,
              'name': d.data['full_name'] ?? 'Unknown',
              'email': d.data['email'] ?? '',
              'role': role,
            };
          }).toList();

          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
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
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          padding: const EdgeInsets.all(10),
                          borderRadius: BorderRadius.circular(12),
                          child: const Icon(Icons.arrow_back,
                              color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.dept['name'],
                              style: AppTheme.titleLarge),
                          Text(widget.dept['code'],
                              style: TextStyle(
                                  color: AppTheme.adminPrimary,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: AppTheme.adminPrimary,
                  unselectedLabelColor: Colors.white54,
                  indicatorColor: AppTheme.adminPrimary,
                  tabs: [
                    Tab(
                      icon: const Icon(Icons.school),
                      text: 'Students (${_students.length})',
                    ),
                    Tab(
                      icon: const Icon(Icons.person),
                      text: 'Teachers (${_teachers.length})',
                    ),
                  ],
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.adminPrimary))
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildStudentsTab(),
                            _buildTeachersList(),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentsTab() {
    final filteredStudents = _students.where((s) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final n = s['name'].toString().toLowerCase();
      final r = s['roll'].toString().toLowerCase();
      return n.contains(q) || r.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withOpacity(0.08),
              hintText: 'Search by student name or roll number...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54),
                      onPressed: () {
                        setState(() => _searchQuery = '');
                        _searchController.clear();
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: filteredStudents.isEmpty
              ? const Center(child: Text('No matching students found.', style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredStudents.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final s = filteredStudents[index];
        return GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
                child: Text(
                  '${s['year'] != '' ? 'Y${s['year']}' : '?'}',
                  style: const TextStyle(
                      color: AppTheme.adminPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s['name'],
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                    Text('Roll: ${s['roll']}',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.adminPrimary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(s['branch'],
                    style: const TextStyle(
                        color: AppTheme.adminPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
                ),
        ),
      ],
    );
  }

  Widget _buildTeachersList() {
    if (_teachers.isEmpty) {
      return const Center(
          child: Text('No teachers assigned to this department.',
              style: TextStyle(color: Colors.white54)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _teachers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final t = _teachers[index];
        final isHod = t['role'] == 'HOD';
        final isAsstHod = t['role'] == 'Asst. HOD';
        final roleColor = isHod
            ? Colors.tealAccent
            : isAsstHod
                ? Colors.purpleAccent
                : Colors.white54;

        return GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: roleColor.withOpacity(0.15),
                child: Icon(
                    isHod
                        ? Icons.person_pin
                        : isAsstHod
                            ? Icons.person_outline
                            : Icons.person,
                    color: roleColor,
                    size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t['name'],
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                    Text(t['email'],
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: roleColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: roleColor.withOpacity(0.4)),
                ),
                child: Text(t['role'],
                    style: TextStyle(
                        color: roleColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }
}
