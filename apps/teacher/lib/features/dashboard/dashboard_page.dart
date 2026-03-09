import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:google_fonts/google_fonts.dart';

// Navigation Imports
import '../shared/mascot_loader.dart';
import '../attendance/mark_attendance_analog_page.dart';
import '../announcements/class_announcements_page.dart';
import '../timetable/teacher_timetable_page.dart';
import '../subjects/manage_subjects_page.dart';
import '../learning/upload_study_material_page.dart';
import '../quiz/manage_quiz_page.dart';
import '../grades/upload_grades_page.dart';
import '../calendar/academic_calendar_page.dart';
import '../assignments/manage_assignments_page.dart';
import '../campus_voice/campus_voice_staff_page.dart';
import '../analytics/class_analytics_page.dart';
import '../leaves/staff_leave_page.dart';

class TeacherDashboard extends ConsumerStatefulWidget {
  const TeacherDashboard({super.key});

  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  void _navigateTo(Widget page) {
    navigateWithMascot(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authServiceProvider).currentUser;
    final fullName = user?.userMetadata?['full_name'] ?? 'Faculty Info';

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(fullName),
            const SizedBox(height: 24),
            _buildSearchBar(),
            const SizedBox(height: 16),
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

            // 4. Leave Management / Quick request
            _buildLeaveCard(),
            const SizedBox(height: 100), 
          ],
        ),
      ),
    );
  }

  // --- Widgets ---

  Widget _buildHeader(String name) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WEDNESDAY, JAN 28, 2026',
              style: AppTheme.labelSmall.copyWith(
                color: AppTheme.teacherSecondary.withOpacity(0.9),
                letterSpacing: 1.2,
              ),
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
        SpringButton(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage(
               appName: 'Faculty Portal',
               primaryColor: AppTheme.teacherPrimary,
               gradient: AppTheme.teacherGradient,
            )));
          }, 
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.teacherPrimary, width: 2),
            ),
            child: const CircleAvatar(
              radius: 24,
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=50'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      borderRadius: BorderRadius.circular(30),
      opacity: 0.1,
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.white.withOpacity(0.5)),
          const SizedBox(width: 12),
          Text(
            'Search for classes, students, tasks...',
            style: AppTheme.bodyMedium.copyWith(color: Colors.white38),
          ),
        ],
      ),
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
        _navigateTo(const MarkAttendanceAnalogPage());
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
                  Text('CS101', style: AppTheme.displayLarge.copyWith(fontSize: 40, color: AppTheme.teacherSecondary)),
                  const SizedBox(height: 8),
                  const Text('Subject: Data Structures\nRoom: Lab 3', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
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
                     value: 0.25, // Time till class progress
                     strokeWidth: 12,
                     backgroundColor: Colors.white10,
                     color: AppTheme.teacherSecondary,
                     strokeCap: StrokeCap.round,
                   ),
                   const Column(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       Icon(Icons.timer, color: AppTheme.teacherSecondary, size: 28),
                       SizedBox(height: 4),
                       Text('15m', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
             const Icon(Icons.arrow_forward, color: Colors.white54, size: 16),
           ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildAnnouncementCard('CS101 Assignment', 'Deadline extended by 2 days.', Colors.orangeAccent),
              const SizedBox(width: 16),
              _buildAnnouncementCard('Lab 3 Maintenance', 'Computers 12-15 are down today.', Colors.blueAccent),
            ],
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
            Expanded(child: _buildGridItem('Quiz & Exams', Icons.quiz, Colors.pink, () => _navigateTo(const ManageQuizPage()))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(child: _buildGridItem('Grading', Icons.grade, Colors.amber, () => _navigateTo(const UploadGradesPage()))),
             const SizedBox(width: 16),
             Expanded(child: _buildGridItem('Analytics', Icons.analytics, Colors.deepPurpleAccent, () => _navigateTo(const ClassAnalyticsPage()))),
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
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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
                  child: const Text('2 PENDING', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Manage Leave', style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Approve student leaves and manage your own absence requests.', style: TextStyle(color: Colors.white70)),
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
