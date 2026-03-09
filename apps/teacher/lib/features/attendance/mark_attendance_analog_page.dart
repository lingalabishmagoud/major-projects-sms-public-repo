import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class MarkAttendanceAnalogPage extends StatelessWidget {
  const MarkAttendanceAnalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> students = [
      {'id': 'B12', 'name': 'Rahul Verma', 'present': true},
      {'id': 'A44', 'name': 'Anjali Gupta', 'present': true},
      {'id': 'C09', 'name': 'Vikram Singh', 'present': false},
      {'id': 'B23', 'name': 'Sarah Thomas', 'present': true},
      {'id': 'A11', 'name': 'Karan Patel', 'present': false},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Mark Attendance (CS101)'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: AppTheme.teacherSecondary),
            onPressed: () {},
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                 Text('Students List', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                 Text('3/5 Present', style: TextStyle(color: AppTheme.teacherSecondary.withOpacity(0.8), fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: students.length,
                separatorBuilder: (c, i) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final s = students[index];
                  return GlassContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    borderRadius: BorderRadius.circular(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Text(s['name'][0], style: const TextStyle(color: Colors.white)),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                Text(s['id'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                        Switch(
                          value: s['present'],
                          activeColor: AppTheme.teacherSecondary,
                          inactiveThumbColor: Colors.redAccent,
                          inactiveTrackColor: Colors.red.withOpacity(0.3),
                          onChanged: (val) {},
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                 style: ElevatedButton.styleFrom(
                   backgroundColor: AppTheme.teacherSecondary,
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                 ),
                 onPressed: () {},
                 child: const Text('Submit Attendance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
