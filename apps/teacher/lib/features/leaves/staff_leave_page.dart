import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class StaffLeavePage extends StatelessWidget {
  const StaffLeavePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          title: const Text('Leave Management'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            indicatorColor: AppTheme.teacherSecondary,
            labelColor: AppTheme.teacherSecondary,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'My Leaves'),
              Tab(text: 'Student Requests'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildMyLeaves(),
            _buildStudentRequests(),
          ],
        ),
      ),
    );
  }

  Widget _buildMyLeaves() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          GlassContainer(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Casual Leave Balance', style: AppTheme.labelSmall),
                    const SizedBox(height: 8),
                    Text('14 Days', style: AppTheme.displayLarge.copyWith(color: Colors.greenAccent)),
                  ],
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherSecondary),
                  onPressed: () {},
                  child: const Text('Apply'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('No recent leave requests.', style: TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }

  Widget _buildStudentRequests() {
    final List<Map<String, dynamic>> requests = [
      {'name': 'Rahul Verma', 'id': 'B12', 'reason': 'Medical Emergency', 'dates': 'Feb 01 - Feb 03', 'status': 'Pending'},
      {'name': 'Anjali Gupta', 'id': 'A44', 'reason': 'Participating in Hackathon', 'dates': 'Feb 05', 'status': 'Pending'},
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: requests.length,
      separatorBuilder: (c, i) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final req = requests[index];
        return GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(req['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(req['id'], style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(req['reason'], style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.date_range, size: 14, color: Colors.white54),
                  const SizedBox(width: 4),
                  Text(req['dates'], style: const TextStyle(color: Colors.orangeAccent)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {},
                    child: const Text('Reject', style: TextStyle(color: Colors.redAccent)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {},
                    child: const Text('Approve', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
