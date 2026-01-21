import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ManageTimetablePage extends ConsumerStatefulWidget {
  const ManageTimetablePage({super.key});

  @override
  ConsumerState<ManageTimetablePage> createState() => _ManageTimetablePageState();
}

class _ManageTimetablePageState extends ConsumerState<ManageTimetablePage> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _timeController = TextEditingController();
  final _roomController = TextEditingController();
  String _dayOfWeek = 'Monday';
  bool _isLoading = false;

  final List<String> _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'
  ];

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(adminRepositoryProvider).scheduleClass(
        subjectName: _subjectController.text.trim(),
        dayOfWeek: _dayOfWeek,
        startTime: _timeController.text.trim(),
        roomNumber: _roomController.text.trim(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Class Sceduled Successfully!')),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _subjectController,
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Subject Name',
                  prefixIcon: Icons.book,
                ),
                validator: (v) => v?.isNotEmpty == true ? null : 'Required',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _dayOfWeek,
                items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) => setState(() => _dayOfWeek = v!),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  prefixIcon: Icons.calendar_today,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _timeController,
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Time (e.g., 09:00 AM)',
                  prefixIcon: Icons.access_time,
                ),
                validator: (v) => v?.isNotEmpty == true ? null : 'Required',
              ),
              const SizedBox(height: 16),
               TextFormField(
                controller: _roomController,
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Room Number (e.g., 304)',
                  prefixIcon: Icons.location_on,
                ),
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
