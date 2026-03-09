import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ClubsPage extends StatelessWidget {
  const ClubsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final clubs = [
      {'name': 'Robotics Club', 'members': '120 Members', 'color': Colors.blue},
      {'name': 'Literature Society', 'members': '85 Members', 'color': Colors.pink},
      {'name': 'Coding Club', 'members': '250 Members', 'color': Colors.green},
      {'name': 'Music Band', 'members': '45 Members', 'color': Colors.orange},
    ];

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
                      Text('STUDENT CLUBS', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: clubs.length,
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      return GlassContainer(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: (club['color'] as Color).withOpacity(0.2),
                              child: Icon(Icons.groups, color: club['color'] as Color, size: 30),
                            ),
                            const SizedBox(height: 16),
                            Text(club['name'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            Text(club['members'] as String, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.white24),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Join', style: TextStyle(color: Colors.white)),
                            )
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
