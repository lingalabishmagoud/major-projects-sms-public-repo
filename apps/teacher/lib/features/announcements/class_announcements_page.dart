import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ClassAnnouncementsPage extends StatefulWidget {
  const ClassAnnouncementsPage({super.key});

  @override
  State<ClassAnnouncementsPage> createState() => _ClassAnnouncementsPageState();
}

class _ClassAnnouncementsPageState extends State<ClassAnnouncementsPage> {
  final List<Map<String, dynamic>> broadcasts = [
    {
      'title': 'CS101 Assignment Deadline',
      'message': 'The deadline for Assignment 3 has been extended to Friday. No further extensions.',
      'time': '2 hrs ago',
      'target': 'B.Tech CS - Section A',
      'color': Colors.orangeAccent,
    },
    {
      'title': 'Lab 3 Maintenance',
      'message': 'Computers 12-15 are down today. Please pair up for today\'s session.',
      'time': '5 hrs ago',
      'target': 'All CS Students',
      'color': Colors.blueAccent,
    },
    {
      'title': 'Guest Lecture Reminder',
      'message': 'Don\'t forget about the AI guest lecture at 2 PM in the main auditorium.',
      'time': '1 day ago',
      'target': 'Entire Department',
      'color': Colors.purpleAccent,
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Broadcasts & Announcements'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            SpringButton(
              onTap: () {
                // Add new broadcast dialog
              },
              child: GlassContainer(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                borderRadius: BorderRadius.circular(20),
                opacity: 0.2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_alert, color: AppTheme.teacherSecondary),
                    const SizedBox(width: 8),
                    Text('New Broadcast', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.teacherSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: broadcasts.length,
                separatorBuilder: (c, i) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final item = broadcasts[index];
                  return GlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: item['color']),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(item['title'], style: AppTheme.titleLarge.copyWith(fontSize: 18))),
                            Text(item['time'], style: AppTheme.labelSmall),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(item['message'], style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.people, size: 14, color: Colors.white54),
                              const SizedBox(width: 6),
                              Text('Target: ${item['target']}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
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
