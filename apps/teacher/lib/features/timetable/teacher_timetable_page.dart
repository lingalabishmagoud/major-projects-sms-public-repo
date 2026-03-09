import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class TeacherTimetablePage extends StatelessWidget {
  const TeacherTimetablePage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> schedule = [
      {'time': '09:00 AM', 'class': 'CS101 - Data Structures', 'room': 'Lab 3', 'batch': 'Morning Batch'},
      {'time': '10:30 AM', 'class': 'CS102 - Algorithms', 'room': 'Room 401', 'batch': 'Morning Batch'},
      {'time': '12:00 PM', 'class': 'LUNCH BREAK', 'room': 'Cafeteria', 'batch': 'All'},
      {'time': '01:00 PM', 'class': 'CS301 - AI & ML', 'room': 'Seminar Hall', 'batch': 'Elective Batch'},
      {'time': '03:00 PM', 'class': 'Doubt Session', 'room': 'Cabin 12', 'batch': 'Open Check-in'},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('My Timetable'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('WEDNESDAY', style: AppTheme.displayLarge.copyWith(fontSize: 28, color: AppTheme.teacherSecondary)),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.date_range, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: schedule.length,
              separatorBuilder: (c, i) => Row(
                children: [
                   Container(width: 2, height: 30, color: Colors.white12, margin: const EdgeInsets.only(left: 30)),
                ],
              ),
              itemBuilder: (context, index) {
                final item = schedule[index];
                final isBreak = item['class'].contains('BREAK');
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     SizedBox(
                       width: 70,
                       child: Column(
                         children: [
                            Text(item['time'].split(' ')[0], style: AppTheme.titleLarge.copyWith(fontSize: 16)),
                            Text(item['time'].split(' ')[1], style: TextStyle(color: AppTheme.teacherSecondary.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.bold)),
                         ],
                       ),
                     ),
                     const SizedBox(width: 16),
                     Expanded(
                       child: GlassContainer(
                         padding: const EdgeInsets.all(16),
                         borderRadius: BorderRadius.circular(20),
                         opacity: isBreak ? 0.05 : 0.15,
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             Text(item['class'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                             const SizedBox(height: 8),
                             Row(
                               children: [
                                 const Icon(Icons.meeting_room, size: 14, color: Colors.white60),
                                 const SizedBox(width: 4),
                                 Text(item['room'], style: const TextStyle(color: Colors.white60, fontSize: 14)),
                                 const Spacer(),
                                 Container(
                                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                   decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8)),
                                   child: Text(item['batch'], style: const TextStyle(color: AppTheme.teacherSecondary, fontSize: 10)),
                                 ),
                               ],
                             ),
                           ],
                         ),
                       ),
                     ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
