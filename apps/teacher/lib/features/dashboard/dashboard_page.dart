import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// Navigation Imports
import '../shared/mascot_loader.dart';
import '../attendance/mark_attendance_analog_page.dart';
import '../attendance/teacher_attendance_page.dart';
import '../announcements/class_announcements_page.dart';
import '../timetable/teacher_timetable_page.dart';
import '../subjects/manage_subjects_page.dart';
import '../learning/upload_study_material_page.dart';
import '../quiz/quiz_page.dart';
import '../grades/upload_grades_page.dart';
import '../calendar/academic_calendar_page.dart';
import '../assignments/manage_assignments_page.dart';
import '../profile/teacher_profile_page.dart';
import '../campus_voice/campus_voice_staff_page.dart';
import '../analytics/class_analytics_page.dart';
import '../leaves/staff_leave_page.dart';
import 'package:shared/src/repositories/teacher_repository_timetable.dart';
import 'package:shared/src/models/timetable_entry.dart';
import '../library/teacher_library_page.dart';
import '../classes/student_list_page.dart';
import '../shell/teacher_shell.dart';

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

class TeacherDashboard extends ConsumerStatefulWidget {
  const TeacherDashboard({super.key});

  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoadingAnnouncements = true;
  RealtimeSubscription? _subscription;
  late final Client _client;
  
