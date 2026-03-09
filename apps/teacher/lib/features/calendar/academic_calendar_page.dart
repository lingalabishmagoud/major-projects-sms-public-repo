import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class AcademicCalendarPage extends StatelessWidget {
  const AcademicCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> events = [
      {'date': 'Jan 30', 'title': 'Faculty Meeting', 'type': 'Internal', 'color': Colors.purpleAccent},
      {'date': 'Feb 05', 'title': 'Midterm Starts', 'type': 'Academic', 'color': Colors.orangeAccent},
      {'date': 'Mar 15', 'title': 'Spring Break', 'type': 'Holiday', 'color': Colors.greenAccent},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Academic Calendar'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
             GlassContainer(
               width: double.infinity,
               padding: const EdgeInsets.all(24),
               borderRadius: BorderRadius.circular(20),
               child: Column(
                 children: [
                   const Icon(Icons.calendar_today, size: 60, color: AppTheme.teacherSecondary),
                   const SizedBox(height: 16),
                   Text('2026 Spring Semester', style: AppTheme.titleLarge),
                 ],
               ),
             ),
             const SizedBox(height: 24),
             Row(
               children: [
                 Text('Upcoming Events', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                 const Spacer(),
                 TextButton(
                    onPressed: () {},
                    child: const Text('+ Add Event', style: TextStyle(color: AppTheme.teacherSecondary)),
                 ),
               ],
             ),
             const SizedBox(height: 16),
             Expanded(
               child: ListView.separated(
                 physics: const BouncingScrollPhysics(),
                 itemCount: events.length,
                 separatorBuilder: (c, i) => const SizedBox(height: 16),
                 itemBuilder: (context, index) {
                   final event = events[index];
                   return GlassContainer(
                     padding: const EdgeInsets.all(16),
                     borderRadius: BorderRadius.circular(20),
                     child: Row(
                       children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: event['color'].withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                            child: Column(
                              children: [
                                Text(event['date'].split(' ')[0], style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(event['date'].split(' ')[1], style: TextStyle(color: event['color'], fontSize: 20, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(event['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(event['type'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ),
                       ],
                     ),
                   );
                 },
               ),
             ),
          ],
        ),
      ),
    );
  }
}
