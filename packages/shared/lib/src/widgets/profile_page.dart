import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ProfilePage extends ConsumerWidget {
  final String appName;
  final Color primaryColor;
  final Gradient gradient;

  const ProfilePage({
    super.key,
    required this.appName,
    required this.primaryColor,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    final email = user?.email ?? 'No Email';
    final metadata = user?.userMetadata ?? {};
    final fullName = metadata['full_name'] ?? 'User';
    final role = metadata['role'] ?? 'user';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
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
            Text(fullName, style: AppTheme.displayLarge.copyWith(fontSize: 24)),
            Text(email, style: AppTheme.bodyMedium),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                role.toUpperCase(),
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Info Section
            StyledCard(
              child: Column(
                children: [
                  _buildRow(Icons.business, 'Institution', 'Supabase University'),
                  const Divider(),
                  _buildRow(Icons.verified_user, 'Account Status', 'Active'),
                  if (metadata.containsKey('enrollment_no')) ...[
                    const Divider(),
                    _buildRow(Icons.badge, 'Enrollment No', metadata['enrollment_no']),
                  ],
                  if (metadata.containsKey('department')) ...[
                    const Divider(),
                    _buildRow(Icons.work, 'Department', metadata['department']),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                  // We rely on the AuthGate to handle the state change and redirection
                  // But standard navigation might need a pushReplacement/pop
                  // Actually, AuthGate listens to stream, so it should rebuild automatically?
                  // No, AuthGate is usually strictly the root. 
                  // If we are pushed here, we might need to pop first or just let the stream handling kick in 
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Log Out', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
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
          Icon(icon, color: Colors.grey.shade400, size: 24),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
