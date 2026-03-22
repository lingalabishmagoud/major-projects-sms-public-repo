import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class ClassDetailsPage extends StatefulWidget {
  final String classId;
  final String className;

  const ClassDetailsPage({super.key, required this.classId, required this.className});

  @override
  State<ClassDetailsPage> createState() => _ClassDetailsPageState();
}

class _ClassDetailsPageState extends State<ClassDetailsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  List<Map<String, dynamic>> _enrolledStudents = [];
  bool _isLoadingStudents = true;

  List<Map<String, dynamic>> _assignedSubjects = [];
  bool _isLoadingSubjects = true;

  // Schedule Logic
  bool _isLoadingSchedule = true;
  List<Map<String, dynamic>> _scheduleData = [];
  RealtimeSubscription? _scheduleSub;
  List<Map<String, dynamic>> _allTeachers = [];

  final List<String> _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  final List<String> _dayLabels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

  late final Client _client;
  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(_client);
    _tabController = TabController(length: 3, vsync: this);
    _loadEnrolledStudents();
    _fetchClassDetails();
    _loadSchedule();
    _setupScheduleSubscription();
  }

  void _setupScheduleSubscription() {
    final realtime = Realtime(_client);
    _scheduleSub = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.classSchedulesCollection}.documents',
    ]);
    _scheduleSub?.stream.listen((event) {
      if (mounted) _loadSchedule();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scheduleSub?.close();
    super.dispose();
  }

  // --- STudents ---
  Map<String, dynamic>? _classDetails;
  
  Future<void> _fetchClassDetails() async {
    try {
      final doc = await _databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        documentId: widget.classId,
      );
      if (mounted) {
        setState(() => _classDetails = doc.data);
        _loadAssignedSubjects();
      }
    } catch (_) {
      if (mounted) _loadAssignedSubjects();
    }
  }

  Future<void> _loadEnrolledStudents() async {
    setState(() => _isLoadingStudents = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'student'), Query.equal('is_active', true), Query.equal('class_id', widget.classId), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _enrolledStudents = response.documents.map((d) => {'id': d.$id, 'name': d.data['full_name'] ?? 'Unknown', 'email': d.data['email'] ?? ''}).toList();
          _isLoadingStudents = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStudents = false);
    }
  }

  Future<void> _removeStudentFromClass(String profileId) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, documentId: profileId, data: {'class_id': ''},
      );
      if (mounted) _loadEnrolledStudents();
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _openAddStudentModal() async {
    List<Map<String, dynamic>> allStudents = [];
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('role', 'student'),
          Query.equal('is_active', true),   // Only approved students
          Query.limit(500),
        ],
      );
      allStudents = response.documents.where((d) => d.data['class_id'] != widget.classId).map((d) => {'id': d.$id, 'name': d.data['full_name'] ?? 'Unknown', 'class_id': d.data['class_id']}).toList();
    } catch (e) { return; }

    if (!mounted) return;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7, minChildSize: 0.5, maxChildSize: 0.9, expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                const Padding(padding: EdgeInsets.all(16), child: Text('Add Student to Class', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                if (allStudents.isEmpty) const Expanded(child: Center(child: Text('No other students available.')))
                else Expanded(
                  child: ListView.builder(
                    controller: scrollController, itemCount: allStudents.length,
                    itemBuilder: (context, index) {
                      final st = allStudents[index];
                      final hasOtherClass = st['class_id'] != null && st['class_id'].toString().isNotEmpty;
                      return ListTile(
                        title: Text(st['name']),
                        subtitle: hasOtherClass ? const Text('Currently in another class', style: TextStyle(color: Colors.orange)) : const Text('No class assigned', style: TextStyle(color: Colors.green)),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
                          child: const Text('Add'),
                          onPressed: () async {
                            Navigator.pop(context);
                            try {
                              // 1. Assign student to the class
                              await _databases.updateDocument(
                                databaseId: AppwriteConstants.databaseId,
                                collectionId: AppwriteConstants.profilesCollection,
                                documentId: st['id'],
                                data: {'class_id': widget.classId},
                              );

                              // 2. Auto-add to all existing group chats for this class
                              try {
                                final groupChats = await _databases.listDocuments(
                                  databaseId: AppwriteConstants.databaseId,
                                  collectionId: AppwriteConstants.conversationsCollection,
                                  queries: [
                                    Query.equal('type', 'group'),
                                    Query.equal('class_id', widget.classId),
                                    Query.limit(20),
                                  ],
                                );
                                for (final grp in groupChats.documents) {
                                  try {
                                    await _databases.createDocument(
                                      databaseId: AppwriteConstants.databaseId,
                                      collectionId: AppwriteConstants.conversationMembersCollection,
                                      documentId: ID.unique(),
                                      data: {
                                        'conversation_id': grp.$id,
                                        'user_id': st['id'],
                                        'role': 'member',
                                        'user_name': st['name'],
                                      },
                                    );
                                  } catch (_) {} // ignore if already a member
                                }
                              } catch (_) {}

                              if (mounted) _loadEnrolledStudents();
                            } catch (e) {}
                          },
                        ),
                      );
                    },
                  ),
                )
              ],
            );
          },
        );
      }
    );
  }

  // --- SUBJECTS LOGIC ---
  Future<void> _loadAssignedSubjects() async {
    setState(() => _isLoadingSubjects = true);
    await _loadAllTeachers();
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('class_id', widget.classId), Query.limit(200)],
      );
      _processSubjects(response.documents);
    } catch (e) {
      if (mounted) setState(() => _isLoadingSubjects = false);
    }
  }

  Future<void> _processSubjects(List<dynamic> documents) async {
    List<Map<String, dynamic>> temp = [];
    for (var doc in documents) {
      final subId = doc.data['subject_id'];
      final teacherId = doc.data['teacher_id'];
      String subName = 'Unknown';
      String subCode = '';
      try {
        final subDoc = await _databases.getDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.subjectsCollection, documentId: subId);
        subName = subDoc.data['name'] ?? 'Unknown';
        subCode = subDoc.data['code'] ?? '';
      } catch (_) {}

      String tName = 'Not Assigned';
      if (teacherId != null && teacherId != '') {
        final tMatch = _allTeachers.where((t) => t['id'] == teacherId);
        if (tMatch.isNotEmpty) tName = tMatch.first['name'];
      }

      temp.add({
        'class_subject_id': doc.$id, 
        'subject_id': subId, 
        'name': subName, 
        'code': subCode, 
        'teacher_id': teacherId ?? '',
        'teacher_name': tName
      });
    }
    if (mounted) setState(() { _assignedSubjects = temp; _isLoadingSubjects = false; });
  }

  Future<void> _openEditSubjectModal(Map<String, dynamic> subject) async {
    final nameController = TextEditingController(text: subject['name']);
    final codeController = TextEditingController(text: subject['code']);
    String? selectedTeacherId = subject['teacher_id'] == '' ? null : subject['teacher_id'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Edit Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Subject Name'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: codeController,
                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Subject Code'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedTeacherId,
                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary),
                  items: _allTeachers.map((t) => DropdownMenuItem(value: t['id'].toString(), child: Text(t['name']))).toList(),
                  onChanged: (v) => setStateDialog(() => selectedTeacherId = v),
                  hint: const Text('Select a teacher'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              child: const Text('Save'),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  // Update global subject
                  await _databases.updateDocument(
                    databaseId: AppwriteConstants.databaseId,
                    collectionId: AppwriteConstants.subjectsCollection,
                    documentId: subject['subject_id'],
                    data: {
                      'name': nameController.text.trim(),
                      'code': codeController.text.trim(),
                    },
                  );
                  // Update class mapping
                  await _databases.updateDocument(
                    databaseId: AppwriteConstants.databaseId,
                    collectionId: AppwriteConstants.classSubjectsCollection,
                    documentId: subject['class_subject_id'],
                    data: {
                      'teacher_id': selectedTeacherId ?? '',
                    },
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Subject updated successfully!'), backgroundColor: Colors.green));
                    _loadAssignedSubjects();
                  }
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeSubjectFromClass(String mappingId, String subjectName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Subject'),
        content: Text('Are you sure you want to remove "$subjectName" from this class?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _databases.deleteDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSubjectsCollection, documentId: mappingId);
        if (mounted) _loadAssignedSubjects();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to remove: $e')));
      }
    }
  }

  Future<void> _loadAllTeachers() async {
    if (_allTeachers.isNotEmpty) return;
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.teachersCollection, queries: [Query.limit(500)],
      );
      for (var doc in res.documents) {
        _allTeachers.add({'id': doc.$id, 'name': doc.data['full_name'] ?? 'Unknown'});
      }
    } catch (_) {}
  }

  Future<void> _openAddSubjectModal() async {
    await _loadAllTeachers();

    // Get class year, semester, branch
    final branch = _classDetails?['branch'] ?? '';
    final year = _classDetails?['year'];
    final semester = _classDetails?['semester'];

    if (branch.isEmpty || year == null || semester == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Class must have a Branch, Year and Semester assigned first.'),
          backgroundColor: Colors.orange,
        ));
      }
      return;
    }

    // Step 1: Fetch department curriculum for this branch/year/semester
    List<Map<String, dynamic>> deptMappedSubjects = [];
    try {
      final deptRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.departmentSubjectsCollection,
        queries: [
          Query.equal('branch', branch),
          Query.equal('year', year),
          Query.equal('semester', semester),
          Query.limit(200),
        ],
      );

      // Step 2: Load full details of each mapped subject
      final alreadyAssignedSubjectIds = _assignedSubjects.map((s) => s['subject_id']).toSet();
      for (final mapping in deptRes.documents) {
        final subId = mapping.data['subject_id'] as String? ?? '';
        if (subId.isEmpty) continue;
        try {
          final subDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: subId,
          );
          deptMappedSubjects.add({
            'id': subId,
            'name': subDoc.data['name'] ?? 'Unknown',
            'code': subDoc.data['code'] ?? '',
            'type': subDoc.data['type'] ?? 'Theory',
            'credits': subDoc.data['credits'] ?? 3,
            'already_assigned': alreadyAssignedSubjectIds.contains(subId),
          });
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error loading department curriculum: $e'),
          backgroundColor: Colors.red,
        ));
      }
      return;
    }

    if (!mounted) return;

    if (deptMappedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('No subjects found in the department curriculum for Year $year, Semester $semester. Please add them in Departments → Curriculum first.'),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 5),
      ));
      return;
    }

    // Step 3: Show bulk-select dialog
    // Each item: subject + teacher selection
    // Map: subjectId -> {selected: bool, teacherId: String?}
    final Map<String, Map<String, dynamic>> selectionState = {};
    for (final sub in deptMappedSubjects) {
      if (!sub['already_assigned']) {
        selectionState[sub['id']] = {'selected': false, 'teacher_id': null};
      }
    }

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final selectedCount = selectionState.values.where((v) => v['selected'] == true).length;
          final allValid = selectionState.entries
              .where((e) => e.value['selected'] == true)
              .every((e) => e.value['teacher_id'] != null);

          return AlertDialog(
            backgroundColor: const Color(0xFF0F1B35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: AppTheme.adminPrimary.withOpacity(0.5)),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.library_add, color: AppTheme.adminPrimary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Assign Subjects — Year $year, Sem $semester',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(
                  '$branch branch • $selectedCount selected • Teacher required for each',
                  style: TextStyle(color: AppTheme.adminPrimary.withOpacity(0.8), fontSize: 12),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 450,
              child: Column(
                children: [
                  // Select all btn row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.select_all, size: 15, color: AppTheme.adminPrimary),
                        label: const Text('Select All', style: TextStyle(color: AppTheme.adminPrimary, fontSize: 12)),
                        onPressed: () => setDlg(() {
                          for (final k in selectionState.keys) {
                            selectionState[k]!['selected'] = true;
                          }
                        }),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.deselect, size: 15, color: Colors.white54),
                        label: const Text('Clear', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        onPressed: () => setDlg(() {
                          for (final k in selectionState.keys) {
                            selectionState[k]!['selected'] = false;
                          }
                        }),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: deptMappedSubjects.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, index) {
                        final sub = deptMappedSubjects[index];
                        final subId = sub['id'] as String;
                        final alreadyIn = sub['already_assigned'] as bool;
                        final typeColor = sub['type'] == 'Lab' ? Colors.orangeAccent : Colors.cyanAccent;

                        if (alreadyIn) {
                          return ListTile(
                            leading: const Icon(Icons.check_circle, color: Colors.green),
                            title: Text(sub['name'], style: const TextStyle(color: Colors.white38, fontWeight: FontWeight.bold)),
                            subtitle: Text('${sub['code']} • Already assigned', style: const TextStyle(color: Colors.green, fontSize: 11)),
                            tileColor: Colors.green.withOpacity(0.04),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          );
                        }

                        final state = selectionState[subId]!;
                        final isSelected = state['selected'] as bool;
                        final selectedTeacherId = state['teacher_id'] as String?;
                        final hasTeacher = selectedTeacherId != null;

                        return Container(
                          color: isSelected ? AppTheme.adminPrimary.withOpacity(0.06) : null,
                          child: Column(
                            children: [
                              CheckboxListTile(
                                value: isSelected,
                                activeColor: AppTheme.adminPrimary,
                                checkColor: Colors.white,
                                title: Text(sub['name'], style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontWeight: FontWeight.bold)),
                                subtitle: Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: typeColor.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                                    child: Text(sub['type'], style: TextStyle(color: typeColor, fontSize: 10)),
                                  ),
                                  const SizedBox(width: 6),
                                  Text('${sub['code']} • ${sub['credits']} Cr', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                ]),
                                onChanged: (val) => setDlg(() => state['selected'] = val ?? false),
                                controlAffinity: ListTileControlAffinity.leading,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              if (isSelected)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person, size: 14, color: Colors.white54),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          value: selectedTeacherId,
                                          dropdownColor: const Color(0xFF16213E),
                                          decoration: InputDecoration(
                                            isDense: true,
                                            filled: true,
                                            fillColor: Colors.white.withOpacity(0.06),
                                            hintText: '⚠️ Select Teacher (Required)',
                                            hintStyle: TextStyle(color: hasTeacher ? Colors.white54 : Colors.orange, fontSize: 12),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: hasTeacher ? Colors.white24 : Colors.orange)),
                                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: hasTeacher ? Colors.white24 : Colors.orangeAccent.withOpacity(0.5))),
                                          ),
                                          style: const TextStyle(color: Colors.white, fontSize: 13),
                                          items: _allTeachers.map((t) => DropdownMenuItem(
                                            value: t['id'] as String,
                                            child: Text(t['name'], style: const TextStyle(color: Colors.white)),
                                          )).toList(),
                                          onChanged: (v) => setDlg(() => state['teacher_id'] = v),
                                        ),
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
                  if (selectedCount > 0 && !allValid)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: const Row(children: [
                        Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                        SizedBox(width: 8),
                        Expanded(child: Text('Please assign a teacher to every selected subject.', style: TextStyle(color: Colors.orange, fontSize: 12))),
                      ]),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
              ),
              if (selectedCount > 0)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: allValid ? AppTheme.adminPrimary : Colors.grey,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, color: Colors.white, size: 18),
                  label: Text(
                    isSaving ? 'Saving...' : 'Assign $selectedCount Subject(s)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onPressed: (!allValid || isSaving) ? null : () async {
                    setDlg(() => isSaving = true);
                    int successCount = 0;
                    for (final entry in selectionState.entries) {
                      if (entry.value['selected'] == true && entry.value['teacher_id'] != null) {
                        try {
                          await _databases.createDocument(
                            databaseId: AppwriteConstants.databaseId,
                            collectionId: AppwriteConstants.classSubjectsCollection,
                            documentId: ID.unique(),
                            data: {
                              'class_id': widget.classId,
                              'subject_id': entry.key,
                              'teacher_id': entry.value['teacher_id'],
                              'branch': branch,
                              'year': year,
                              'semester': semester,
                            },
                          );
                          successCount++;
                        } catch (_) {}
                      }
                    }
                    if (mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('$successCount subject(s) successfully assigned to class!'),
                        backgroundColor: Colors.green,
                      ));
                      _loadAssignedSubjects();
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  // --- SCHEDULE LOGIC ---
  Future<void> _loadSchedule() async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [Query.equal('class_id', widget.classId), Query.limit(500)],
      );

      final List<Map<String, dynamic>> newData = [];
      for (var doc in response.documents) {
        final d = doc.data;
        newData.add({
          'id': doc.$id,
          'day_of_week': d['day_of_week'],
          'start_time': d['start_time'],
          'end_time': d['end_time'],
          'subject_id': d['subject_id'],
          'teacher_id': d['teacher_id'],
          'room_number': d['room_number'] ?? '',
        });
      }
      
      if (mounted) {
        setState(() {
          _scheduleData = newData;
          _isLoadingSchedule = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingSchedule = false);
    }
  }

  Future<void> _openEditSlotModal(String? initialDay, Map<String, dynamic>? currentSlot, {String? presetStart, String? presetEnd}) async {
    if (_allTeachers.isEmpty) {
      try {
        final res = await _databases.listDocuments(
          databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.teachersCollection, queries: [Query.limit(500)],
        );
        for (var doc in res.documents) {
          final pId = doc.data['profile_id'];
          if (pId != null) {
            final pDoc = await _databases.getDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, documentId: pId);
             _allTeachers.add({'id': doc.$id, 'name': pDoc.data['full_name'] ?? 'Unknown'});
          }
        }
      } catch (e) {}
    }
    if (!mounted) return;

    String selectedDay = currentSlot?['day_of_week'] ?? initialDay ?? _days.first;
    String? selectedSubId = currentSlot?['subject_id'];
    String? selectedTeacherId = currentSlot?['teacher_id'];
    if (selectedTeacherId == '') selectedTeacherId = null;
    
    final startController = TextEditingController(text: currentSlot?['start_time'] ?? presetStart ?? '');
    final endController = TextEditingController(text: currentSlot?['end_time'] ?? presetEnd ?? '');
    final roomController = TextEditingController(text: currentSlot?['room_number'] ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (selectedSubId != null && !_assignedSubjects.any((s) => s['subject_id'] == selectedSubId)) {
              selectedSubId = null;
            }
            return AlertDialog(
              title: Text(currentSlot == null ? 'Add Slot' : 'Edit Slot'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Day of Week', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedDay,
                      dropdownColor: const Color(0xFF16213E),
                      style: const TextStyle(color: Colors.white),
                      decoration: AppTheme.inputDecoration(AppTheme.adminPrimary),
                      items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: currentSlot != null ? null : (v) => setModalState(() => selectedDay = v!),
                    ),
                    const SizedBox(height: 16),
                    const Text('Subject (Must be assigned to class)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedSubId,
                      dropdownColor: const Color(0xFF16213E),
                      style: const TextStyle(color: Colors.white),
                      decoration: AppTheme.inputDecoration(AppTheme.adminPrimary),
                      items: _assignedSubjects.map((s) => DropdownMenuItem(value: s['subject_id'].toString(), child: Text(s['name']))).toList(),
                      onChanged: (v) => setModalState(() => selectedSubId = v),
                      hint: const Text('Select a subject', style: TextStyle(color: Colors.white54)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: startController,
                      readOnly: true,
                      onTap: () async {
                        TimeOfDay initialTime = TimeOfDay.now();
                        if (startController.text.isNotEmpty) {
                          final parts = startController.text.split(':');
                          if (parts.length == 2) {
                            initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                          }
                        }
                        final picked = await showTimePicker(context: context, initialTime: initialTime);
                        if (picked != null) {
                          startController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        }
                      },
                      decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Start Time (e.g. 09:00)').copyWith(
                          suffixIcon: const Icon(Icons.access_time),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: endController,
                      readOnly: true,
                      onTap: () async {
                        TimeOfDay initialTime = TimeOfDay.now();
                        if (endController.text.isNotEmpty) {
                          final parts = endController.text.split(':');
                          if (parts.length == 2) {
                            initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                          }
                        }
                        final picked = await showTimePicker(context: context, initialTime: initialTime);
                        if (picked != null) {
                          endController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        }
                      },
                      decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'End Time (e.g. 10:00)').copyWith(
                          suffixIcon: const Icon(Icons.access_time),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: roomController,
                      decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Room Number (e.g. 101)'),
                    ),
                  ],
                ),
              ),
              actions: [
                if (currentSlot != null)
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await _databases.deleteDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSchedulesCollection, documentId: currentSlot['id']);
                      _loadSchedule();
                    },
                    child: const Text('Delete Slot', style: TextStyle(color: Colors.red)),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
                  onPressed: () async {
                    if (selectedSubId == null) return;
                    if (startController.text.trim().isEmpty || endController.text.trim().isEmpty) return;
                    
                    Navigator.pop(context);
                    
                    try {
                      String autoTeacherId = '';
                      final matchSub = _assignedSubjects.where((s) => s['subject_id'] == selectedSubId);
                      if (matchSub.isNotEmpty) autoTeacherId = matchSub.first['teacher_id'] ?? '';

                      if (currentSlot != null) {
                        await _databases.updateDocument(
                          databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSchedulesCollection, documentId: currentSlot['id'],
                          data: { 
                            'subject_id': selectedSubId, 
                            'teacher_id': autoTeacherId, 
                            'room_number': roomController.text.trim(),
                            'start_time': startController.text.trim(),
                            'end_time': endController.text.trim(),
                            'day_of_week': selectedDay,
                          }
                        );
                      } else {
                        await _databases.createDocument(
                          databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSchedulesCollection, documentId: ID.unique(),
                          data: { 
                            'class_id': widget.classId, 
                            'subject_id': selectedSubId, 
                            'teacher_id': autoTeacherId, 
                            'day_of_week': selectedDay, 
                            'start_time': startController.text.trim(), 
                            'end_time': endController.text.trim(), 
                            'room_number': roomController.text.trim() 
                          }
                        );
                      }
                      _loadSchedule();
                    } catch (e) {}
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  Future<void> _openEditColumnModal(String oldStart, String oldEnd) async {
    final startController = TextEditingController(text: oldStart);
    final endController = TextEditingController(text: oldEnd);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Manage Column: $oldStart - $oldEnd'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: startController,
                readOnly: true,
                onTap: () async {
                  TimeOfDay initialTime = TimeOfDay.now();
                  final parts = startController.text.split(':');
                  if (parts.length == 2) {
                    initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                  }
                  final picked = await showTimePicker(context: context, initialTime: initialTime);
                  if (picked != null) {
                    startController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  }
                },
                decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Start Time').copyWith(suffixIcon: const Icon(Icons.access_time)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: endController,
                readOnly: true,
                onTap: () async {
                  TimeOfDay initialTime = TimeOfDay.now();
                  final parts = endController.text.split(':');
                  if (parts.length == 2) {
                    initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                  }
                  final picked = await showTimePicker(context: context, initialTime: initialTime);
                  if (picked != null) {
                    endController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  }
                },
                decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'End Time').copyWith(suffixIcon: const Icon(Icons.access_time)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final bool confirm = await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Entire Column?'),
                    content: const Text('This will delete all classes scheduled inside this time block for the whole week!'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete Column'),
                      )
                    ],
                  ),
                ) ?? false;

                if (confirm) {
                  final matchingSlots = _scheduleData.where((s) => s['start_time'] == oldStart && s['end_time'] == oldEnd).toList();
                  for (var slot in matchingSlots) {
                    await _databases.deleteDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSchedulesCollection, documentId: slot['id']);
                  }
                  _loadSchedule();
                }
              },
              child: const Text('Delete Column', style: TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              onPressed: () async {
                final newStart = startController.text;
                final newEnd = endController.text;
                if(newStart.isNotEmpty && newEnd.isNotEmpty) {
                  Navigator.pop(context);
                  final matchingSlots = _scheduleData.where((s) => s['start_time'] == oldStart && s['end_time'] == oldEnd).toList();
                  for (var slot in matchingSlots) {
                    await _databases.updateDocument(
                        databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classSchedulesCollection, documentId: slot['id'],
                        data: {
                          'start_time': newStart,
                          'end_time': newEnd,
                        });
                  }
                  _loadSchedule();
                }
              },
              child: const Text('Save Timings'),
            )
          ]
        );
      }
    );
  }

  Widget _buildScheduleMatrixView() {
    if (_isLoadingSchedule || _isLoadingSubjects) return const Center(child: CircularProgressIndicator());

    // Generate unique time columns from data
    final Map<String, Map<String, String>> timeKeyMap = {};
    for (var slot in _scheduleData) {
      final start = slot['start_time'] ?? '';
      final end = slot['end_time'] ?? '';
      if (start.isEmpty) continue;
      final key = '$start-$end';
      timeKeyMap[key] = {'start': start, 'end': end};
    }

    final sortedTimeKeys = timeKeyMap.keys.toList()..sort((a, b) {
      return timeKeyMap[a]!['start']!.compareTo(timeKeyMap[b]!['start']!);
    });

    return Container(
      color: AppTheme.backgroundDark, // Old style was Dark theme
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _openEditSlotModal(_days[0], null),
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Add Slot', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary, foregroundColor: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: DataTable(
                      horizontalMargin: 12,
                      columnSpacing: 24,
                      headingRowColor: MaterialStateProperty.all(Colors.purple.withOpacity(0.1)),
                      dataRowColor: MaterialStateProperty.all(Colors.transparent),
                      dividerThickness: 1,
                      columns: [
                        const DataColumn(label: Text('DAY / TIME', style: TextStyle(color: AppTheme.adminPrimary, fontWeight: FontWeight.bold))),
                        ...sortedTimeKeys.map((key) => DataColumn(
                          label: GestureDetector(
                            onTap: () => _openEditColumnModal(timeKeyMap[key]!['start']!, timeKeyMap[key]!['end']!),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${timeKeyMap[key]!['start']}\n${timeKeyMap[key]!['end']}', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: AppTheme.adminPrimary)),
                                const SizedBox(width: 4),
                                const Icon(Icons.edit, size: 12, color: AppTheme.adminPrimary)
                              ],
                            ),
                          )
                        )),
                      ],
                      rows: List.generate(_days.length, (rowIndex) {
                        final dayLabel = _dayLabels[rowIndex];
                        final dayFull = _days[rowIndex];
                        return DataRow(
                          cells: [
                            DataCell(Text(dayLabel, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold))),
                            ...sortedTimeKeys.map((key) {
                              final start = timeKeyMap[key]!['start'];
                              final end = timeKeyMap[key]!['end'];
                              
                              final slotData = _scheduleData.firstWhere(
                                (s) => s['day_of_week'] == dayFull && s['start_time'] == start && s['end_time'] == end,
                                orElse: () => {},
                              );
                              
                              bool hasClass = slotData.isNotEmpty;
                              String displayLabel = '';
                              if (hasClass) {
                                final sId = slotData['subject_id'];
                                final subj = _assignedSubjects.firstWhere((s) => s['subject_id'] == sId, orElse: () => {});
                                displayLabel = subj['code'] ?? subj['name'] ?? 'Unknown';
                                if (displayLabel.length > 8) displayLabel = displayLabel.substring(0, 8) + '..';
                              }

                              return DataCell(
                                GestureDetector(
                                  onTap: () {
                                    if (hasClass) {
                                      _openEditSlotModal(dayFull, slotData);
                                    } else {
                                      _openEditSlotModal(dayFull, null, presetStart: start, presetEnd: end);
                                    }
                                  },
                                  child: Container(
                                    width: 80,
                                    height: 45,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: hasClass ? AppTheme.adminPrimary.withOpacity(0.2) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: hasClass ? AppTheme.adminPrimary : Colors.transparent),
                                    ),
                                    child: hasClass 
                                      ? Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(displayLabel, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                            if (slotData['room_number'] != null && slotData['room_number'].toString().isNotEmpty)
                                              Text('Rm ${slotData['room_number']}', style: const TextStyle(color: Colors.white70, fontSize: 9)),
                                          ],
                                        )
                                      : const Icon(Icons.add, color: Colors.white24, size: 16),
                                  ),
                                ),
                              );
                            }),
                          ]
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
                TabBar(
                  controller: _tabController,
                  labelColor: AppTheme.adminPrimary,
                  unselectedLabelColor: Colors.white54,
                  indicatorColor: AppTheme.adminPrimary,
                  tabs: const [
                    Tab(icon: Icon(Icons.people), text: 'Students'),
                    Tab(icon: Icon(Icons.book), text: 'Subjects'),
                    Tab(icon: Icon(Icons.schedule), text: 'Schedule'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(), // Prevent swiping accidentally triggering inside timetable
                    children: [
                      _buildStudentsView(),
                      _buildSubjectsView(),
                      _buildScheduleMatrixView(),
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
          Text('${widget.className} Details', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  // --- UI Views ---
  Widget _buildStudentsView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_enrolledStudents.length} Students', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
              ElevatedButton.icon(
                onPressed: _openAddStudentModal,
                icon: const Icon(Icons.person_add, color: Colors.white),
                label: const Text('Add Student', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary, foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingStudents
            ? const Center(child: CircularProgressIndicator())
            : _enrolledStudents.isEmpty
              ? const Center(child: Text('No students in this class.', style: TextStyle(color: Colors.grey)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _enrolledStudents.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final st = _enrolledStudents[index];
                    return GlassContainer(
                      padding: const EdgeInsets.all(4),
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: AppTheme.adminPrimary.withOpacity(0.2), child: const Icon(Icons.person, color: AppTheme.adminPrimary)),
                        title: Text(st['name'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text(st['email'], style: const TextStyle(color: Colors.white54)),
                        trailing: IconButton(icon: const Icon(Icons.person_remove, color: Colors.redAccent), onPressed: () => _removeStudentFromClass(st['id'])),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSubjectsView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_assignedSubjects.length} Subjects', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
              ElevatedButton.icon(
                onPressed: _openAddSubjectModal,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Assign Subject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary, foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingSubjects
            ? const Center(child: CircularProgressIndicator())
            : _assignedSubjects.isEmpty
              ? const Center(child: Text('No subjects assigned to this class.', style: TextStyle(color: Colors.grey)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _assignedSubjects.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final sub = _assignedSubjects[index];
                    return GlassContainer(
                      padding: const EdgeInsets.all(4),
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: AppTheme.adminPrimary.withOpacity(0.2), child: const Icon(Icons.book, color: AppTheme.adminPrimary)),
                        title: Text('${sub['code']} - ${sub['name']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text('Faculty: ${sub['teacher_name']}', style: const TextStyle(color: Colors.white54)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit, color: AppTheme.adminPrimary), onPressed: () => _openEditSubjectModal(sub)),
                            IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent), onPressed: () => _removeSubjectFromClass(sub['class_subject_id'], sub['name'])),
                          ]
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
