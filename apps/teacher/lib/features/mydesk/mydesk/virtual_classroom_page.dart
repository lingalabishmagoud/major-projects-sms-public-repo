import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'meeting_room_page.dart';

class VirtualClassroomPage extends StatelessWidget {
  const VirtualClassroomPage({super.key});

  @override
  Widget build(BuildContext context) {
    final liveClasses = [
      {'subject': 'Advanced Algorithms', 'host': 'Dr. Alan Smith', 'time': 'Live Now', 'participants': 45},
      {'subject': 'System Design', 'host': 'Prof. Grace', 'time': 'Starts in 10m', 'participants': 0},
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
                   child: ListView(
                     padding: const EdgeInsets.all(20),
                     children: [
                       _buildJoinCard(context),
                       const SizedBox(height: 24),
                       Text('ACTIVE SESSIONS', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan)),
                       const SizedBox(height: 16),
                       ...liveClasses.map((e) => _buildClassCard(e)).toList(),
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
          Text('VIRTUAL CLASSROOM', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildJoinCard(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          const Icon(Icons.video_call, size: 48, color: Colors.white),
          const SizedBox(height: 16),
          const Text('Enter Meeting Code', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
             padding: const EdgeInsets.symmetric(horizontal: 16),
             decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
             child: const TextField(
               style: TextStyle(color: Colors.white),
               decoration: InputDecoration(
                 hintText: 'e.g. abc-def-ghi',
                 hintStyle: TextStyle(color: Colors.white38),
                 border: InputBorder.none,
               ),
             ),
          ),
          const SizedBox(height: 16),
          SpringButton(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MeetingRoomPage(meetingId: 'abc-def-ghi'))),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: AppTheme.neonCyan, borderRadius: BorderRadius.circular(12)),
              child: const Center(child: Text('Join Meeting', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(Map<String, dynamic> data) {
    final isLive = data['time'] == 'Live Now';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(color: isLive ? Colors.redAccent : Colors.orange, shape: BoxShape.circle),
              child: const Icon(Icons.videocam, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data['subject'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('${data['host']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(data['time'], style: TextStyle(color: isLive ? Colors.redAccent : Colors.orange, fontWeight: FontWeight.bold)),
                 if(isLive) 
                   Text('${data['participants']} listening', style: const TextStyle(color: Colors.white38, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
