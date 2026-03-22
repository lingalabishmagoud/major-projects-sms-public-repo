import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

// Imports for Feature Pages
import 'virtual_classroom_page.dart';
import 'notes_page.dart';
import 'reminders_page.dart';
import 'todo_page.dart';
import '../classes/classes_page.dart';

class MyDeskPage extends StatelessWidget {
  const MyDeskPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                    Text('WORKSPACE', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonPurple, letterSpacing: 2)),
                    Text('MY DESK', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                  ],
                ),
                GlassContainer(
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(16),
                  child: const Icon(Icons.dashboard_customize, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _buildDeskItem(
                    context,
                    title: 'Virtual Classroom',
                    subtitle: 'Join Live Sessions',
                    icon: Icons.video_call,
                    color: Colors.blueAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VirtualClassroomPage())),
                  ),
                  const SizedBox(height: 16),
                  _buildDeskItem(
                    context,
                    title: 'Campus News Feed',
                    subtitle: 'Latest Updates & Articles',
                    icon: Icons.newspaper,
                    color: Colors.pinkAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CampusNewsFeedPage())),
                  ),
                  const SizedBox(height: 16),
                  _buildDeskItem(
                    context,
                    title: 'Notes',
                    subtitle: 'Samsung Notes Styling',
                    icon: Icons.edit_note,
                    color: Colors.orangeAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotesPage())),
                  ),
                  const SizedBox(height: 16),
                  _buildDeskItem(
                    context,
                    title: 'Reminders & Alarm',
                    subtitle: 'Never Miss a Deadline',
                    icon: Icons.alarm,
                    color: Colors.purpleAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage())),
                  ),
                  const SizedBox(height: 16),
                  _buildDeskItem(
                    context,
                    title: 'To-Do Planner',
                    subtitle: 'Daily Task Management',
                    icon: Icons.check_circle_outline,
                    color: AppTheme.neonGreen,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TodoPage())),
                  ),
                  const SizedBox(height: 16),
                  _buildDeskItem(
                    context,
                    title: 'My Classes',
                    subtitle: 'View Assigned Classes & Students',
                    icon: Icons.class_outlined,
                    color: AppTheme.neonPink,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClassesPage())),
                  ),
                   const SizedBox(height: 100), // Bottom padding for nav bar
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeskItem(BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SpringButton(
      onTap: onTap,
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(24),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.3), size: 16),
          ],
        ),
      ),
    );
  }
}
