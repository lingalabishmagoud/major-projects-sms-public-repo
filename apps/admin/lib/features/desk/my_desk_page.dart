import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import '../users/users_page.dart';
import '../grades/admin_grades_page.dart';
import 'banners_news_gateway.dart';
import 'admin_attendance_page.dart';
import 'backup_restore_page.dart';

class MyDeskPage extends ConsumerStatefulWidget {
  const MyDeskPage({super.key});

  @override
  ConsumerState<MyDeskPage> createState() => _MyDeskPageState();
}

class _MyDeskPageState extends ConsumerState<MyDeskPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late List<Animation<double>> _fadeAnims;

  // Stats
  int _totalUsers = 0;
  int _pendingGrades = 0;
  bool _statsLoaded = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnims = List.generate(
      5,
      (i) => CurvedAnimation(
        parent: _animController,
        curve: Interval(i * 0.12, 0.6 + i * 0.08, curve: Curves.easeOut),
      ),
    );
    _animController.forward();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      final results = await Future.wait([
        db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.limit(1)],
        ),
        db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.gradeSubmissionsCollection,
          queries: [Query.equal('is_verified', false), Query.limit(1)],
        ),
      ]);

      if (mounted) {
        setState(() {
          _totalUsers = results[0].total;
          _pendingGrades = results[1].total;
          _statsLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoaded = true);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildStatsBanner(),
            const SizedBox(height: 28),
            FadeTransition(
              opacity: _fadeAnims[0],
              child: _buildDeskCard(
                index: 0,
                title: 'USER MANAGEMENT',
                subtitle: 'View, search, manage & suspend student and staff accounts.',
                badge: 'DIRECTORY',
                badgeColor: const Color(0xFF00E5FF),
                icon: Icons.manage_accounts_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF42A5F5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shadowColor: const Color(0xFF0D47A1),
                tag: 'Users: $_totalUsers',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UsersPage()),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnims[1],
              child: _buildDeskCard(
                index: 1,
                title: 'ATTENDANCE MANAGEMENT',
                subtitle: 'Monitor daily attendance records across all classes and departments.',
                badge: 'TRACKING',
                badgeColor: const Color(0xFF69FF47),
                icon: Icons.fact_check_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF66BB6A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shadowColor: const Color(0xFF1B5E20),
                tag: 'Live View',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminAttendancePage()),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnims[2],
              child: _buildDeskCard(
                index: 2,
                title: 'GRADE MANAGEMENT',
                subtitle: 'Verify, approve & publish exam results for all classes.',
                badge: _pendingGrades > 0 ? '$_pendingGrades PENDING' : 'EXAMS',
                badgeColor:
                    _pendingGrades > 0 ? Colors.orangeAccent : Colors.deepPurpleAccent,
                icon: Icons.grade_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF4A148C), Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shadowColor: const Color(0xFF4A148C),
                tag: _pendingGrades > 0 ? '$_pendingGrades to review' : 'All clear',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminGradesPage()),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnims[3],
              child: _buildDeskCard(
                index: 3,
                title: 'BACKUP & RESTORE',
                subtitle: 'Generate system snapshots and restore previous data states.',
                badge: 'SYSTEM',
                badgeColor: const Color(0xFFFF6E40),
                icon: Icons.cloud_sync_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF3E2723), Color(0xFF5D4037), Color(0xFFFF8A65)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shadowColor: const Color(0xFF3E2723),
                tag: 'Data Safety',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BackupRestorePage()),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnims[4],
              child: _buildDeskCard(
                index: 4,
                title: 'BANNERS & NEWSFEED',
                subtitle: 'Manage dashboard banners and campus news feed.',
                badge: 'BROADCAST',
                badgeColor: const Color(0xFFFFD740),
                icon: Icons.campaign_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF004D40), Color(0xFF00695C), Color(0xFF26A69A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shadowColor: const Color(0xFF004D40),
                tag: 'Active',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BannersNewsGateway()),
                ),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ADMIN WORKSPACE',
              style: AppTheme.labelSmall.copyWith(
                color: AppTheme.adminPrimary,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text('My Desk',
                style: AppTheme.displayLarge
                    .copyWith(height: 1.1, color: Colors.white)),
          ],
        ),
        GlassContainer(
          padding: const EdgeInsets.all(12),
          borderRadius: BorderRadius.circular(16),
          child: const Icon(Icons.desk_rounded, color: AppTheme.adminPrimary, size: 26),
        ),
      ],
    );
  }

  Widget _buildStatsBanner() {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          _buildMiniStat(
            'Total Users',
            _statsLoaded ? '$_totalUsers' : '—',
            Icons.people_rounded,
            AppTheme.adminPrimary,
          ),
          Container(width: 1, height: 36, color: Colors.white10),
          _buildMiniStat(
            'Pending Grades',
            _statsLoaded ? '$_pendingGrades' : '—',
            Icons.pending_actions_rounded,
            _pendingGrades > 0 ? Colors.orangeAccent : Colors.green,
          ),
          Container(width: 1, height: 36, color: Colors.white10),
          _buildMiniStat(
            'Status',
            'ACTIVE',
            Icons.check_circle_outline_rounded,
            Colors.greenAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildDeskCard({
    required int index,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required IconData icon,
    required LinearGradient gradient,
    required Color shadowColor,
    required String tag,
    required VoidCallback onTap,
  }) {
    return SpringButton(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: shadowColor.withOpacity(0.45),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: AppTheme.labelSmall.copyWith(
                    color: Colors.white70,
                    letterSpacing: 1.5,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 9,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text(
                      'Open',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 16, color: Colors.white),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
