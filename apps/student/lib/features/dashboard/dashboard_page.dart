import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../announcements/announcements_page.dart';

class StudentDashboard extends ConsumerStatefulWidget {
  const StudentDashboard({super.key});

  @override
  ConsumerState<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends ConsumerState<StudentDashboard> {
  late Future<StudentStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      _statsFuture = ref.read(studentRepositoryProvider).getStudentStats(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: FutureBuilder<StudentStats>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final stats = snapshot.data ?? StudentStats();

          return CustomScrollView(
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stats Row
                      Row(
                        children: [
                          Expanded(
                            child: _buildGradientStatCard(
                              'Attendance', 
                              '${(stats.attendancePercentage * 100).toInt()}%',
                              Icons.check_circle_outline,
                              [Colors.blue, Colors.blueAccent],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildGradientStatCard(
                              'CGPA', 
                              '${stats.cgpa}',
                              Icons.school,
                              [Colors.orange, Colors.deepOrange],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      Text('Upcoming Class', style: AppTheme.titleLarge),
                      const SizedBox(height: 12),
                      StyledCard(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.access_time_filled, color: Colors.purple),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(stats.nextClassName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text(stats.nextClassTime, style: AppTheme.bodyMedium),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text('Notice Board', style: AppTheme.titleLarge),
                      const SizedBox(height: 12),
                      StyledCard(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AnnouncementsPage()),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.campaign, color: Colors.red),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    stats.recentAnnouncementTitle,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to view full details regarding this announcement.',
                              style: AppTheme.bodyMedium.copyWith(fontSize: 14),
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

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: true,
      backgroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
        title: Text(
          'Dashboard',
          style: AppTheme.displayLarge.copyWith(fontSize: 24),
        ),
      ),
      actions: [
        IconButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage(
              appName: 'Student Portal',
              primaryColor: AppTheme.studentPrimary,
              gradient: AppTheme.studentGradient,
            )));
          },
          icon: const Icon(Icons.person_outline, color: Colors.black87),
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildGradientStatCard(String label, String value, IconData icon, List<Color> colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.3),
            offset: const Offset(0, 8),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }
}
