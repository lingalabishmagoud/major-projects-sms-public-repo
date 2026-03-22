import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../dashboard/dashboard_page.dart';
import '../desk/my_desk_page.dart';
import '../chat/admin_chat_page.dart';
import '../profile/admin_profile_page.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  AdminShellState createState() => AdminShellState();
}

/// Global key so dashboard header can switch to Profile tab
final GlobalKey<AdminShellState> adminShellKey = GlobalKey<AdminShellState>();

class AdminShellState extends ConsumerState<AdminShell> {
  int _currentIndex = 0;

  void setTab(int index) {
    setState(() => _currentIndex = index);
  }

  // alias for consistency with student/teacher shells
  void switchToTab(int index) => setTab(index);

  final List<Widget> _pages = [
    const AdminDashboard(),
    const MyDeskPage(),
    const AdminChatPage(),
    AdminProfilePage(),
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
            _buildNavItem(0, Icons.security_outlined, Icons.security, 'Command'),
            _buildNavItem(1, Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'My Desk'),
            _buildNavItem(2, Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
            _buildNavItem(3, Icons.settings_outlined, Icons.settings, 'System'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: isSelected
            ? BoxDecoration(
                color: AppTheme.adminPrimary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? AppTheme.adminPrimary : Colors.white54,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppTheme.adminPrimary : Colors.white38,
                fontSize: 9,
                fontWeight:
                    isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.adminPrimary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
