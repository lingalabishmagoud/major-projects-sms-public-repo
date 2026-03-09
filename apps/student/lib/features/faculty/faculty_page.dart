import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class FacultyPage extends StatelessWidget {
  const FacultyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final faculty = [
      {'name': 'Dr. Alan Smith', 'subject': 'Quantum Computing', 'status': 'Available'},
      {'name': 'Prof. Grace Hopper', 'subject': 'Data Structures', 'status': 'In Class'},
      {'name': 'Dr. John Nash', 'subject': 'Advanced Mathematics', 'status': 'Busy'},
      {'name': 'Ms. Ada Lovelace', 'subject': 'Programming Fundamentals', 'status': 'Available'},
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
                    Text('ACADEMIC', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonPurple, letterSpacing: 2)),
                    Text('FACULTY', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                  ],
                ),
                GlassContainer(
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(16),
                  child: const Icon(Icons.search, color: Colors.white),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              physics: const BouncingScrollPhysics(),
              itemCount: faculty.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final item = faculty[index];
                return SpringButton(
                  child: GlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.neonPurple),
                                image: const DecorationImage(
                                  image: NetworkImage('https://i.pravatar.cc/150?img=12'), // Mock image
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                  Text(item['subject']!, style: const TextStyle(color: Colors.white54, fontSize: 14)),
                                  const SizedBox(height: 4),
                                  Text(item['status']!, style: TextStyle(color: item['status'] == 'Available' ? AppTheme.neonGreen : Colors.orange, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionButton(Icons.call, 'Call', Colors.greenAccent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildActionButton(Icons.message, 'Message', AppTheme.neonCyan),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
