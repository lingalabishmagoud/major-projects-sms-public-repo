import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:intl/intl.dart';

final pendingTeacherLeavesProvider = FutureProvider<List<LeaveRequest>>((ref) async {
  return ref.watch(leaveRepositoryProvider).getPendingLeavesByRole('teacher');
});

final pendingStudentLeavesAdminProvider = FutureProvider<List<LeaveRequest>>((ref) async {
  return ref.watch(leaveRepositoryProvider).getPendingLeavesByRole('student');
});

class AdminLeavePage extends ConsumerStatefulWidget {
  const AdminLeavePage({super.key});

  @override
  ConsumerState<AdminLeavePage> createState() => _AdminLeavePageState();
}

class _AdminLeavePageState extends ConsumerState<AdminLeavePage> {

  void _updateLeaveStatus(String leaveId, String status, String role) async {
    try {
      await ref.read(leaveRepositoryProvider).updateLeaveStatus(leaveId: leaveId, status: status);
      if (role == 'teacher') {
        ref.invalidate(pendingTeacherLeavesProvider);
      } else {
        ref.invalidate(pendingStudentLeavesAdminProvider);
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Leave $status')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteLeave(String leaveId, String role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Leave Request', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this leave request?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref.read(leaveRepositoryProvider).deleteLeaveRequest(leaveId);
        if (role == 'teacher') {
          ref.invalidate(pendingTeacherLeavesProvider);
        } else {
          ref.invalidate(pendingStudentLeavesAdminProvider);
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Leave request deleted')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          title: const Text('Leave Requests'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            indicatorColor: AppTheme.adminPrimary,
            labelColor: AppTheme.adminPrimary,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'Staff Leave'),
              Tab(text: 'Student Leave'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildLeaveList(ref.watch(pendingTeacherLeavesProvider), 'teacher'),
            _buildLeaveList(ref.watch(pendingStudentLeavesAdminProvider), 'student'),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveList(AsyncValue<List<LeaveRequest>> asyncLeaves, String role) {
    return asyncLeaves.when(
      data: (leaves) {
        if (leaves.isEmpty) return Center(child: Text('No pending ${role} requests.', style: const TextStyle(color: Colors.white54)));
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          itemCount: leaves.length,
          separatorBuilder: (c, i) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final req = leaves[index];
            return _buildLeaveCard(req, role);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary)),
      error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
    );
  }

  Widget _buildLeaveCard(LeaveRequest req, String role) {
    // FIX: use proper string interpolation (no escaped $)
    final dateStr = "${DateFormat('MMM dd').format(req.startDate)} - ${DateFormat('MMM dd').format(req.endDate)}";

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(req.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white))),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                    tooltip: 'Delete',
                    onPressed: () => _deleteLeave(req.id, role),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: req.status == 'Approved' ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(req.status, style: TextStyle(
                      color: req.status == 'Approved' ? Colors.greenAccent : Colors.orangeAccent, 
                      fontWeight: FontWeight.bold, fontSize: 12,
                    )),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(req.reason, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Row(
             children: [
               const Icon(Icons.date_range, size: 14, color: Colors.white54),
               const SizedBox(width: 4),
               Text(dateStr, style: const TextStyle(color: AppTheme.adminPrimary)),
             ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _updateLeaveStatus(req.id, 'Rejected', role),
                child: const Text('Reject', style: TextStyle(color: Colors.redAccent)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _updateLeaveStatus(req.id, 'Approved', role),
                child: const Text('Approve', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
