import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class TeacherDashboard extends ConsumerWidget {
  const TeacherDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    final fullName = user?.userMetadata?['full_name'] ?? 'Faculty Info';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppTheme.teacherPrimary,
            expandedHeight: 150,
            floating: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.teacherGradient,
                ),
              ),
              titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              title: Row(
                children: [
                   InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage(
                        appName: 'Faculty Portal',
                        primaryColor: AppTheme.teacherPrimary,
                        gradient: AppTheme.teacherGradient,
                      )));
                    },
                    child: const CircleAvatar(
                      backgroundColor: Colors.white24,
                      radius: 16,
                      child: Icon(Icons.person, size: 16, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back,', style: TextStyle(color: Colors.white70, fontSize: 10)),
                        Text(fullName, style: TextStyle(color: Colors.white, fontSize: 16)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats Grid
                  Row(
                    children: [
                      Expanded(child: _buildStatCard('Enrolled Students', '125', Icons.people_outline, Colors.blue)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatCard('Classes Today', '3', Icons.calendar_today, Colors.orange)),
                    ],
                  ),
                  const SizedBox(height: 32),
                  
                  Text('Quick Actions', style: AppTheme.titleLarge),
                  const SizedBox(height: 16),
                  
                  _buildQuickActionTile(
                    'Mark Attendance', 
                    'Scan QR or Manual Entry', 
                    Icons.qr_code_scanner, 
                    Colors.purple,
                  ),
                  const SizedBox(height: 16),
                  _buildQuickActionTile(
                    'Upload Grades', 
                    'Enter marks for recent exams', 
                    Icons.upload_file, 
                    Colors.green,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(value, style: AppTheme.displayLarge.copyWith(fontSize: 32)),
          Text(title, style: AppTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile(String title, String subtitle, IconData icon, Color color) {
    return StyledCard(
      padding: EdgeInsets.zero,
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTheme.bodyMedium.copyWith(fontSize: 14)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}
