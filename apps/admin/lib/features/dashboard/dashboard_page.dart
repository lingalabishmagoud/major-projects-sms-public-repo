import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../announcements/create_announcement_page.dart';
import '../timetable/manage_timetable_page.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'timetable',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageTimetablePage()),
              );
            },
            label: const Text('Timetable'),
            icon: const Icon(Icons.calendar_today),
            backgroundColor: AppTheme.adminSecondary,
          ),
          const SizedBox(height: 16),
          FloatingActionButton.extended(
            heroTag: 'announcement',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateAnnouncementPage()),
              );
            },
            label: const Text('Announcement'),
            icon: const Icon(Icons.campaign),
            backgroundColor: AppTheme.adminPrimary,
          ),
        ],
      ),
      body: FutureBuilder<SystemStats>(
        future: ref.read(adminRepositoryProvider).getSystemStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final stats = snapshot.data ?? SystemStats();

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                expandedHeight: 100,
                floating: true,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
                  title: Text(
                    'System Overview',
                    style: AppTheme.displayLarge.copyWith(fontSize: 24),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.settings, color: Colors.grey.shade800),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage(
                        appName: 'Admin Console',
                        primaryColor: AppTheme.adminPrimary,
                        gradient: AppTheme.adminGradient,
                      )));
                    },
                  )
                ],
              ),
              
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildListDelegate([
                    _buildDarkStatCard(
                      'Total Users', 
                      '${stats.totalUsers}', 
                      Icons.people_alt, 
                      AppTheme.adminGradient,
                    ),
                    _buildWhiteStatCard(
                      'Students', 
                      '${stats.totalStudents}', 
                      Icons.school, 
                      Colors.blue,
                    ),
                    _buildWhiteStatCard(
                      'Teachers', 
                      '${stats.totalTeachers}', 
                      Icons.menu_book, 
                      Colors.green,
                    ),
                    _buildWhiteStatCard(
                      'Active Now', 
                      '${stats.activeNow}', 
                      Icons.wifi, 
                      Colors.orange,
                    ),
                  ]),
                ),
              ),
              
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Text('System Health', style: AppTheme.titleLarge),
                      const SizedBox(height: 16),
                      StyledCard(
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 12),
                            const Text('Database Operational', style: TextStyle(fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(4)),
                              child: const Text('99.9%', style: TextStyle(color: Colors.green, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDarkStatCard(String title, String value, IconData icon, Gradient gradient) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withOpacity(0.3),
            offset: const Offset(0, 8),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
              Text(title, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWhiteStatCard(String title, String value, IconData icon, Color color) {
    return StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppTheme.displayLarge),
              Text(title, style: AppTheme.bodyMedium),
            ],
          ),
        ],
      ),
    );
  }
}
