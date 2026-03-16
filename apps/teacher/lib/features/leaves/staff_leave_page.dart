import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:intl/intl.dart';

final myLeavesProvider = FutureProvider.family<List<LeaveRequest>, String>((ref, userId) async {
  return ref.watch(leaveRepositoryProvider).getMyLeaves(userId);
});

final pendingStudentLeavesProvider = FutureProvider<List<LeaveRequest>>((ref) async {
  return ref.watch(leaveRepositoryProvider).getPendingLeavesByRole('student');
});

class StaffLeavePage extends ConsumerStatefulWidget {
  const StaffLeavePage({super.key});

  @override
  ConsumerState<StaffLeavePage> createState() => _StaffLeavePageState();
}

class _StaffLeavePageState extends ConsumerState<StaffLeavePage> {
  final _reasonController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _showApplyLeaveDialog({required String userId, required String userName, LeaveRequest? editingLeave}) {
    _reasonController.text = editingLeave?.reason ?? '';
    _startDate = editingLeave?.startDate;
    _endDate = editingLeave?.endDate;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.backgroundDark,
              title: Text(editingLeave == null ? 'Apply for Leave' : 'Edit Leave Request',
                  style: const TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _reasonController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      labelStyle: TextStyle(color: Colors.white70),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.teacherPrimary)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _startDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) setDialogState(() => _startDate = date);
                          },
                          icon: const Icon(Icons.date_range, color: AppTheme.teacherPrimary),
                          label: Text(
                            _startDate == null ? 'Start Date' : DateFormat('MMM dd').format(_startDate!),
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _startDate ?? DateTime.now(),
                              firstDate: _startDate ?? DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) setDialogState(() => _endDate = date);
                          },
                          icon: const Icon(Icons.date_range, color: AppTheme.teacherPrimary),
                          label: Text(
                            _endDate == null ? 'End Date' : DateFormat('MMM dd').format(_endDate!),
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherPrimary),
                  onPressed: () async {
                    if (_reasonController.text.isEmpty || _startDate == null || _endDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
                      return;
                    }
                    try {
                      if (editingLeave == null) {
                        await ref.read(leaveRepositoryProvider).createLeaveRequest(
                          userId: userId,
                          userName: userName,
                          role: 'teacher',
                          reason: _reasonController.text,
                          startDate: _startDate!,
                          endDate: _endDate!,
                        );
                      } else {
                        await ref.read(leaveRepositoryProvider).updateLeaveRequest(
                          leaveId: editingLeave.id,
                          reason: _reasonController.text,
                          startDate: _startDate!,
                          endDate: _endDate!,
                        );
                      }
                      if (mounted) {
                        Navigator.pop(context);
                        ref.invalidate(myLeavesProvider(userId));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(editingLeave == null ? 'Leave applied successfully' : 'Leave updated'),
                        ));
                      }
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  },
                  child: Text(editingLeave == null ? 'Submit' : 'Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _updateLeaveStatus(String leaveId, String status) async {
    try {
      await ref.read(leaveRepositoryProvider).updateLeaveStatus(leaveId: leaveId, status: status);
      ref.invalidate(pendingStudentLeavesProvider);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Leave $status')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteMyLeave(String leaveId, String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Leave Request', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this leave request?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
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
        ref.invalidate(myLeavesProvider(userId));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Leave request deleted')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          title: const Text('Leave Management'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            indicatorColor: AppTheme.teacherSecondary,
            labelColor: AppTheme.teacherSecondary,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'My Leaves'),
              Tab(text: 'Student Requests'),
            ],
          ),
        ),
        body: userAsync.when(
          data: (user) {
            if (user == null) {
              return const Center(child: Text("Not logged in", style: TextStyle(color: Colors.white)));
            }
            final userId = user.$id;
            final userName = user.name;
            return TabBarView(
              children: [
                _buildMyLeaves(userId: userId, userName: userName),
                _buildStudentRequests(),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
          error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
        ),
      ),
    );
  }

  Widget _buildMyLeaves({required String userId, required String userName}) {
    final myLeavesAsync = ref.watch(myLeavesProvider(userId));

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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.teacherSecondary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => _showApplyLeaveDialog(userId: userId, userName: userName),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: myLeavesAsync.when(
              data: (leaves) {
                if (leaves.isEmpty) {
                  return const Center(child: Text('No recent leave requests.', style: TextStyle(color: Colors.white54)));
                }
                return ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: leaves.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildLeaveCard(leaves[index], isMyLeave: true, userId: userId, userName: userName);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
              error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentRequests() {
    final pendingAsync = ref.watch(pendingStudentLeavesProvider);

    return pendingAsync.when(
      data: (leaves) {
        if (leaves.isEmpty) {
          return const Center(child: Text('No pending student requests.', style: TextStyle(color: Colors.white54)));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          itemCount: leaves.length,
          separatorBuilder: (c, i) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return _buildLeaveCard(leaves[index], isMyLeave: false);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
      error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
    );
  }

  Widget _buildLeaveCard(LeaveRequest req, {required bool isMyLeave, String? userId, String? userName}) {
    Color statusColor;
    if (req.status == 'Approved') {
      statusColor = Colors.greenAccent;
    } else if (req.status == 'Rejected') {
      statusColor = Colors.redAccent;
    } else {
      statusColor = Colors.orangeAccent;
    }

    final dateStr = "${DateFormat('MMM dd').format(req.startDate)} - ${DateFormat('MMM dd').format(req.endDate)}";
    final isPending = req.status == 'Pending';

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
                  if (isMyLeave && isPending && userId != null && userName != null) ...[
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                      tooltip: 'Edit',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _showApplyLeaveDialog(userId: userId, userName: userName, editingLeave: req),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      tooltip: 'Delete',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _deleteMyLeave(req.id, userId),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(req.status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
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
              Text(dateStr, style: const TextStyle(color: AppTheme.teacherSecondary)),
            ],
          ),
          if (!isMyLeave) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => _updateLeaveStatus(req.id, 'Rejected'),
                  child: const Text('Reject', style: TextStyle(color: Colors.redAccent)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _updateLeaveStatus(req.id, 'Approved'),
                  child: const Text('Approve', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
