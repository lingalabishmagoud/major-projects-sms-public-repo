import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ProfilePage extends ConsumerWidget {
  final String appName;
  final Color primaryColor;
  final Gradient gradient;
  final VoidCallback? onDigitalIdTap;

  const ProfilePage({
    super.key,
    required this.appName,
    required this.primaryColor,
    required this.gradient,
    this.onDigitalIdTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    final email = user?.email ?? 'No Email';
    final metadata = user?.userMetadata ?? {};
    final fullName = metadata['full_name'] ?? 'User';
    final role = metadata['role'] ?? 'user';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(fullName, style: AppTheme.displayLarge.copyWith(fontSize: 24, color: Colors.white)),
            Text(email, style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primaryColor.withOpacity(0.5)),
              ),
              child: Text(
                role.toUpperCase(),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Info Section
            GlassContainer(
              borderRadius: BorderRadius.circular(20),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildRow(Icons.business, 'Institution', 'Supabase University'),
                  const Divider(color: Colors.white10),
                  _buildRow(Icons.verified_user, 'Account Status', 'Active'),
                  if (metadata.containsKey('enrollment_no')) ...[
                    const Divider(color: Colors.white10),
                    _buildRow(Icons.badge, 'Enrollment No', metadata['enrollment_no']),
                  ],
                  if (metadata.containsKey('department')) ...[
                    const Divider(color: Colors.white10),
                    _buildRow(Icons.work, 'Department', metadata['department']),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (onDigitalIdTap != null) ...[
              SpringButton(
                onTap: onDigitalIdTap!,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                     gradient: gradient,
                     borderRadius: BorderRadius.circular(20),
                     boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.qr_code_2, size: 40, color: Colors.white),
                      const SizedBox(width: 16),
                      Expanded(
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             const Text('DIGITAL ID CARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                             Text('Tap to view full card', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
                           ],
                         ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white70),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Logout
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  backgroundColor: Colors.redAccent.withOpacity(0.1),
                ),
                child: const Text('Log Out', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 24),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.white)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}
