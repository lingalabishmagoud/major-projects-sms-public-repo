import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// Imports for Navigation
import '../announcements/announcements_analog_page.dart';
import '../library/library_page.dart';
import '../timetable/timetable_weekly_page.dart'; // New Weekly Timetable
import '../subjects/subjects_page.dart';
import '../quiz/quiz_page.dart';
import '../learning/study_material_page.dart';
import '../grades/grades_analog_page.dart'; 
import '../grades/grades_page.dart';
// Actually we need Grade/Attendance page. The user said "Attendence tab so student see his attendence percentage".
// We can link to AttendanceAnalogPage.
import '../attendance/attendance_analog_page.dart'; 
import '../id_card/digital_id_analog_page.dart'; // Removed from dashboard layout but keeping import just in case
import '../exams/exams_analog_page.dart'; // Use logic for Results or separate
import 'package:url_launcher/url_launcher.dart';
import '../calendar/academic_calendar_page.dart';
import '../placements/placement_page.dart';
import '../clubs/clubs_page.dart';
import '../campus_voice/campus_voice_page.dart';
import '../attendance/student_qr_scan_page.dart';
import '../leaves/student_leave_page.dart';
import '../assignments/assignments_page.dart';
import '../profile/student_profile_page.dart';
import '../shell/student_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/mascot_loader.dart';

final dashboardAttendanceProvider = FutureProvider<double>((ref) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return 0.0;
  final records = await ref.watch(studentRepositoryProvider).getAttendanceRecords(user.$id);
  if (records.isEmpty) return 0.0;
  final present = records.where((r) => r['status'] == 'present').length;
  return present / records.length;
});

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

class StudentDashboard extends ConsumerStatefulWidget {
  const StudentDashboard({super.key});

  @override
  ConsumerState<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends ConsumerState<StudentDashboard> {
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoadingAnnouncements = true;
  RealtimeSubscription? _subscription;
  late final Client _client;
  Map<String, dynamic>? _dynamicBanner;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadAnnouncements();
    _loadBanner();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.announcementsCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.attendanceCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.adminBannersCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.profilesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (!mounted) return;
      final channels = event.channels.join(',');
      
      if (channels.contains(AppwriteConstants.announcementsCollection)) {
        _loadAnnouncements();
      }
      if (channels.contains(AppwriteConstants.adminBannersCollection)) {
        _loadBanner();
      }
      if (channels.contains(AppwriteConstants.attendanceCollection)) {
        ref.invalidate(dashboardAttendanceProvider);
      }
      if (channels.contains(AppwriteConstants.profilesCollection)) {
        ref.invalidate(dashboardProfileProvider);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  Future<void> _loadBanner() async {
    try {
      final svc = ref.read(adminBannerServiceProvider);
      final banner = await svc.getActiveBanner();
      if (mounted) setState(() => _dynamicBanner = banner);
    } catch (_) {}
  }

  Future<void> _loadAnnouncements() async {
    try {
      final databases = Databases(_client);
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [
          Query.orderDesc(r'$createdAt'),
          Query.limit(5),
        ],
      );
      if (mounted) {
        setState(() {
          _announcements = response.documents.map((d) => d.data).toList();
          _isLoadingAnnouncements = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAnnouncements = false);
    }
  }

  void _navigateTo(Widget page) {
    navigateWithMascot(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(dashboardProfileProvider);
    final fullName = profileAsync.value?['full_name'] ?? userAsync.valueOrNull?.name ?? 'Student';
    final avatarUrl = profileAsync.value?['avatar_url'] ?? '';

    final now = DateTime.now();
    final dayNames = ['MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY'];
    final monthNames = ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'];
    final dateLabel = '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}, ${now.year}';
    final attendancePercentAsync = ref.watch(dashboardAttendanceProvider);
    final currentAttendance = attendancePercentAsync.value ?? 0.0;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(fullName, dateLabel, avatarUrl),
            const SizedBox(height: 24),
            _buildScanAttendanceButton(),
            const SizedBox(height: 24),
            
            // 1. Attendance Progress (Replaces old 'Progress')
            _buildAttendanceCard(currentAttendance),
            const SizedBox(height: 24),
            
            // 2. Announcements
            _buildAnnouncementsFeed(),
            const SizedBox(height: 24),

            // 3. Grid Tabs (Timetable, Calendar, Placement, Clubs, Campus Voice)
            _buildActionGrid(),
            const SizedBox(height: 24),

            // 4. Dynamic Banner (Replaces Results)
            if (_dynamicBanner != null) _buildDynamicBanner(),
            if (_dynamicBanner != null) const SizedBox(height: 24),
            const SizedBox(height: 24),

            // 5. Leave Management
            _buildLeaveCard(),
            const SizedBox(height: 100), 
          ],
        ),
      ),
    );
  }

