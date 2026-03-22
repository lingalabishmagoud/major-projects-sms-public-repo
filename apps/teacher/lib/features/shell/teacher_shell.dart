import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../dashboard/dashboard_page.dart';
import '../mydesk/my_desk_page.dart';
import '../chat/chat_page.dart';
import '../profile/teacher_profile_page.dart';

/// Global key so the dashboard header can switch to Profile tab
final GlobalKey<TeacherShellState> teacherShellKey = GlobalKey<TeacherShellState>();

class TeacherShell extends ConsumerStatefulWidget {
  const TeacherShell({super.key});

  @override
  TeacherShellState createState() => TeacherShellState();
}

class TeacherShellState extends ConsumerState<TeacherShell> {
  int _currentIndex = 0;

  void switchToTab(int index) {
    setState(() => _currentIndex = index);
  }

  List<Widget> _buildPages(BuildContext context) {
    return [
      const TeacherDashboard(),
      const MyDeskPage(),
      const TeacherChatPage(),
      const TeacherProfilePage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final systemConfig = ref.watch(systemConfigProvider);

    if (systemConfig.maintenanceMode) {
      return _buildMaintenanceScreen();
    }

    return Stack(
      children: [
        const GradientBackground(child: SizedBox.expand()),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              _buildPages(context)[_currentIndex],
              Align(
                alignment: Alignment.bottomCenter,
                child: _buildGlassNavBar(),
              ),
            ],
          ),
          extendBody: true,
        ),
      ],
    );
  }

  Widget _buildMaintenanceScreen() {
    return const Scaffold(
      body: GradientBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.engineering_rounded, color: Colors.redAccent, size: 80),
              SizedBox(height: 24),
              Text(
                'SYSTEM UNDER MAINTENANCE',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Admin has locked the portal for upgrades.\nPlease try again later.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassNavBar() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
      height: 70,
      child: GlassContainer(
        borderRadius: BorderRadius.circular(40),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
            _buildNavItem(1, Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'My Desk'),
            _buildNavItem(2, Icons.chat_bubble_outline, Icons.chat_bubble, 'Chat'),
            _buildNavItem(3, Icons.person_outline, Icons.person, 'Profile'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? Colors.white : Colors.white54,
            size: 26,
          ),
          if (isSelected)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
