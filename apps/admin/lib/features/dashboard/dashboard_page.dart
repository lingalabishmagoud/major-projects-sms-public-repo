import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import '../announcements/create_announcement_page.dart';
import '../announcements/manage_announcements_page.dart';
import '../timetable/manage_timetable_page.dart';
import 'campus_voice_page.dart';
import 'manage_classes_page.dart';
import 'manage_subjects_page.dart';
import '../calendar/admin_calendar_page.dart';
import '../leaves/admin_leave_page.dart';
import 'manage_students_page.dart';
import 'approve_student_account_page.dart';
import 'manage_teachers_page.dart';
import 'approve_teacher_account_page.dart';
import 'manage_placements_page.dart';
import 'manage_library_page.dart';
import 'manage_clubs_page.dart';
import 'manage_departments_page.dart';
import '../desk/backup_restore_page.dart';
import '../profile/admin_profile_page.dart';
import '../shell/admin_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

final dashboardProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return null;
  final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
  final db = Databases(client);
  try {
    final res = await db.getDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.profilesCollection,
      documentId: user.$id,
    );
    return res.data;
  } catch (e) {
    return null;
  }
});

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  bool isMaintenanceMode = false;
  bool isDbPaused = false;
  bool isBackingUp = false;

  // Real-time health stats
  int _activeUsers = 0;
  int _totalStudents = 0;
  int _totalTeachers = 0;
  int _totalClasses = 0;
  List<Map<String, dynamic>> _auditLogs = [];
  bool _statsLoading = true;
  RealtimeSubscription? _subscription;
  late final Client _client;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadRealTimeStats();
    _setupRealtimeSubscription();
    _loadLocalSecurityConfig();
  }

  Future<void> _loadLocalSecurityConfig() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final db = Databases(_client);
      final doc = await db.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.systemConfigCollection,
        documentId: 'main_config',
      );
      if (mounted) {
        setState(() {
          isMaintenanceMode = doc.data['maintenance_mode'] == true;
          isDbPaused = doc.data['db_paused'] == true;
        });
        await prefs.setBool('kill_switch', isMaintenanceMode);
        await prefs.setBool('pause_db', isDbPaused);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          isMaintenanceMode = prefs.getBool('kill_switch') ?? false;
          isDbPaused = prefs.getBool('pause_db') ?? false;
        });
      }
    }
  }

  Future<void> _updateCloudConfig(String key, bool val) async {
    final db = Databases(_client);
    final data = {key: val};
    try {
      await db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.systemConfigCollection,
        documentId: 'main_config',
        data: data,
      );
    } catch (_) {
      try {
        await db.createDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.systemConfigCollection,
            documentId: 'main_config',
            data: {'maintenance_mode': false, 'db_paused': false, ...data},
        );
      } catch (e) {
        debugPrint('Failed to create global config: \$e');
      }
    }
  }

  Future<void> _toggleKillSwitch(bool val) async {
    setState(() => isMaintenanceMode = val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('kill_switch', val);
    await _updateCloudConfig('maintenance_mode', val);
  }

  Future<void> _togglePauseDb(bool val) async {
    setState(() => isDbPaused = val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pause_db', val);
    await _updateCloudConfig('db_paused', val);
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.profilesCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.classesCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.campusVoicesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (mounted) {
        _loadRealTimeStats();
        _addRealtimeLog(event);
      }
      final channels = event.channels.join(',');
      if (channels.contains(AppwriteConstants.profilesCollection)) {
        ref.invalidate(dashboardProfileProvider);
      }
    });
  }

  void _addRealtimeLog(RealtimeMessage event) {
    if (!mounted) return;
    
    String action = 'UPDATE';
    if (event.events.any((e) => e.contains('.create'))) action = 'CREATE';
    if (event.events.any((e) => e.contains('.delete'))) action = 'DELETE';
    
    String collection = 'SYSTEM';
    if (event.events.any((e) => e.contains(AppwriteConstants.profilesCollection))) collection = 'USER';
    if (event.events.any((e) => e.contains(AppwriteConstants.classesCollection))) collection = 'CLASS';
    if (event.events.any((e) => e.contains(AppwriteConstants.campusVoicesCollection))) collection = 'VOICE';
    
    final log = {
      'action': '$action $collection',
      'profiles': {'full_name': 'System / Event Trigger'},
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    setState(() {
      _auditLogs.insert(0, log);
      if (_auditLogs.length > 5) _auditLogs.removeLast();
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  Future<void> _loadRealTimeStats() async {
    try {
      final databases = Databases(_client);

      final results = await Future.wait([
        // Students
        databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('role', 'student'), Query.equal('is_active', true), Query.limit(1000)],
        ),
        // Teachers
        databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('role', 'teacher'), Query.equal('is_active', true), Query.limit(1000)],
        ),
        // Classes
        databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          queries: [Query.limit(1000)],
        ),
        // All Active Users (Audit logs use the 500 limit but total will represent all actively approved)
        databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('is_active', true), Query.limit(500)],
        ),
      ]);

      if (mounted) {
        setState(() {
          _totalStudents = results[0].total;
          _totalTeachers = results[1].total;
          _totalClasses = results[2].total;
          if (_auditLogs.isEmpty && results[3].documents.isNotEmpty) {
             _auditLogs = results[3].documents.take(3).map((doc) => {
               'action': 'USER FETCH',
               'profiles': {'full_name': doc.data['full_name'] ?? doc.data['name'] ?? 'System'},
               'timestamp': doc.$createdAt,
             }).toList();
          }
          // The total active users is simply the count of approved students + approved teachers + admins.
          // Using result[3].total gives exactly the total approved users in the database.
          _activeUsers = results[3].total;
          _statsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statsLoading = false);
    }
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
            const SizedBox(height: 24),
            _buildSystemStatusPanel(),
            const SizedBox(height: 24),
            _buildSecurityControls(),
            const SizedBox(height: 24),

            // ─── Student Management ─────────────────────────────────────
            Text('Student Management', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'MANAGE STUDENTS',
              subtitle: 'View, search, filter & edit student details by year and branch.',
              label: 'Open Portal',
              gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)]),
              shadowColor: const Color(0xFF1565C0),
              icon: Icons.school,
              badge: 'STUDENTS',
              badgeColor: Colors.lightBlueAccent,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageStudentsPage())),
            ),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'APPROVE STUDENT ACCOUNT',
              subtitle: 'Review and approve new student registration requests.',
              label: 'Review Now',
              gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF4CAF50)]),
              shadowColor: const Color(0xFF1B5E20),
              icon: Icons.how_to_reg,
              badge: 'NEW',
              badgeColor: AppTheme.neonGreen,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApproveStudentAccountPage())),
            ),

            const SizedBox(height: 24),

            // ─── Teacher Management ─────────────────────────────────────
            Text('Teacher Management', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'MANAGE TEACHERS',
              subtitle: 'View, search & edit teacher details by department and staff type.',
              label: 'Open Portal',
              gradient: const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFFAB47BC)]),
              shadowColor: const Color(0xFF4A148C),
              icon: Icons.group,
              badge: 'TEACHERS',
              badgeColor: Colors.purpleAccent,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageTeachersPage())),
            ),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'APPROVE TEACHER ACCOUNT',
              subtitle: 'Review and approve new teacher registration requests.',
              label: 'Review Now',
              gradient: const LinearGradient(colors: [Color(0xFF880E4F), Color(0xFFE91E63)]),
              shadowColor: const Color(0xFF880E4F),
              icon: Icons.verified_user,
              badge: 'PENDING',
              badgeColor: Colors.pink,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApproveTeacherAccountPage())),
            ),

            const SizedBox(height: 24),

            // ─── Quick Operations Grid ─────────────────────────────────
            Text('Quick Operations', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            _buildActionGrid(),
            const SizedBox(height: 24),

            // ─── Management Portals ─────────────────────────────────────
            Text('Management Portals', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'PLACEMENTS CELL',
              subtitle: 'Manage placement drives, companies and student opportunities.',
              label: 'Open Portal',
              gradient: const LinearGradient(colors: [Color(0xFF004D40), Color(0xFF26A69A)]),
              shadowColor: const Color(0xFF004D40),
              icon: Icons.work_outline,
              badge: 'CAREERS',
              badgeColor: Colors.tealAccent,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManagePlacementsPage())),
            ),
            const SizedBox(height: 16),
            _buildBigCard(
              title: 'LIBRARY MANAGEMENT',
              subtitle: 'Manage books, resources, and library memberships.',
              label: 'Open Portal',
              gradient: const LinearGradient(colors: [Color(0xFF451A03), Color(0xFFF97316)]),
              shadowColor: const Color(0xFF451A03),
              icon: Icons.local_library,
              badge: 'LIBRARY',
              badgeColor: Colors.orange,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageLibraryPage())),
            ),

            const SizedBox(height: 16),
            _buildBigCard(
              title: 'CLUBS MANAGEMENT',
              subtitle: 'Manage student clubs, events and memberships.',
              label: 'Open Portal',
              gradient: const LinearGradient(colors: [Color(0xFF1A0533), Color(0xFFD946EF)]),
              shadowColor: const Color(0xFF1A0533),
              icon: Icons.groups,
              badge: 'CLUBS',
              badgeColor: Colors.pinkAccent,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageClubsPage())),
            ),

            const SizedBox(height: 24),
            _buildLiveAuditLogs(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ─── Big Card Widget (same style as student's Results Declared) ──────────
  Widget _buildBigCard({
    required String title,
    required String subtitle,
    required String label,
    required LinearGradient gradient,
    required Color shadowColor,
    required IconData icon,
    required String badge,
    required Color badgeColor,
    required VoidCallback onTap,
  }) {
    return SpringButton(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: shadowColor.withOpacity(0.5), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: AppTheme.labelSmall.copyWith(color: Colors.white70)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(12)),
                  child: Text(badge, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, size: 16, color: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final profileAsync = ref.watch(dashboardProfileProvider);
    final avatarUrl = profileAsync.value?['avatar_url'] ?? '';
    final fullName = profileAsync.value?['full_name'] ?? 'Admin';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COMMAND CENTER',
              style: AppTheme.labelSmall.copyWith(
                color: AppTheme.adminPrimary,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text('SYS-ADMIN', style: AppTheme.displayLarge.copyWith(height: 1.1, color: Colors.white)),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: _loadRealTimeStats,
              child: GlassContainer(
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(16),
                child: const Icon(Icons.refresh, color: Colors.white70),
              ),
            ),
            const SizedBox(width: 10),
            Stack(
              alignment: Alignment.topRight,
              children: [
                GlassContainer(
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(16),
                  child: const Icon(Icons.notifications_active, color: AppTheme.adminSecondary),
                ),
                Container(
                  width: 10, height: 10,
                  decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                ),
              ],
            ),
            const SizedBox(width: 10),
            SpringButton(
              onTap: () {
                // Switch to Profile tab (index 3) in the shell
                adminShellKey.currentState?.switchToTab(3);
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.adminPrimary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.adminPrimary,
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          fullName.isNotEmpty ? fullName[0].toUpperCase() : 'A',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSystemStatusPanel() {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SYSTEM HEALTH', style: AppTheme.labelSmall.copyWith(color: Colors.white54)),
              Row(
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: (isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary).withOpacity(0.5), blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(isMaintenanceMode ? 'MAINTENANCE' : 'ONLINE',
                    style: TextStyle(color: isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          _statsLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
            : Row(
                children: [
                  Expanded(child: _buildHealthMetric('Students', '$_totalStudents', Icons.school)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Teachers', '$_totalTeachers', Icons.person)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Classes', '$_totalClasses', Icons.class_)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Total Users', '$_activeUsers', Icons.people)),
                ],
              ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _statsLoading ? null : (_totalStudents / (_activeUsers == 0 ? 1 : _activeUsers)),
              minHeight: 4,
              backgroundColor: Colors.white10,
              color: AppTheme.adminPrimary,
            ),
          ),
          if (!_statsLoading)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Live data sync active  •  Real-time connection established',
                  style: TextStyle(color: Colors.white24, fontSize: 10)),
            ),
        ],
      ),
    );
  }

  Widget _buildHealthMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildSecurityControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Security & Infrastructure', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              _buildSwitchRow(
                'Kill Switch (Maintenance Mode)',
                'Instantly lock all users out of the application.',
                isMaintenanceMode,
                Colors.redAccent,
                _toggleKillSwitch,
              ),
              const Divider(color: Colors.white10, height: 24),
              _buildSwitchRow(
                'Pause Database Operations',
                'Halt all standard read/write queries to Appwrite.',
                isDbPaused,
                AppTheme.adminSecondary,
                _togglePauseDb,
              ),
              const Divider(color: Colors.white10, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('System Backup', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Generate an immediate snapshot of current data.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupRestorePage()));
                    },
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.adminPrimary), foregroundColor: AppTheme.adminPrimary),
                    icon: const Icon(Icons.security_rounded, size: 18),
                    label: const Text('Open DB Backup'),
                  ),
                ],
              ),
              const Divider(color: Colors.white10, height: 24),
              OutlinedButton(
                onPressed: () async {
                  try {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Migrating...')));
                    final dbs = Databases(_client);
                    final res = await dbs.listDocuments(
                        databaseId: AppwriteConstants.databaseId,
                        collectionId: AppwriteConstants.profilesCollection,
                        queries: [Query.equal('role', 'student'), Query.limit(500)]
                    );
                    for(var doc in res.documents) {
                       await dbs.updateDocument(
                          databaseId: AppwriteConstants.databaseId,
                          collectionId: AppwriteConstants.profilesCollection,
                          documentId: doc.$id,
                          data: {
                            'class_id': '69b25a3f98d506126b7b',
                            'year': 4,
                            'branch': 'CS',
                            'department': 'CSE',
                          },
                       );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Migrated Students Successfully!')));
                  } catch(e) {
                    print(e);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                },
                child: const Text('Migrate All Students to Test Class (Y4, CS)'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchRow(String title, String subtitle, bool value, Color activeColor, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged, activeColor: activeColor),
      ],
    );
  }

  Widget _buildActionGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildGridItem('Global\nBroadcast', Icons.campaign, AppTheme.adminSecondary, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageAnnouncementsPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Campus\nVoice', Icons.forum, Colors.purpleAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CampusVoicePage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Manage\nClasses', Icons.class_, Colors.orange, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageClassesPage()));
            })),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Manage\nSubjects', Icons.book, Colors.teal, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageSubjectsPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Calendar', Icons.calendar_month, Colors.pinkAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminCalendarPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Leaves &\nApprovals', Icons.assignment_return, Colors.blueAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLeavePage()));
            })),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Departments', Icons.account_balance, Colors.deepPurpleAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageDepartmentsPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: const SizedBox()),
            const SizedBox(width: 16),
            Expanded(child: const SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildGridItem(String title, IconData icon, Color color, VoidCallback onTap) {
    return SpringButton(
      onTap: onTap,
      child: GlassContainer(
        height: 125,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveAuditLogs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Live Audit Stream', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            GestureDetector(
              onTap: _loadRealTimeStats,
              child: const Icon(Icons.refresh, color: Colors.white54, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: _auditLogs.isEmpty
            ? Column(
                children: [
                  _buildLogItem('AUTH', 'System initialized.', Colors.green, 'Today'),
                  const Divider(color: Colors.white10),
                  _buildLogItem('INFO', 'No audit logs recorded yet.', Colors.blue, ''),
                ],
              )
            : Column(
                children: [
                  for (int i = 0; i < _auditLogs.length; i++) ...[
                    _buildRealLogItem(_auditLogs[i]),
                    if (i < _auditLogs.length - 1) const Divider(color: Colors.white10),
                  ],
                ],
              ),
        ),
      ],
    );
  }

  Widget _buildRealLogItem(Map<String, dynamic> log) {
    final String action = (log['action'] ?? 'SYSTEM').toUpperCase();
    final String name = log['profiles']?['full_name'] ?? 'System';
    final String ts = _formatTime(log['timestamp']);
    
    Color tagColor = Colors.blue;
    if (action.contains('AUTH') || action.contains('LOGIN')) tagColor = Colors.green;
    if (action.contains('DELETE') || action.contains('FAIL')) tagColor = Colors.redAccent;
    if (action.contains('UPDATE') || action.contains('WRITE')) tagColor = Colors.orangeAccent;

    return _buildLogItem(action, '$name performed $action', tagColor, ts);
  }

  Widget _buildLogItem(String tag, String message, Color tagColor, String time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: tagColor.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
            child: Text(tag.length > 8 ? tag.substring(0, 8) : tag,
                style: TextStyle(color: tagColor, fontSize: 8, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.white70, fontSize: 12))),
          Text(time, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ],
      ),
    );
  }

  String _formatTime(String? ts) {
    if (ts == null) return '';
    final dt = DateTime.tryParse(ts);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}
