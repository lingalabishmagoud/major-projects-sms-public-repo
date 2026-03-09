import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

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
      final supabase = Supabase.instance.client;
      
      final clRes = await supabase.from('classes').select('id, name');
      final subRes = await supabase.from('subjects').select('id, name');
      final teachRes = await supabase.from('teachers').select('id, profiles!inner(full_name)');

      if (mounted) {
        setState(() {
          _classes = List<Map<String, dynamic>>.from(clRes);
          _subjects = List<Map<String, dynamic>>.from(subRes);
          _teachers = List<Map<String, dynamic>>.from(teachRes);
          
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Schedule Class'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _classes.isEmpty 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedClassId,
                    items: _classes.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name']))).toList(),
                    onChanged: (v) => setState(() => _selectedClassId = v),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.class_, hintText: 'Select Class'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedSubjectId,
                    items: _subjects.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text(s['name']))).toList(),
                    onChanged: (v) => setState(() => _selectedSubjectId = v),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.book, hintText: 'Select Subject'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedTeacherId,
                    items: _teachers.map((t) => DropdownMenuItem(value: t['id'] as String, child: Text(t['profiles']['full_name'] ?? 'Unknown'))).toList(),
                    onChanged: (v) => setState(() => _selectedTeacherId = v),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.person, hintText: 'Select Teacher'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _dayOfWeek,
                    items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                    onChanged: (v) => setState(() => _dayOfWeek = v!),
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, prefixIcon: Icons.calendar_today),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _timeController,
                          decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: '09:00:00', prefixIcon: Icons.access_time),
                          validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _endTimeController,
                          decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: '10:00:00', prefixIcon: Icons.access_time_filled),
                          validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _roomController,
                    decoration: AppTheme.inputDecoration(AppTheme.adminPrimary, hintText: 'Room Number (e.g., 304)', prefixIcon: Icons.location_on),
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
    );
  }
}
