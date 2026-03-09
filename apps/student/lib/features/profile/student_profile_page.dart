import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../id_card/digital_id_analog_page.dart';

class StudentProfilePage extends ConsumerWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mock user data for the analog feel
    final user = ref.watch(authServiceProvider).currentUser;
    final email = user?.email ?? 'rohit.sharma@university.edu';
    final name = 'Rohit Sharma'; 
    final id = 'STU-2026-X89';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar Glow
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppTheme.neonCyan.withOpacity(0.5), blurRadius: 40, spreadRadius: 10),
                    ],
                  ),
                ),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    image: const DecorationImage(
                      image: NetworkImage('https://i.pravatar.cc/300?img=11'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppTheme.neonPurple,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit, color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(name.toUpperCase(), style: AppTheme.displayLarge.copyWith(fontSize: 24, letterSpacing: 2)),
            Text(email, style: AppTheme.bodyMedium.copyWith(color: AppTheme.neonCyan)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Text(id, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),

            const SizedBox(height: 40),

            // Glass Stats Grid
            Row(
              children: [
                Expanded(child: _buildStatCard('AVG SCORE', '89%', Icons.analytics, AppTheme.neonGreen)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('ATTENDANCE', '85%', Icons.check_circle_outline, AppTheme.neonPurple)),
              ],
            ),
            
            const SizedBox(height: 24),

            // Digital ID preview
            SpringButton(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const DigitalIdAnalogPage())),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                   gradient: const LinearGradient(colors: [AppTheme.neonCyan, Colors.tealAccent]),
                   borderRadius: BorderRadius.circular(20),
                   boxShadow: const [BoxShadow(color: AppTheme.neonCyan, blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_2, size: 40, color: Colors.black),
                    const SizedBox(width: 16),
                    Expanded(
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           Text('DIGITAL ID CARD', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
                           Text('Tap to view full card', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                         ],
                       ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.black54),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),
            
            // Menu Items
            _buildMenuItem(Icons.settings, 'Settings', () {}),
            _buildMenuItem(Icons.history, 'Activity History', () {}),
            _buildMenuItem(Icons.help_outline, 'Help & Support', () {}),
            
            const SizedBox(height: 32),

            
            // Logout
            SpringButton(
              onTap: () async {
                 await ref.read(authServiceProvider).signOut();
                 // AuthGate handles rest
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.redAccent),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.redAccent.withOpacity(0.1),
                ),
                child: const Center(
                  child: Text('LOG OUT', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                ),
              ),
            ),
             const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(value, style: AppTheme.displayLarge.copyWith(fontSize: 24)),
          const SizedBox(height: 4),
          Text(label, style: AppTheme.labelSmall.copyWith(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SpringButton(
        onTap: onTap,
        child: GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              Icon(icon, color: Colors.white70),
              const SizedBox(width: 16),
              Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16))),
              const Icon(Icons.chevron_right, color: Colors.white30),
            ],
          ),
        ),
      ),
    );
  }
}
