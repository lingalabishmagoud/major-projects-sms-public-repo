import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class ManageTimetablePage extends ConsumerStatefulWidget {
  const ManageTimetablePage({super.key});

  @override
  ConsumerState<ManageTimetablePage> createState() => _ManageTimetablePageState();
}

class _ManageTimetablePageState extends ConsumerState<ManageTimetablePage> {
  final _formKey = GlobalKey<FormState>();
  final _timeController = TextEditingController();
  final _endTimeController = TextEditingController();
  final _roomController = TextEditingController();
  String _dayOfWeek = 'Monday';
  bool _isLoading = false;

  String? _selectedClassId;
  String? _selectedSubjectId;
  String? _selectedTeacherId;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _teachers = [];

  final List<String> _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'
  ];

  @override
  void initState() {
    super.initState();
    _loadDependencies();
  }

  Future<void> _loadDependencies() async {
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final databases = Databases(client);

      final clRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(100)],
      );
      final subRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.limit(100)],
      );
      final teachRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.teachersCollection,
        queries: [Query.limit(100)],
      );

      // Fetch teacher names directly from teacher doc
      final List<Map<String, dynamic>> teacherList = [];
      for (final t in teachRes.documents) {
        final name = t.data['full_name'] ?? 'Unknown';
        teacherList.add({'id': t.$id, 'name': name});
      }

      if (mounted) {
        setState(() {
          _classes = clRes.documents.map((d) => {'id': d.$id, 'name': d.data['name']}).toList();
          _subjects = subRes.documents.map((d) => {'id': d.$id, 'name': d.data['name']}).toList();
          _teachers = teacherList;

          if (_classes.isNotEmpty) _selectedClassId = _classes.first['id'];
          if (_subjects.isNotEmpty) _selectedSubjectId = _subjects.first['id'];
          if (_teachers.isNotEmpty) _selectedTeacherId = _teachers.first['id'];
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load data: $e')));
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClassId == null || _selectedSubjectId == null || _selectedTeacherId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select all fields')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(adminRepositoryProvider).scheduleClass(
        classId: _selectedClassId!,
        subjectId: _selectedSubjectId!,
        teacherId: _selectedTeacherId!,
        dayOfWeek: _dayOfWeek,
        startTime: _timeController.text.trim(),
        endTime: _endTimeController.text.trim(),
        roomNumber: _roomController.text.trim(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Class Sceduled Successfully!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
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
                _buildHeader(context),
                Expanded(
                  child: _classes.isEmpty 
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: GlassContainer(
                          padding: const EdgeInsets.all(20),
                          borderRadius: BorderRadius.circular(24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                DropdownButtonFormField<String>(
                                  value: _selectedClassId,
                                  dropdownColor: AppTheme.backgroundDark,
                                  style: const TextStyle(color: Colors.white),
                                  items: _classes.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name']))).toList(),
                                  onChanged: (v) => setState(() => _selectedClassId = v),
                                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.class_, hintText: 'Select Class').copyWith(fillColor: Colors.white10),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _selectedSubjectId,
                                  dropdownColor: AppTheme.backgroundDark,
                                  style: const TextStyle(color: Colors.white),
                                  items: _subjects.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text(s['name']))).toList(),
                                  onChanged: (v) => setState(() => _selectedSubjectId = v),
                                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.book, hintText: 'Select Subject').copyWith(fillColor: Colors.white10),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _selectedTeacherId,
                                  dropdownColor: AppTheme.backgroundDark,
                                  style: const TextStyle(color: Colors.white),
                                  items: _teachers.map((t) => DropdownMenuItem(value: t['id'] as String, child: Text(t['name'] ?? 'Unknown'))).toList(),
                                  onChanged: (v) => setState(() => _selectedTeacherId = v),
                                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.person, hintText: 'Select Teacher').copyWith(fillColor: Colors.white10),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _dayOfWeek,
                                  dropdownColor: AppTheme.backgroundDark,
                                  style: const TextStyle(color: Colors.white),
                                  items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                                  onChanged: (v) => setState(() => _dayOfWeek = v!),
                                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.calendar_today).copyWith(fillColor: Colors.white10),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _timeController,
                                        readOnly: true,
                                        onTap: () async {
                                          TimeOfDay initialTime = TimeOfDay.now();
                                          if (_timeController.text.isNotEmpty) {
                                            final parts = _timeController.text.split(':');
                                            if (parts.length == 2) {
                                              initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                                            }
                                          }
                                          final picked = await showTimePicker(context: context, initialTime: initialTime);
                                          if (picked != null) {
                                            _timeController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                                          }
                                        },
                                        style: const TextStyle(color: Colors.white),
                                        decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: '09:00', prefixIcon: Icons.access_time).copyWith(fillColor: Colors.white10, hintStyle: const TextStyle(color: Colors.white54)),
                                        validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _endTimeController,
                                        readOnly: true,
                                        onTap: () async {
                                          TimeOfDay initialTime = TimeOfDay.now();
                                          if (_endTimeController.text.isNotEmpty) {
                                            final parts = _endTimeController.text.split(':');
                                            if (parts.length == 2) {
                                              initialTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
                                            }
                                          }
                                          final picked = await showTimePicker(context: context, initialTime: initialTime);
                                          if (picked != null) {
                                            _endTimeController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                                          }
                                        },
                                        style: const TextStyle(color: Colors.white),
                                        decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: '10:00', prefixIcon: Icons.access_time_filled).copyWith(fillColor: Colors.white10, hintStyle: const TextStyle(color: Colors.white54)),
                                        validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _roomController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Room Number (e.g., 304)', prefixIcon: Icons.location_on).copyWith(fillColor: Colors.white10, hintStyle: const TextStyle(color: Colors.white54)),
                                  validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                                ),
                                const SizedBox(height: 32),
                                GradientButton(
                                  onPressed: _isLoading ? () {} : _submit,
                                  text: 'Add to Schedule',
                                  gradient: AppTheme.adminGradient,
                                  isLoading: _isLoading,
                                ),
                              ],
                            ),
                          ),
                        ),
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
          Text('Schedule Class', style: AppTheme.titleLarge),
        ],
      ),
    );
  }
}
