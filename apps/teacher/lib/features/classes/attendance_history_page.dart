import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared/shared.dart';

final attendanceHistoryProvider = FutureProvider.family<Map<String, List<Map<String, dynamic>>>, String>((ref, subjectId) async {
  final records = await ref.read(teacherRepositoryProvider).getAttendanceHistory(subjectId);
  
  // Group by date
  final Map<String, List<Map<String, dynamic>>> grouped = {};
  for (var rec in records) {
    final date = rec['date'] as String;
    if (!grouped.containsKey(date)) {
      grouped[date] = [];
    }
    grouped[date]!.add(rec);
  }
  
  // Sort dates descending
  final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
  final Map<String, List<Map<String, dynamic>>> sortedGrouped = {};
  for (var d in sortedDates) {
    sortedGrouped[d] = grouped[d]!;
  }
  return sortedGrouped;
});

class AttendanceHistoryPage extends ConsumerWidget {
  final String subjectId;
  final String subjectName;

  const AttendanceHistoryPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(attendanceHistoryProvider(subjectId));

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Attendance History'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
        data: (groupedRecords) {
          if (groupedRecords.isEmpty) {
            return const Center(child: Text('No attendance history found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: groupedRecords.length,
            itemBuilder: (context, index) {
              final date = groupedRecords.keys.elementAt(index);
              final records = groupedRecords[date]!;
              final parsedDate = DateTime.tryParse(date) ?? DateTime.now();
              final dateString = DateFormat('EEEE, MMM dd, yyyy').format(parsedDate);

              return _buildDateGroup(dateString, records);
            },
          );
        },
      ),
    );
  }

  Widget _buildDateGroup(String dateString, List<Map<String, dynamic>> records) {
    final int presentCount = records.where((r) => r['status'] == 'present').length;
    final int totalCount = records.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateString,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.teacherPrimary),
              ),
              Text(
                '$presentCount/$totalCount Present',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StyledCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (c, i) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final rec = records[index];
                final isPresent = rec['status'] == 'present';
                final isLate = rec['status'] == 'late';

                Color statusColor = Colors.red;
                String statusText = 'Absent';
                IconData statusIcon = Icons.cancel;

                if (isPresent) {
                  statusColor = Colors.green;
                  statusText = 'Present';
                  statusIcon = Icons.check_circle;
                } else if (isLate) {
                  statusColor = Colors.orange;
                  statusText = 'Late';
                  statusIcon = Icons.schedule;
                }

                return ListTile(
                  title: Text(rec['studentName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