  // --- Widgets ---

  Widget _buildHeader(String fullName, String dateLabel, String avatarUrl) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateLabel,
                style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.neonCyan.withOpacity(0.7),
                  letterSpacing: 1.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              RichText(
                text: TextSpan(
                  style: AppTheme.displayLarge.copyWith(height: 1.1),
                  children: [
                    const TextSpan(text: 'HI, '),
                    TextSpan(
                      text: '${fullName.toUpperCase()}!\n', 
                      style: const TextStyle(color: AppTheme.neonCyan),
                    ),
                    const TextSpan(text: 'READY CONQUER?'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            SpringButton(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => NotificationCenterPage(
                  appName: 'Student Portal',
                  primaryColor: AppTheme.neonCyan,
                  userRole: 'student',
                )));
              },
              child: GlassContainer(
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(16),
                child: const Icon(Icons.notifications_active, color: AppTheme.neonCyan),
              ),
            ),
            const SizedBox(width: 10),
            SpringButton(
              onTap: () {
                // Switch to Profile tab (index 3) in the shell instead of pushing a duplicate page
                studentShellKey.currentState?.switchToTab(3);
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.neonCyan, width: 2),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.neonCyan,
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          fullName.isNotEmpty ? fullName[0].toUpperCase() : 'S',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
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


  Widget _buildScanAttendanceButton() {
    return SpringButton(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
          color: AppTheme.neonCyan.withOpacity(0.1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.qr_code_scanner, color: AppTheme.neonCyan),
            const SizedBox(width: 12),
            Text('Quick Scan Attendance', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ),
      ),
      onTap: () {
        _navigateTo(const StudentQrScanPage());
      },
    );
  }

  Widget _buildAttendanceCard(double percentage) {
    return SpringButton(
      onTap: () => _navigateTo(const AttendanceAnalogPage()),
      child: GlassContainer(
        height: 180,
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(30),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('ATTENDANCE', style: AppTheme.labelSmall.copyWith(color: Colors.white60)),
                  const SizedBox(height: 8),
                  Text('${(percentage * 100).toStringAsFixed(0)}%', style: AppTheme.displayLarge.copyWith(fontSize: 48, color: AppTheme.neonGreen)),
                  const SizedBox(height: 8),
                  Text(percentage >= 0.75 ? 'Great going! Keep it up.' : 'Warning: Attendance is low.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            SizedBox(
              height: 120,
              width: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                   CircularProgressIndicator(
                     value: percentage,
                     strokeWidth: 12,
                     backgroundColor: Colors.white10,
                     color: AppTheme.neonGreen,
                     strokeCap: StrokeCap.round,
                   ),
                   Icon(Icons.check_circle, color: AppTheme.neonGreen, size: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnouncementsFeed() {
    return Column(
      children: [
        Row(
           mainAxisAlignment: MainAxisAlignment.spaceBetween,
           children: [
             Text('ANNOUNCEMENTS', style: AppTheme.titleLarge.copyWith(fontSize: 14)),
             GestureDetector(
               onTap: () => _navigateTo(const AnnouncementsAnalogPage()),
               child: const Icon(Icons.arrow_forward, color: Colors.white54, size: 16),
             ),
           ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: _isLoadingAnnouncements
            ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
            : _announcements.isEmpty
              ? const Center(child: Text('No new announcements.', style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _announcements.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final a = _announcements[index];
                    return _buildAnnouncementCard(
                      a['title'] ?? 'Notice',
                      a['content'] ?? '',
                      (a['target_role'] == 'all' || a['target_role'] == 'student') ? Colors.pinkAccent : Colors.orangeAccent
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAnnouncementCard(String title, String subtitle, Color color) {
    return SpringButton(
      onTap: () => _navigateTo(const AnnouncementsAnalogPage()),
      child: GlassContainer(
        width: 260,
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Text(subtitle, style: const TextStyle(color: Colors.white70), maxLines: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildActionGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildGridItem('Timetable', Icons.schedule, Colors.blueAccent, () => _navigateTo(const TimetableWeeklyPage()))),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Calendar', Icons.calendar_month, Colors.deepPurpleAccent, () => _navigateTo(const AcademicCalendarPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Subjects', Icons.library_books, Colors.orange, () => _navigateTo(const SubjectsPage()))),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Study Material', Icons.description_outlined, Colors.cyan, () => _navigateTo(const StudyMaterialPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Quiz', Icons.quiz_outlined, Colors.pink, () => _navigateTo(const QuizPage()))),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Placement', Icons.work_outline, Colors.green, () => _navigateTo(const PlacementCellPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(child: _buildGridItem('Library', Icons.local_library, Colors.amber, () => _navigateTo(const LibraryPage()))),
             const SizedBox(width: 16),
             Expanded(child: _buildGridItem('Clubs', Icons.groups, Colors.pinkAccent, () => _navigateTo(const ClubsPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(child: _buildGridItem('Assignments', Icons.assignment, Colors.teal, () => _navigateTo(const AssignmentsPage()))),
             const SizedBox(width: 16),
             Expanded(child: _buildGridItem('Grades', Icons.grade, Colors.purpleAccent, () => _navigateTo(const GradesPage()))),
          ],
        ),
        const SizedBox(height: 16),
        SpringButton(
          onTap: () => _navigateTo(const CampusVoicePage()),
          child: GlassContainer(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            borderRadius: BorderRadius.circular(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.orange.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.campaign, color: Colors.orange),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Campus Voice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('Raise your concerns & suggestions', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white54),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGridItem(String title, IconData icon, Color color, VoidCallback onTap) {
    return SpringButton(
      onTap: onTap,
      child: GlassContainer(
        height: 120,
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicBanner() {
    final heading = _dynamicBanner!['heading'] ?? 'Announcement';
    final tagline = _dynamicBanner!['tagline'] ?? '';
    final url = _dynamicBanner!['url'] ?? '';
    final linkText = _dynamicBanner!['link_text'] ?? 'Click Here';
    
    Color bgColor = const Color(0xFF0D47A1);
    Color fgColor = Colors.white;
    
    try {
      final bgStr = _dynamicBanner!['bg_color'] ?? '';
      if (bgStr.isNotEmpty) bgColor = Color(int.parse(bgStr.replaceFirst('#', '0xFF')));
      final fgStr = _dynamicBanner!['font_color'] ?? '';
      if (fgStr.isNotEmpty) fgColor = Color(int.parse(fgStr.replaceFirst('#', '0xFF')));
    } catch (_) {}

    return SpringButton(
      onTap: () async {
        if (url.isNotEmpty) {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: bgColor.withOpacity(0.5), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: fgColor.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: Text('NEW', style: TextStyle(color: fgColor, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
                Icon(Icons.campaign_rounded, color: fgColor.withOpacity(0.5), size: 24),
              ],
            ),
            const SizedBox(height: 16),
            Text(heading, style: TextStyle(color: fgColor, fontSize: 24, fontWeight: FontWeight.bold)),
            if (tagline.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(tagline, style: TextStyle(color: fgColor.withOpacity(0.8))),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Text(linkText, style: TextStyle(color: fgColor, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 16, color: fgColor),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveCard() {
    return SpringButton(
      onTap: () => _navigateTo(const StudentLeavePage()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF047857), Color(0xFF10B981)]), // Same as Teacher Gradient
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0xFF047857), blurRadius: 15, offset: Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('LEAVES & APPROVALS', style: AppTheme.labelSmall.copyWith(color: Colors.white70)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text('PORTAL', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Manage Leave', style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Apply for leaves and track your approval status.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 20),
            const Row(
              children: [
                Text('Open Portal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 16, color: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
