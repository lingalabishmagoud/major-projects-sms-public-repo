import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'admin_banners_page.dart';

class BannersNewsGateway extends StatelessWidget {
  const BannersNewsGateway({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildGatewayCard(
                        context,
                        title: 'Dynamic Banners',
                        subtitle: 'Control the dashboard banner shown to students.',
                        icon: Icons.view_carousel_rounded,
                        color: Colors.orangeAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminBannersPage())),
                      ),
                      const SizedBox(height: 20),
                      _buildGatewayCard(
                        context,
                        title: 'Campus News Feed',
                        subtitle: 'View, post or delete campus news articles.',
                        icon: Icons.newspaper_rounded,
                        color: Colors.pinkAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CampusNewsFeedPage())),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
          const SizedBox(width: 16),
          Text('BANNERS & NEWS', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildGatewayCard(BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SpringButton(
      onTap: onTap,
      child: GlassContainer(
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(24),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 13, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white.withOpacity(0.3), size: 16),
          ],
        ),
      ),
    );
  }
}
