import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:table_calendar/table_calendar.dart';
import 'add_todo_page.dart';
import 'local_todo_service.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
         children: [
           const GradientBackground(child: SizedBox.expand()),
           SafeArea(
             child: Column(
               children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                        const SizedBox(width: 16),
                        Text('DAILY TASKS', style: AppTheme.titleLarge),
                      ],
                    ),
                  ),
                  GlassContainer(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.only(bottom: 16),
                    borderRadius: BorderRadius.circular(24),
                    child: TableCalendar(
                        firstDay: DateTime.utc(2025, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _selectedDay,
                        currentDay: _selectedDay,
                        calendarFormat: CalendarFormat.week,
                        headerStyle: const HeaderStyle(formatButtonVisible: false, titleTextStyle: TextStyle(color: Colors.white)),
                        calendarStyle: const CalendarStyle(
                          defaultTextStyle: TextStyle(color: Colors.white),
                          todayDecoration: BoxDecoration(color: AppTheme.neonGreen, shape: BoxShape.circle),
                        ),
                        onDaySelected: (selected, focused) {
                          setState(() {
                            _selectedDay = selected;
                          });
                        },
                     ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: LocalDataService.getTodos(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                        final allTodos = snapshot.data!;
                        // Filter by date (simple implementation)
                        final todos = allTodos.where((t) {
                          if (t['dueDate'] == null) return true;
                           final d = DateTime.parse(t['dueDate']);
                           return isSameDay(d, _selectedDay);
                        }).toList();
                        
                        if (todos.isEmpty) {
                           return const Center(child: Text('No tasks for this day', style: TextStyle(color: Colors.white54)));
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: todos.length,
                          separatorBuilder: (_,__) => const SizedBox(height: 12),
                          itemBuilder: (context, index) => _buildTaskItem(todos[index]),
                        );
                      }
                    ),
                  ),
               ],
             ),
           ),
           Positioned(
             bottom: 24, right: 24,
             child: FloatingActionButton(
               backgroundColor: AppTheme.neonGreen,
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTodoPage()));
                  setState(() {}); // Refresh list
                },
               child: const Icon(Icons.add, color: Colors.black),
             ),
           ),
         ],
      ),
    );
  }

  Widget _buildTaskItem(Map<String, dynamic> item) {
    final done = item['isDone'] as bool;
    return GestureDetector(
      onTap: () async {
        await LocalDataService.toggleTodo(item['id']);
        setState(() {}); 
      },
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Icon(done ? Icons.check_circle : Icons.circle_outlined, color: done ? AppTheme.neonGreen : Colors.white54),
            const SizedBox(width: 16),
            Expanded(child: Text(item['title'], style: TextStyle(color: Colors.white, fontSize: 16, decoration: done ? TextDecoration.lineThrough : null))),
            if (item['isImportant'] == true)
               const Icon(Icons.flag, color: Colors.redAccent, size: 20),
            
            Theme(
              data: Theme.of(context).copyWith(
                cardColor: const Color(0xFF1E1E1E),
                popupMenuTheme: const PopupMenuThemeData(color: Color(0xFF1E1E1E), textStyle: TextStyle(color: Colors.white)),
              ),
              child: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white54),
                onSelected: (value) async {
                  if (value == 'edit') {
                     await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTodoPage(existingTodo: item)));
                     setState(() {});
                  } else if (value == 'delete') {
                     await LocalDataService.deleteTodo(item['id']);
                     setState(() {});
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.redAccent))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
