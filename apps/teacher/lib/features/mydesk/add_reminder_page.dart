import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'local_todo_service.dart';

class AddReminderPage extends StatefulWidget {
  final Map<String, dynamic>? existingReminder;
  const AddReminderPage({super.key, this.existingReminder});

  @override
  State<AddReminderPage> createState() => _AddReminderPageState();
}

class _AddReminderPageState extends State<AddReminderPage> {
  // Common
  bool _isAlarm = true; // Default to Alarm mode
  final _titleController = TextEditingController(); // Label for Alarm, Title for Reminder
  TimeOfDay _selectedTime = TimeOfDay.now();

  // Reminder Specific
  final _descController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  // Alarm Specific
  final List<int> _repeatDays = []; // 1 = Mon, 7 = Sun (ISO 8601)

  @override
  void initState() {
    super.initState();
    if (widget.existingReminder != null) {
      final r = widget.existingReminder!;
      _isAlarm = r['type'] == 'alarm';
      _titleController.text = r['title'];
      _descController.text = r['description'] ?? '';
      
      if (r['dateTime'] != null) {
        final dt = DateTime.parse(r['dateTime']);
        _selectedDate = dt;
        _selectedTime = TimeOfDay.fromDateTime(dt);
      }
      
      if (r['repeatDays'] != null) {
        _repeatDays.addAll(List<int>.from(r['repeatDays']));
      }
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(24),
                      borderRadius: BorderRadius.circular(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Type Toggle
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(16)
                            ),
                            child: Row(
                              children: [
                                _buildToggleOption('Alarm', true),
                                _buildToggleOption('Reminder', false),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Time Picker (Central Feature)
                          GestureDetector(
                            onTap: _pickTime,
                            child: Center(
                              child: Text(
                                _selectedTime.format(context),
                                style: const TextStyle(
                                  fontSize: 64, 
                                  fontWeight: FontWeight.w200, 
                                  color: Colors.white
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          if (!_isAlarm) ...[
                            _buildLabel('Date'),
                            _buildDateTimeButton(
                                  icon: Icons.calendar_today,
                                  text: '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                  onTap: _pickDate,
                            ),
                            const SizedBox(height: 24),
                          ],

                          if (_isAlarm) ...[
                             _buildLabel('Repeat'),
                             _buildDaySelector(),
                             const SizedBox(height: 24),
                          ],

                          _buildLabel(_isAlarm ? 'Label' : 'Title'),
                          _buildTextField(_titleController, _isAlarm ? 'e.g. Wake Up' : 'e.g. Submit Assignment'),
                          const SizedBox(height: 24),

                          if (!_isAlarm) ...[
                            _buildLabel('Description'),
                            _buildTextField(_descController, 'Add details...', maxLines: 3),
                            const SizedBox(height: 24),
                          ],

                          SpringButton(
                            onTap: _save,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.neonPurple,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.neonPurple.withOpacity(0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  widget.existingReminder != null ? 'Update' : 'Save',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (widget.existingReminder != null) ...[
                            const SizedBox(height: 16),
                            SpringButton(
                              onTap: () async {
                                debugPrint("Scheduling test alarm...");
                                final now = DateTime.now().add(const Duration(seconds: 10));
                                final title = _titleController.text.trim();
                                await LocalDataService.addReminder({
                                  'id': DateTime.now().toIso8601String(),
                                  'type': _isAlarm ? 'alarm' : 'reminder',
                                  'title': 'Test: $title',
                                  'description': 'This is a test alarm in 10s',
                                  'dateTime': now.toIso8601String(),
                                  'active': true,
                                  'repeatDays': [],
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Test Alarm set for 10 seconds from now! Close the app to test full screen.'))
                                  );
                                  Navigator.pop(context);
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white24)
                                ),
                                child: const Center(
                                  child: Text(
                                    'Test Alarm (10s)',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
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

  Widget _buildToggleOption(String text, bool isAlarmVal) {
    final isSelected = _isAlarm == isAlarmVal;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _isAlarm = isAlarmVal),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.neonPurple : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            text, 
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white54, 
              fontWeight: FontWeight.bold
            )
          ),
        ),
      ),
    );
  }

  Widget _buildDaySelector() {
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        // flutter_local_notifications uses 1 = Mon to 7 = Sun, but keep in mind implementation details
        // standard iso8601: 1=Mon
        final dayNum = index + 1; 
        final isSelected = _repeatDays.contains(dayNum);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _repeatDays.remove(dayNum);
              } else {
                _repeatDays.add(dayNum);
              }
            });
          },
          child: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.neonPurple : Colors.white10,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(days[index], style: TextStyle(color: isSelected ? Colors.white : Colors.white54)),
          ),
        );
      }),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Text(_isAlarm ? 'SET ALARM' : 'SET REMINDER', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDateTimeButton({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return SpringButton(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.neonPurple, size: 20),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
             colorScheme: ColorScheme.dark(primary: AppTheme.neonPurple, onPrimary: Colors.white, surface: Colors.grey[900]!)
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
             colorScheme: ColorScheme.dark(primary: AppTheme.neonPurple, onPrimary: Colors.white, surface: Colors.grey[900]!)
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    // Combine date and time
    final dt = DateTime(
      _selectedDate.year, _selectedDate.month, _selectedDate.day,
      _selectedTime.hour, _selectedTime.minute
    );

    final reminderData = {
      'id': widget.existingReminder?['id'] ?? DateTime.now().toIso8601String(),
      'type': _isAlarm ? 'alarm' : 'reminder',
      'title': title,
      'description': _isAlarm ? '' : _descController.text.trim(),
      'dateTime': dt.toIso8601String(),
      'active': true,
      'repeatDays': _isAlarm ? _repeatDays : [],
    };

    if (widget.existingReminder != null) {
      await LocalDataService.updateReminder(reminderData);
    } else {
      await LocalDataService.addReminder(reminderData);
    }
    
    if (context.mounted) Navigator.pop(context);
  }
}
