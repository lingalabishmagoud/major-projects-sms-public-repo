import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'local_todo_service.dart';
import 'add_reminder_page.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  Timer? _timer;
  Duration _timeUntilNext = Duration.zero;
  Map<String, dynamic>? _nextReminder;
  
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    LocalDataService.cleanupPastReminders().then((_) => setState((){}));
    _checkAndRequestPermissions();
    _startTimer();
  }

  Future<void> _checkAndRequestPermissions() async {
    // 1. Check Exact Alarm (Critical for timing)
    if (await ph.Permission.scheduleExactAlarm.isDenied) {
      await ph.Permission.scheduleExactAlarm.request();
    }

    // 2. Check System Alert Window (Critical for Full Screen Intent on some devices)
    // This corresponds to "Display over other apps"
    if (await ph.Permission.systemAlertWindow.isDenied) {
      if (mounted) {
        _showPermissionDialog(
          title: 'Additional Permission Needed',
          content: 'To ensure alarms show full-screen when the screen is locked, please allow "Display over other apps" permission.',
          permission: ph.Permission.systemAlertWindow,
        );
      }
    }
  }

  void _showPermissionDialog({required String title, required String content, required ph.Permission permission}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              permission.request();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  Map<String, dynamic>? _findNextReminder(List<Map<String, dynamic>> reminders) {
    final now = DateTime.now();
    Map<String, dynamic>? next;
    Duration minDiff = const Duration(days: 3650); 

    for (var r in reminders) {
      if (r['active'] == true && r['dateTime'] != null) {
        final dt = DateTime.parse(r['dateTime']);
        if (dt.isAfter(now)) {
           final diff = dt.difference(now);
           if (diff < minDiff) {
             minDiff = diff;
             next = r;
           }
        }
      }
    }
    return next;
  }

  String _formatDuration(Duration d) {
    if (d.isNegative) return "00:00:00";
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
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
                      if (_selectionMode)
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => setState(() {
                            _selectionMode = false;
                            _selectedIds.clear();
                          }),
                        )
                      else
                        SpringButton(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                      const SizedBox(width: 16),
                      Text(
                        _selectionMode ? '${_selectedIds.length} Selected' : 'REMINDERS', 
                        style: AppTheme.titleLarge
                      ),
                      const Spacer(),
                      if (_selectionMode)
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () async {
                             if (_selectedIds.isNotEmpty) {
                               await LocalDataService.deleteReminders(_selectedIds.toList());
                               setState(() {
                                 _selectionMode = false;
                                 _selectedIds.clear();
                               });
                             }
                          },
                        ),
                    ],
                  ),
                ),

                Expanded(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: LocalDataService.getReminders(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final reminders = snapshot.data!;
                      
                      // Calculate Next Reminder
                      _nextReminder = _findNextReminder(reminders);
                      
                      return Column(
                        children: [
                          // Countdown Section (Vivo Style)
                          if (_nextReminder != null && !_selectionMode) ...[
                            Container(
                              height: 250,
                              width: double.infinity,
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Upcoming Alarm',
                                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _formatDuration(DateTime.parse(_nextReminder!['dateTime']).difference(DateTime.now())),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 64,
                                      fontWeight: FontWeight.w200, // Thin elegant font
                                      fontFamily: 'monospace'
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _nextReminder!['title'],
                                    style: const TextStyle(color: AppTheme.neonCyan, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    DateTime.parse(_nextReminder!['dateTime']).toString().substring(0, 16),
                                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (reminders.isEmpty) ...[
                             const Expanded(child: Center(child: Text("No alarms set", style: TextStyle(color: Colors.white38)))),
                          ],

                          // List Section
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.all(20),
                              itemCount: reminders.length,
                              separatorBuilder: (_,__) => const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final item = reminders[index];
                                final id = item['id'];
                                final isActive = item['active'] as bool;
                                final isSelected = _selectedIds.contains(id);
                                
                                String timeDisplay = '--:--';
                                if (item['dateTime'] != null) {
                                   final dt = DateTime.parse(item['dateTime']);
                                   timeDisplay = '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
                                }

                                return GestureDetector(
                                  onLongPress: () {
                                    setState(() {
                                      _selectionMode = true;
                                      _selectedIds.add(id);
                                    });
                                  },
                                  onTap: () async {
                                    if (_selectionMode) {
                                      setState(() {
                                        if (isSelected) _selectedIds.remove(id);
                                        else _selectedIds.add(id);
                                        if (_selectedIds.isEmpty) _selectionMode = false;
                                      });
                                    } else {
                                      // Edit Mode
                                      await Navigator.push(context, MaterialPageRoute(builder: (_) => AddReminderPage(existingReminder: item)));
                                      setState(() {});
                                    }
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppTheme.neonPurple.withOpacity(0.3) : Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: isSelected ? AppTheme.neonPurple : Colors.white.withOpacity(0.1),
                                        width: isSelected ? 2 : 1
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        if (_selectionMode)
                                          Padding(
                                            padding: const EdgeInsets.only(right: 16),
                                            child: Icon(
                                              isSelected ? Icons.check_circle : Icons.circle_outlined,
                                              color: isSelected ? AppTheme.neonPurple : Colors.white38,
                                            ),
                                          ),
                                        
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                             Text(timeDisplay, style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w300, decoration: isActive ? null : TextDecoration.lineThrough)),
                                             const SizedBox(height: 4),
                                             Text(item['title'], style: const TextStyle(color: Colors.white70, fontSize: 14)),
                                             if (item['description'] != null && item['description'].toString().isNotEmpty)
                                               Text(item['description'], style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                          ],
                                        ),
                                        const Spacer(),
                                        if (!_selectionMode)
                                          Switch(
                                            value: isActive,
                                            activeColor: AppTheme.neonPurple,
                                            onChanged: (val) async {
                                              await LocalDataService.toggleReminder(id, val);
                                              setState(() {});
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24, right: 24,
            child: FloatingActionButton(
              backgroundColor: AppTheme.neonPurple,
              onPressed: () async {
                 await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddReminderPage()));
                 setState(() {});
              },
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
