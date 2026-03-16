import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

class TeacherTimetablePage extends ConsumerWidget {
  const TeacherTimetablePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    return userAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
      error: (_, __) => const Center(child: Text('Please log in')),
      data: (user) {
        if (user == null) return const Center(child: Text('Please log in'));
        return Scaffold(
          backgroundColor: AppTheme.backgroundDark,
          appBar: AppBar(
            title: const Text('My Timetable'),
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
          ),
          body: FutureBuilder<List<TimetableEntry>>(
            future: ref.read(teacherRepositoryProvider).getTimetable(user.$id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
              }
              final entries = snapshot.data ?? [];
              if (entries.isEmpty) return const Center(child: Text('No classes structured.', style: TextStyle(color: Colors.white54)));
              
              // Group entries by day of week
              Map<String, List<TimetableEntry>> grouped = {};
              for (var e in entries) {
                if (!grouped.containsKey(e.dayOfWeek)) {
                  grouped[e.dayOfWeek] = [];
                }
                grouped[e.dayOfWeek]!.add(e);
              }
              
              const weekDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
              int currentDayIdx = DateTime.now().weekday - 1;
              List<String> sortedDays = [
                ...weekDays.sublist(currentDayIdx),
                ...weekDays.sublist(0, currentDayIdx)
              ];
              
              List<String> daysWithClasses = sortedDays.where((d) => grouped.containsKey(d)).toList();

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: daysWithClasses.length,
                itemBuilder: (context, idx) {
                   String day = daysWithClasses[idx];
                   List<TimetableEntry> dayEntries = grouped[day]!;
                   
                   return Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Padding(
                         padding: const EdgeInsets.symmetric(vertical: 12),
                         child: Text(day.toUpperCase(), style: AppTheme.titleLarge.copyWith(color: AppTheme.teacherSecondary)),
                       ),
                       ...List.generate(dayEntries.length, (index) {
                          return _buildTimelineCard(dayEntries[index], index == dayEntries.length - 1);
                       }),
                     ],
                   );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTimelineCard(TimetableEntry entry, bool isLast) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Text(
              entry.startTime,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            if (!isLast)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                width: 2,
                height: 60,
                color: Colors.white12,
              ),
            if (isLast)
              const SizedBox(height: 24),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              GlassContainer(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.subjectName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.people, size: 14, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text(entry.teacherName, style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.teacherSecondary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        entry.roomNumber,
                        style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}
