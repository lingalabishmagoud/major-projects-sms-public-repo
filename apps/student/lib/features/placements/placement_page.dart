import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class PlacementCellPage extends StatelessWidget {
  const PlacementCellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                      const SizedBox(width: 16),
                      Text('PLACEMENT CELL', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildPromoCard(),
                      const SizedBox(height: 24),
                      Text('OPEN DRIVES', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan)),
                      const SizedBox(height: 16),
                      _buildJobCard('Google', 'Software Engineer', '32 LPA', true),
                      const SizedBox(height: 16),
                      _buildJobCard('Microsoft', 'Product Manager', '28 LPA', false),
                       const SizedBox(height: 16),
                      _buildJobCard('Amazon', 'SDE-1', '25 LPA', true),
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

  Widget _buildPromoCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.blueAccent, Colors.purpleAccent]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Placement Training', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('Resume building & Mock Interviews starting Feb 1st.', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.arrow_forward, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(String company, String role, String package, bool eligible) {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text(company[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.black))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(company, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(role, style: const TextStyle(color: Colors.white70)),
                Text(package, style: const TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          if(eligible)
             Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppTheme.neonGreen, borderRadius: BorderRadius.circular(20)),
              child: const Text('Apply', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
            )
          else
             const Text('Not Eligible', style: TextStyle(color: Colors.redAccent, fontSize: 10)),
        ],
      ),
    );
  }
}
