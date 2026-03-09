import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
// Imports
import '../dashboard/dashboard_page.dart';
import '../chat/chat_page.dart';
import '../mydesk/my_desk_page.dart';
import '../profile/student_profile_page.dart';

class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key});

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    StudentDashboard(),
    ChatPage(),     
    MyDeskPage(),  // Replaces Faculty Tab
    StudentProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const GradientBackground(child: SizedBox.expand()),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              _pages[_currentIndex],
              Align(
                alignment: Alignment.bottomCenter,
                child: _buildGlassNavBar(),
              ),
            ],
          ),
          extendBody: true, // Important for floating nav bar
        ),
      ],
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
            _buildNavItem(0, Icons.home_outlined, Icons.home, 'Home'),
            _buildNavItem(1, Icons.chat_bubble_outline, Icons.chat_bubble, 'Chat'),
            _buildNavItem(2, Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'My Desk'),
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
