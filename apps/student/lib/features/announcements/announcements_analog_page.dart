import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class AnnouncementsAnalogPage extends StatelessWidget {
  const AnnouncementsAnalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> announcements = [
      {
        'title': 'Cultural Fest 2026',
        'from': 'Principal Office',
        'date': '2 hrs ago',
        'content': 'The annual cultural fest "Nebula" is scheduled for Feb 10th. Auditions start tomorrow at the Auditorium.',
        'important': true,
      },
      {
        'title': 'Project Submission Extended',
        'from': 'HOD CS Dept',
        'date': 'Yesterday',
        'content': 'Due to multiple requests, the final year project submission deadline has been extended by 3 days.',
        'important': false,
      },
      {
        'title': 'Library Maintenance',
        'from': 'Librarian',
        'date': '2 days ago',
        'content': 'The digital library server will be down for maintenance this Sunday from 2 AM to 6 AM.',
        'important': false,
      },
       {
        'title': 'Guest Lecture: AI Future',
        'from': 'Placement Cell',
        'date': '3 days ago',
        'content': 'Dr. S. K. Gupta from Google DeepMind will be delivering a talk on the future of AGI.',
        'important': true,
      },
    ];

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
                      SpringButton(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          padding: const EdgeInsets.all(10),
                          borderRadius: BorderRadius.circular(12),
                          child: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text('RECALL BOARD', style: AppTheme.titleLarge),
                      const Spacer(),
                      const Icon(Icons.filter_list, color: Colors.white54),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: announcements.length,
                    separatorBuilder: (c, i) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = announcements[index];
                      return _buildAnnouncementCard(item, index);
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

  Widget _buildAnnouncementCard(Map<String, dynamic> item, int index) {
    // Add staggered animation delay in real app, simply showing card here
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: item['important'] ? Colors.red.withOpacity(0.2) : Colors.blue.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: item['important'] ? Colors.redAccent : Colors.blueAccent),
                ),
                child: Text(
                  item['from'], 
                  style: TextStyle(
                    color: item['important'] ? Colors.redAccent : Colors.blueAccent, 
                    fontSize: 10, 
                    fontWeight: FontWeight.bold
                  )
                ),
              ),
              Text(item['date'], style: AppTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(item['title'], style: AppTheme.titleLarge.copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(item['content'], style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.picture_as_pdf, color: Colors.white38, size: 20),
              const SizedBox(width: 8),
              Text('Attachment.pdf', style: AppTheme.labelSmall),
              const Spacer(),
              Switch(value: false, onChanged: (v){}, activeColor: AppTheme.neonGreen),
            ],
          ),
        ],
      ),
    );
  }
}
