import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../dashboard/dashboard_page.dart';
import '../classes/classes_page.dart';
import '../chat/chat_page.dart';
import '../id_card/staff_id_analog_page.dart';

class TeacherShell extends ConsumerStatefulWidget {
  const TeacherShell({super.key});

  @override
  ConsumerState<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends ConsumerState<TeacherShell> {
  int _currentIndex = 0;

  List<Widget> _buildPages(BuildContext context) {
    return [
      const TeacherDashboard(),
      const ClassesPage(),
      const TeacherChatPage(),
      ProfilePage(
        appName: 'Faculty Portal',
        primaryColor: AppTheme.teacherPrimary,
        gradient: AppTheme.teacherGradient,
        onDigitalIdTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StaffIdAnalogPage()),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
            _buildNavItem(1, Icons.class_outlined, Icons.class_, 'Classes'),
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