  TimetableEntry? _nextClass;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadAnnouncements();
    _loadNextClass();
    _setupRealtimeSubscription();
  }

  Future<void> _loadNextClass() async {
    try {
      final user = await ref.read(authServiceProvider).getCurrentUser();
      if (user == null) return;
      final repo = ref.read(teacherRepositoryProvider);
      final entries = await repo.getTimetable(user.$id);
        
        final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        final todayStr = days[DateTime.now().weekday - 1];
        
        // Find next class today
        final todayClasses = entries.where((e) => e.dayOfWeek == todayStr).toList();
        
        int parseTime(String t) {
          final parts = t.split(':');
          if (parts.length != 2) return 0;
          return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
        }

        todayClasses.sort((a, b) => parseTime(a.startTime).compareTo(parseTime(b.startTime)));

        final now = DateTime.now();
        final nowMinutes = now.hour * 60 + now.minute;
        
        TimetableEntry? upcoming;
        for (var c in todayClasses) {
          final endMin = parseTime(c.endTime);
          if (nowMinutes <= endMin) {
            upcoming = c;
            break;
          }
        }
        if (mounted) setState(() => _nextClass = upcoming);
    } catch (_) {}
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.announcementsCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.classSchedulesCollection}.documents',
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.profilesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (!mounted) return;
      final channels = event.channels.join(',');
      
      if (channels.contains(AppwriteConstants.announcementsCollection)) {
        _loadAnnouncements();
      }
      if (channels.contains(AppwriteConstants.classSchedulesCollection)) {
        _loadNextClass();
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
    final user = userAsync.value;
    final profileAsync = ref.watch(dashboardProfileProvider);
    final fullName = profileAsync.value?['full_name'] ?? user?.name ?? 'Teacher';
    final avatarUrl = profileAsync.value?['avatar_url'] ?? '';

    final now = DateTime.now();
    final dayNames = ['MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY'];
    final monthNames = ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'];
    final dateLabel = '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}, ${now.year}';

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
            
            // 1. Next Class Progress
            _buildNextClassCard(),
            const SizedBox(height: 24),
            
            // 2. Class Announcements
            _buildAnnouncementsFeed(),
            const SizedBox(height: 24),

            // 3. Grid Tabs (Core teacher features)
            _buildActionGrid(),
            const SizedBox(height: 24),

            // 4. Leave Management & Campus Voice
            _buildCampusVoiceCard(),
            const SizedBox(height: 24),
            _buildLeaveCard(),
            const SizedBox(height: 24),
            _buildLibraryCard(),
            const SizedBox(height: 100), 
          ],
        ),
      ),
    );
  }

  // --- Widgets ---

  Widget _buildHeader(String name, String dateLabel, String avatarUrl) {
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
                  color: AppTheme.teacherSecondary.withOpacity(0.9),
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
                      text: '${name.toUpperCase()}!\n', 
                      style: const TextStyle(color: AppTheme.teacherSecondary),
                    ),
                    const TextSpan(text: 'READY TO TEACH?'),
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
                  appName: 'Faculty Portal',
                  primaryColor: AppTheme.teacherPrimary,
                  userRole: 'teacher',
                )));
              },
              child: GlassContainer(
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(16),
                child: const Icon(Icons.notifications_active, color: AppTheme.teacherPrimary),
              ),
            ),
            const SizedBox(width: 10),
            SpringButton(
              onTap: () {
                // Switch to Profile tab (index 3) in the shell
                teacherShellKey.currentState?.switchToTab(3);
              }, 
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.teacherPrimary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.teacherPrimary,
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'T',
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



  Widget _buildScanAttendanceButton() {
    return SpringButton(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.teacherSecondary.withOpacity(0.5)),
          color: AppTheme.teacherSecondary.withOpacity(0.15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_scanner, color: AppTheme.teacherSecondary),
            const SizedBox(width: 12),
            const Text('Start Attendance Scanner', style: TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ),
      ),
      onTap: () {
        _navigateTo(const TeacherAttendancePage());
      },
    );
  }

  Widget _buildNextClassCard() {
    return SpringButton(
      onTap: () => _navigateTo(const TeacherTimetablePage()),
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
                  Text('NEXT CLASS', style: AppTheme.labelSmall.copyWith(color: Colors.white60)),
                  const SizedBox(height: 8),
                  Text(_nextClass != null ? _nextClass!.startTime : 'No Classes', style: AppTheme.displayLarge.copyWith(fontSize: 32, color: AppTheme.teacherSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    _nextClass != null ? 'Subject: ${_nextClass!.subjectName}\nRoom: ${_nextClass!.roomNumber}\n${_nextClass!.teacherName}' : 'Enjoy your free time!',
                    style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (_nextClass != null) SizedBox(
              height: 100,
              width: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                   CircularProgressIndicator(
                     value: 1.0, 
                     strokeWidth: 8,
                     backgroundColor: Colors.white10,
                     color: AppTheme.teacherSecondary,
                     strokeCap: StrokeCap.round,
                   ),
                   Column(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       const Icon(Icons.timer, color: AppTheme.teacherSecondary, size: 24),
                       const SizedBox(height: 4),
                       Text(_nextClass!.endTime, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                     ],
                   ),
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
             Text('CLASS BROADCASTS', style: AppTheme.titleLarge.copyWith(fontSize: 14)),
             GestureDetector(
               onTap: () => _navigateTo(const ClassAnnouncementsPage()),
               child: const Icon(Icons.arrow_forward, color: Colors.white54, size: 16),
             ),
           ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: _isLoadingAnnouncements
            ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
            : _announcements.isEmpty
              ? const Center(child: Text('No broadcasts right now.', style: TextStyle(color: Colors.white54)))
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
                      (a['target_role'] == 'all' || a['target_role'] == 'teacher') ? Colors.orangeAccent : Colors.blueAccent
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAnnouncementCard(String title, String subtitle, Color color) {
    return SpringButton(
      onTap: () => _navigateTo(const ClassAnnouncementsPage()),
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
            const Spacer(),
            Text('Sent 2 mins ago', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 10)),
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
            Expanded(child: _buildGridItem('Subjects', Icons.library_books, Colors.orange, () => _navigateTo(const ManageSubjectsPage()))),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Study Material', Icons.upload_file, Colors.cyan, () => _navigateTo(const UploadStudyMaterialPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Assignments', Icons.assignment, Colors.blueAccent, () => _navigateTo(const ManageAssignmentsPage()))),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Quiz & Exams', Icons.quiz, Colors.pink, () => _navigateTo(const QuizPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(child: _buildGridItem('Grading', Icons.grade, Colors.amber, () => _navigateTo(const UploadGradesPage()))),
             const SizedBox(width: 16),
             Expanded(child: _buildGridItem('Attendance Analytics', Icons.analytics, Colors.deepPurpleAccent, () => _navigateTo(const ClassAnalyticsPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(child: _buildGridItem('Calendar', Icons.calendar_month, Colors.teal, () => _navigateTo(const AcademicCalendarPage()))),
             const SizedBox(width: 16),
             Expanded(child: _buildGridItem('Broadcast', Icons.campaign, Colors.deepOrange, () => _navigateTo(const ClassAnnouncementsPage()))),
          ],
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
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampusVoiceCard() {
    return SpringButton(
      onTap: () => _navigateTo(const CampusVoiceStaffPage()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.purpleAccent, Colors.deepPurple]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CAMPUS VOICE', style: AppTheme.labelSmall.copyWith(color: Colors.white70)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text('COMMUNITY', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Join the Discussion', style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Engage with students and faculty, answer queries, and moderate the feed.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 20),
            const Row(
              children: [
                Text('Open Feed', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 16, color: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveCard() {
    return SpringButton(
      onTap: () => _navigateTo(const StaffLeavePage()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF047857), Color(0xFF10B981)]), // Teacher Gradient
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0xFF047857), blurRadius: 15, offset: Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('LEAVE & APPROVALS', style: AppTheme.labelSmall.copyWith(color: Colors.white70)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text('MANAGE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Manage Leave', style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Approve student absences and request personal leave.', style: TextStyle(color: Colors.white70)),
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

  Widget _buildLibraryCard() {
    return SpringButton(
      onTap: () => _navigateTo(const TeacherLibraryPage()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.orange, Colors.deepOrangeAccent]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('LIBRARY', style: AppTheme.labelSmall.copyWith(color: Colors.white70)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text('BOOKS', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Library Access', style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Search and reserve books from the centralized library.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 20),
            const Row(
              children: [
                Text('Explore Library', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
