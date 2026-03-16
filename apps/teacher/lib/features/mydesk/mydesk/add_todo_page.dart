import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'local_todo_service.dart';

class AddTodoPage extends StatefulWidget {
  final Map<String, dynamic>? existingTodo;
  const AddTodoPage({super.key, this.existingTodo});

  @override
  State<AddTodoPage> createState() => _AddTodoPageState();
}

class _AddTodoPageState extends State<AddTodoPage> {
  final _taskController = TextEditingController();
  DateTime _dueDate = DateTime.now();
  bool _isImportant = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingTodo != null) {
      _taskController.text = widget.existingTodo!['title'];
      _isImportant = widget.existingTodo!['isImportant'] ?? false;
      if (widget.existingTodo!['dueDate'] != null) {
        _dueDate = DateTime.parse(widget.existingTodo!['dueDate']);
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
                          _buildLabel('Task Name'),
                          _buildTextField(_taskController, 'e.g. Finish Math Homework'),
                          const SizedBox(height: 24),

                          _buildLabel('Due Date'),
                          _buildDateButton(),
                          const SizedBox(height: 24),

                          Row(
                            children: [
                              Transform.scale(
                                scale: 1.2,
                                child: Checkbox(
                                  value: _isImportant,
                                  activeColor: AppTheme.neonGreen,
                                  checkColor: Colors.black,
                                  onChanged: (val) => setState(() => _isImportant = val!),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  side: const BorderSide(color: Colors.white54),
                                ),
                              ),
                              const Text('Mark as High Priority', style: TextStyle(color: Colors.white, fontSize: 16)),
                            ],
                          ),
                          const SizedBox(height: 32),

                          SpringButton(
                            onTap: () async {
                              final title = _taskController.text.trim();
                              if (title.isEmpty) return;
                              
                              final todoData = {
                                'id': widget.existingTodo?['id'] ?? DateTime.now().toIso8601String(),
                                'title': title,
                                'dueDate': _dueDate.toIso8601String(),
                                'isImportant': _isImportant,
                                'isDone': widget.existingTodo?['isDone'] ?? false,
                              };

                              if (widget.existingTodo != null) {
                                await LocalDataService.updateTodo(todoData);
                              } else {
                                await LocalDataService.addTodo(todoData);
                              }
                              
                              if (context.mounted) Navigator.pop(context);
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.neonGreen,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.neonGreen.withOpacity(0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  widget.existingTodo != null ? 'Update Task' : 'Add Task',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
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
          Text(widget.existingTodo != null ? 'EDIT TASK' : 'NEW TASK', style: AppTheme.titleLarge),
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

  Widget _buildTextField(TextEditingController controller, String hint) {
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
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDateButton() {
    return SpringButton(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: AppTheme.neonGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              '${_dueDate.day}/${_dueDate.month}/${_dueDate.year}',
               style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
         return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.neonGreen,
              onPrimary: Colors.black,
              surface: Colors.grey[900]!,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _dueDate = picked);
  }
}
