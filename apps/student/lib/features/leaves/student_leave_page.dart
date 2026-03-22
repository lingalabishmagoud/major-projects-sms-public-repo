import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:intl/intl.dart';

final studentMyLeavesProvider = FutureProvider.family<List<LeaveRequest>, String>((ref, userId) async {
  return ref.watch(leaveRepositoryProvider).getMyLeaves(userId);
});

class StudentLeavePage extends ConsumerStatefulWidget {
  const StudentLeavePage({super.key});

  @override
  ConsumerState<StudentLeavePage> createState() => _StudentLeavePageState();
}

class _StudentLeavePageState extends ConsumerState<StudentLeavePage> {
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
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.studentPrimary)),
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
                          icon: const Icon(Icons.date_range, color: AppTheme.studentPrimary),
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
                          icon: const Icon(Icons.date_range, color: AppTheme.studentPrimary),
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
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.studentPrimary),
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
                          role: 'student',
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
                        ref.invalidate(studentMyLeavesProvider(userId));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(editingLeave == null ? 'Leave applied successfully' : 'Leave updated successfully'),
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

  Future<void> _deleteLeave(String leaveId, String userId) async {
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
        ref.invalidate(studentMyLeavesProvider(userId));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Leave request deleted')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                // Header matching dashboard template
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.event_note, color: Colors.greenAccent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PORTAL',
                            style: AppTheme.labelSmall.copyWith(color: Colors.greenAccent, letterSpacing: 2),
                          ),
                          Text(
                            'LEAVE MANAGEMENT',
                            style: AppTheme.titleLarge.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: userAsync.when(
                    data: (user) {
                      if (user == null) {
                        return const Center(child: Text("Not logged in", style: TextStyle(color: Colors.white)));
                      }
                      final userId = user.$id;
                      final userName = user.name;
                      return _buildMyLeaves(userId: userId, userName: userName);
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.studentPrimary)),
                    error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyLeaves({required String userId, required String userName}) {
    final myLeavesAsync = ref.watch(studentMyLeavesProvider(userId));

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
                    Text('Leave Balance', style: AppTheme.labelSmall),
                    const SizedBox(height: 8),
                    Text('14 Days', style: AppTheme.displayLarge.copyWith(color: AppTheme.neonGreen)),
                  ],
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.studentPrimary,
                    foregroundColor: Colors.white,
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
                    return _buildLeaveCard(leaves[index], userId: userId, userName: userName);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.studentPrimary)),
              error: (e, s) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveCard(LeaveRequest req, {required String userId, required String userName}) {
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
                  if (isPending) ...[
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
                      onPressed: () => _deleteLeave(req.id, userId),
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
              Text(dateStr, style: const TextStyle(color: AppTheme.studentSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
