import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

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
                      Text('EXAM RESULTS', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildResultCard('Semester 3', 'SGPA: 9.2', true),
                      const SizedBox(height: 20),
                      _buildResultCard('Semester 2', 'SGPA: 8.8', false),
                      const SizedBox(height: 20),
                      _buildResultCard('Semester 1', 'SGPA: 9.0', false),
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

  Widget _buildResultCard(String semester, String sgpa, bool latest) {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(semester, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              if(latest)
                 Container(
                   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                   decoration: BoxDecoration(color: AppTheme.neonGreen, borderRadius: BorderRadius.circular(10)),
                   child: const Text('LATEST', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                 ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CGPA', style: TextStyle(color: Colors.white54)),
                  Text(sgpa, style: const TextStyle(color: AppTheme.neonCyan, fontSize: 32, fontWeight: FontWeight.bold)),
                ],
              ),
              SpringButton(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
                  child: const Text('View Marksheet', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
