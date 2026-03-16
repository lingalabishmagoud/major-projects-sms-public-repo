import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final attendanceRecordsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return [];
  return ref.watch(studentRepositoryProvider).getAttendanceRecords(user.$id);
});

class AttendanceAnalogPage extends ConsumerStatefulWidget {
  const AttendanceAnalogPage({super.key});

  @override
  ConsumerState<AttendanceAnalogPage> createState() => _AttendanceAnalogPageState();
}

class _AttendanceAnalogPageState extends ConsumerState<AttendanceAnalogPage> {
  // We'll extract state directly inside build using ref.watch

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(attendanceRecordsProvider);

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: recordsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                    error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
                    data: (records) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCalendar(records),
                            const SizedBox(height: 24),
                            _buildPredictor(records),
                            const SizedBox(height: 32),
                            Text('RECENT ATTENDANCE', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 1.5)),
                            const SizedBox(height: 16),
                            _buildClassList(records),
                          ],
                        ),
                      );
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
          Text('SMART ATTENDANCE', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildCalendar(List<Map<String, dynamic>> records) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2025, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: DateTime.now(),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
              rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
            ),
            calendarStyle: const CalendarStyle(
              defaultTextStyle: TextStyle(color: Colors.white),
              weekendTextStyle: TextStyle(color: Colors.white60),
              todayDecoration: BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) {
                 final docDate = records.where((r) {
                   try {
                     final d = DateTime.parse(r['date'].toString());
                     return d.year == date.year && d.month == date.month && d.day == date.day;
                   } catch (_) { return false; }
                 }).toList();

                 if (docDate.isEmpty) return null;
                 
                 // If any absent, mark as red dot, else green dot
                 final hasAbsent = docDate.any((r) => r['status'] == 'absent');
                 return Positioned(bottom: 1, child: _buildDot(hasAbsent ? Colors.redAccent : AppTheme.neonGreen)); 
              },
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLegendItem(AppTheme.neonGreen, 'Present'),
              _buildLegendItem(Colors.redAccent, 'Absent'),
              _buildLegendItem(Colors.white38, 'Holiday'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildPredictor(List<Map<String, dynamic>> records) {
    // Calculate percentage
    int totalClasses = records.length;
    int presentClasses = records.where((r) => r['status'] == 'present').length;
    double percentage = totalClasses == 0 ? 0.0 : presentClasses / totalClasses;

    return GlassContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: AppTheme.neonPurple),
              const SizedBox(width: 12),
              Text('AI ANALYST', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonPurple)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Keep attending your classes to maintain a high streak!',
            style: AppTheme.titleLarge.copyWith(fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.white10,
            color: AppTheme.neonGreen,
            borderRadius: BorderRadius.circular(10),
            minHeight: 8,
          ),
          const SizedBox(height: 8),
          Text('Current: ${(percentage * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildClassList(List<Map<String, dynamic>> records) {
    if (records.isEmpty) {
      return const Center(child: Text('No attendance records found.', style: TextStyle(color: Colors.white70)));
    }
    
    // Show only the 5 most recent records
    final recentRecords = List<Map<String, dynamic>>.from(records);
    recentRecords.sort((a, b) {
       final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
       final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
       return dateB.compareTo(dateA);
    });

    return Column(
      children: recentRecords.take(5).map((item) {
        final isPresent = item['status'] == 'present';
        final subjectName = item['subject_name'] ?? 'Unknown Subject';
        final statusText = isPresent ? 'Present' : 'Absent';
        
        DateTime parsedDate = DateTime.tryParse(item['date'] ?? '') ?? DateTime.now();
        final timeString = DateFormat('MMM dd, yyyy').format(parsedDate);
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassContainer(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isPresent ? AppTheme.neonGreen.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPresent ? Icons.check : Icons.close,
                    color: isPresent ? AppTheme.neonGreen : Colors.red,
                    size: 20
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subjectName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(isPresent ? 'Attended' : 'Missed', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(timeString, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                     Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isPresent ? AppTheme.neonGreen.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(statusText, style: TextStyle(color: isPresent ? AppTheme.neonGreen : Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
