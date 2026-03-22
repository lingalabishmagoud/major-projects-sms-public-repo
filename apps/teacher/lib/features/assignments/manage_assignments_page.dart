import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

class ManageAssignmentsPage extends ConsumerStatefulWidget {
  const ManageAssignmentsPage({super.key});

  @override
  ConsumerState<ManageAssignmentsPage> createState() => _ManageAssignmentsPageState();
}

class _ManageAssignmentsPageState extends ConsumerState<ManageAssignmentsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _assignments = [];
  List<AssignedSubject> _assignedSubjects = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final repo = ref.read(teacherRepositoryProvider);
    try {
      final user = await ref.read(authServiceProvider).getCurrentUser();
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final assignments = await repo.getAssignmentsForTeacher(user.$id);
      final subjects = await repo.getAssignedSubjects(user.$id);
      if (mounted) {
        setState(() {
          _assignments = assignments;
          _assignedSubjects = subjects;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCreateAssignmentModal() {
    if (_assignedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No classes assigned to you.')),
      );
      return;
    }

    final uniqueClasses = <String, String>{};
    for (var s in _assignedSubjects) {
      if (s.classId != null && s.className != null && s.classId!.isNotEmpty) {
        uniqueClasses[s.classId!] = s.className!;
      }
    }

    if (uniqueClasses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No valid classes found for assignments.')),
      );
      return;
    }

    final titleController = TextEditingController();
    final descController = TextEditingController();
    final scoreController = TextEditingController(text: '100');
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    
    String selectedClassId = uniqueClasses.keys.first;
    List<AssignedSubject> getSubjectsForClass(String cid) {
      return _assignedSubjects.where((s) => s.classId == cid).toList();
    }
    
    List<AssignedSubject> availableSubjects = getSubjectsForClass(selectedClassId);
    AssignedSubject? selectedSubject = availableSubjects.isNotEmpty ? availableSubjects.first : null;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Create Assignment', style: TextStyle(color: Colors.white)),
              backgroundColor: AppTheme.backgroundDark,
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Title', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descController,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: scoreController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Max Score', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      dropdownColor: AppTheme.backgroundDark,
                      value: selectedClassId,
                      items: uniqueClasses.entries.map((entry) {
                        return DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value, style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: (val) {
                         if (val != null) {
                           setModalState(() {
                             selectedClassId = val;
                             availableSubjects = getSubjectsForClass(selectedClassId);
                             selectedSubject = availableSubjects.isNotEmpty ? availableSubjects.first : null;
                           });
                         }
                      },
                      decoration: const InputDecoration(labelText: 'Select Class', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<AssignedSubject>(
                      dropdownColor: AppTheme.backgroundDark,
                      value: selectedSubject,
                      items: availableSubjects.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(s.code, style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: availableSubjects.isEmpty ? null : (val) {
                         if (val != null) {
                           setModalState(() => selectedSubject = val);
                         }
                      },
                      decoration: const InputDecoration(labelText: 'Select Subject', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Due Date: ${selectedDate.toString().split(' ')[0]}', style: const TextStyle(color: Colors.white)),
                      trailing: const Icon(Icons.calendar_today, color: AppTheme.teacherPrimary),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setModalState(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isEmpty || selectedSubject == null) return;
                    Navigator.pop(context);
                    final repo = ref.read(teacherRepositoryProvider);
                    final user = await ref.read(authServiceProvider).getCurrentUser();
                    if (user == null) return;
                    await repo.createAssignment(
                      title: titleController.text,
                      description: descController.text,
                      classId: selectedSubject!.classId ?? '',
                      subjectId: selectedSubject!.subjectId ?? '',
                      teacherId: user.$id,
                      dueDate: selectedDate,
                      maxScore: int.tryParse(scoreController.text) ?? 100,
                    );
                    _loadData();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherPrimary),
                  child: const Text('Create'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _deleteAssignment(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Assignment?', style: TextStyle(color: Colors.white)),
        content: const Text('This will permanently delete the assignment.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete')
          ),
        ],
      )
    );

    if (confirm == true) {
      await ref.read(teacherRepositoryProvider).deleteAssignment(id);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Assignments'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : _assignments.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.assignment, size: 80, color: AppTheme.teacherSecondary),
                  const SizedBox(height: 16),
                  Text('No Pending Assignments', style: AppTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text('Click + to create a new assignment for your class.', style: TextStyle(color: Colors.white54)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _assignments.length,
              itemBuilder: (context, index) {
                final assignment = _assignments[index];
                return GlassContainer(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(assignment['title'], style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () => _deleteAssignment(assignment['id']),
                          )
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Class: ${assignment['class_name']} | Subject: ${assignment['subject_name']}', style: const TextStyle(color: AppTheme.teacherPrimary)),
                      const SizedBox(height: 4),
                      Text(assignment['description'], style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: Colors.white54),
                          const SizedBox(width: 4),
                          Text('Due: ${assignment['due_date'].toString().split('T')[0]}', style: const TextStyle(color: Colors.white54)),
                          const Spacer(),
                          Text('Max Score: ${assignment['max_score']}', style: const TextStyle(color: Colors.white54)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.teacherSecondary,
        onPressed: _showCreateAssignmentModal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
