import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ExamsAnalogPage extends StatelessWidget {
  const ExamsAnalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final exams = [
      {
        'subject': 'Artificial Intelligence Ethics',
        'code': 'CS-402',
        'date': 'Feb 10, 2026',
        'time': '10:00 AM - 1:00 PM',
        'venue': 'Hall A, Block 3',
        'status': 'Upcoming',
        'topics': ['Bias in AI', 'Autonomous Vehicles', 'Data Privacy'],
      },
      {
        'subject': 'Quantum Computing',
        'code': 'CS-405',
        'date': 'Feb 12, 2026',
        'time': '2:00 PM - 5:00 PM',
        'venue': 'Lab Complex 2',
        'status': 'Upcoming',
        'topics': ['Qubits', 'Superposition', 'Shor\'s Algorithm'],
      },
      {
        'subject': 'Advanced Neural Networks',
        'code': 'CS-408',
        'date': 'Feb 15, 2026',
        'time': '10:00 AM - 1:00 PM',
        'venue': 'Hall B, Block 3',
        'status': 'Upcoming',
        'topics': ['Transformers', 'GANs', 'Reinforcement Learning'],
      },
    ];

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: exams.length,
                    separatorBuilder: (c, i) => const SizedBox(height: 20),
                    itemBuilder: (context, index) {
                      return _buildExamCard(exams[index]);
                    },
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
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Text('EXAM SCHEDULE', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    return SpringButton(
      child: GlassContainer(
        padding: const EdgeInsets.all(0),
        child: Column(
          children: [
            // Header Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.neonCyan.withOpacity(0.1),
                border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.1))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(exam['date'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orangeAccent),
                    ),
                    child: Text(exam['status'], style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Expanded(child: Text(exam['subject'], style: AppTheme.titleLarge.copyWith(fontSize: 18))),
                       Text(exam['code'], style: AppTheme.labelSmall.copyWith(color: Colors.white54)),
                     ],
                   ),
                   const SizedBox(height: 16),
                   _buildInfoRow(Icons.access_time, exam['time']),
                   const SizedBox(height: 8),
                   _buildInfoRow(Icons.location_on, exam['venue']),
                   const SizedBox(height: 16),
                   const Divider(color: Colors.white12),
                   const SizedBox(height: 8),
                   Text('Syllabus Highlights:', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan)),
                   const SizedBox(height: 8),
                   Wrap(
                     spacing: 8,
                     runSpacing: 8,
                     children: (exam['topics'] as List<String>).map((t) => Container(
                       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                       decoration: BoxDecoration(
                         color: Colors.white.withOpacity(0.05),
                         borderRadius: BorderRadius.circular(20),
                         border: Border.all(color: Colors.white12),
                       ),
                       child: Text(t, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                     )).toList(),
                   )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white54),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}
