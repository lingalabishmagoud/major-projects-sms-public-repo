import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../dashboard/dashboard_page.dart';
import '../users/users_page.dart';
import '../chat/admin_chat_page.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const AdminDashboard(),
    const UsersPage(),
    const AdminChatPage(),
    const ProfilePage(
      appName: 'Admin Console',
      primaryColor: AppTheme.adminPrimary,
      gradient: AppTheme.adminGradient,
    ),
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
            _buildNavItem(1, Icons.people_outline, Icons.people, 'Directory'),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? AppTheme.adminPrimary : Colors.white54,
            size: 26,
          ),
          if (isSelected)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppTheme.adminPrimary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
