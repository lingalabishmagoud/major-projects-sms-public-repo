import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class TimetableAnalogPage extends ConsumerWidget {
  const TimetableAnalogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mock Data
    final List<Map<String, dynamic>> schedule = [
      {'time': '09:00 AM', 'subject': 'Calculus II', 'type': 'Lecture', 'room': 'LH-102'},
      {'time': '10:30 AM', 'subject': 'Data Structures', 'type': 'Lecture', 'room': 'LH-101'},
      {'time': '01:00 PM', 'subject': 'Break', 'type': 'Break', 'room': 'Cafeteria'},
      {'time': '02:00 PM', 'subject': 'Physics Lab', 'type': 'Practical', 'room': 'LAB-A'},
      {'time': '04:00 PM', 'subject': 'Library Hour', 'type': 'Study', 'room': 'LIB-Main'},
    ];

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TODAY\'S', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 2)),
                    Text('TIMETABLE', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                  ],
                ),
                GlassContainer(
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(16),
                  child: const Icon(Icons.calendar_month, color: Colors.white),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: schedule.length,
              itemBuilder: (context, index) {
                final item = schedule[index];
                final isLast = index == schedule.length - 1;
                return _buildTimelineItem(item, isLast);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> item, bool isLast) {
    final isBreak = item['type'] == 'Break';
    
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time Column
          SizedBox(
            width: 70,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(item['time'].split(' ')[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(item['time'].split(' ')[1], style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          
          // Line Column
          Container(
            width: 20,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isBreak ? Colors.orange : AppTheme.neonCyan,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.white24,
                    ),
                  ),
              ],
            ),
          ),
          
          // Card Column
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: SpringButton(
                child: GlassContainer(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isBreak ? Colors.orange.withOpacity(0.2) : AppTheme.neonCyan.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(item['type'], style: TextStyle(color: isBreak ? Colors.orange : AppTheme.neonCyan, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                          Text(item['room'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(item['subject'], style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      if (!isBreak) ...[
                        const SizedBox(height: 4),
                        const Row(
                          children: [
                             Icon(Icons.person, size: 14, color: Colors.white54),
                             SizedBox(width: 4),
                             Text('Dr. A. Smith', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
