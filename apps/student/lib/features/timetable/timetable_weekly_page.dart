import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/models/timetable_entry.dart';
import 'package:shared/src/repositories/student_repository_timetable.dart';

class TimetableWeeklyPage extends ConsumerStatefulWidget {
  const TimetableWeeklyPage({super.key});

  @override
  ConsumerState<TimetableWeeklyPage> createState() => _TimetableWeeklyPageState();
}

class _TimetableWeeklyPageState extends ConsumerState<TimetableWeeklyPage> {
  bool _isLoading = true;
  List<TimetableEntry> _schedule = [];
  final List<String> _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

  @override
  void initState() {
    super.initState();
    _loadTimetable();
  }

  Future<void> _loadTimetable() async {
    final userAsync = ref.read(currentUserProvider);
    final userId = userAsync.valueOrNull?.$id;
    if (userId != null) {
      final repo = ref.read(studentRepositoryProvider);
      final entries = await repo.getTimetable(userId);
      if (mounted) {
        setState(() {
          _schedule = entries;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                _buildClassInfo(),
                Expanded(
                  child: _buildScheduleMatrixView(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleMatrixView() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan));
    if (_schedule.isEmpty) return const Center(child: Text('No timetable available.', style: TextStyle(color: Colors.white54)));

    // Generate unique time columns from data
    final Map<String, Map<String, String>> timeKeyMap = {};
    for (var slot in _schedule) {
      final start = slot.startTime;
      final end = slot.endTime;
      if (start.isEmpty) continue;
      final key = '$start-$end';
      timeKeyMap[key] = {'start': start, 'end': end};
    }

    final sortedTimeKeys = timeKeyMap.keys.toList()..sort((a, b) {
      return timeKeyMap[a]!['start']!.compareTo(timeKeyMap[b]!['start']!);
    });

    final List<String> dayLabels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: GlassContainer(
              padding: EdgeInsets.zero,
              borderRadius: BorderRadius.circular(20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: DataTable(
                  horizontalMargin: 16,
                  columnSpacing: 24,
                  headingRowColor: MaterialStateProperty.all(AppTheme.neonCyan.withOpacity(0.1)),
                  dataRowColor: MaterialStateProperty.all(Colors.transparent),
                  dividerThickness: 1,
                  columns: [
                    const DataColumn(label: Text('DAY', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold))),
                    ...sortedTimeKeys.map((key) => DataColumn(
                      label: Text('${timeKeyMap[key]!['start']}\n${timeKeyMap[key]!['end']}', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 12))
                    )),
                  ],
                  rows: List.generate(_days.length, (rowIndex) {
                    final dayFull = _days[rowIndex];
                    final dayLabel = dayLabels[rowIndex];
                    return DataRow(
                      cells: [
                        DataCell(Text(dayLabel, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold))),
                        ...sortedTimeKeys.map((key) {
                          final start = timeKeyMap[key]!['start'];
                          final end = timeKeyMap[key]!['end'];
                          
                          // Find if this day has a slot with this start and end time
                          final slotList = _schedule.where(
                            (s) => s.dayOfWeek == dayFull && s.startTime == start && s.endTime == end
                          ).toList();
                          
                          bool hasClass = slotList.isNotEmpty;
                          String displayLabel = '';
                          String room = '';
                          if (hasClass) {
                            final slotData = slotList.first;
                            displayLabel = slotData.subjectName;
                            if (displayLabel.length > 8) displayLabel = displayLabel.substring(0, 8) + '..';
                            room = slotData.roomNumber;
                          }

                          return DataCell(
                            Container(
                              width: 80,
                              height: 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: hasClass ? AppTheme.neonCyan.withOpacity(0.1) : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: hasClass ? AppTheme.neonCyan.withOpacity(0.3) : Colors.transparent),
                              ),
                              child: hasClass 
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(displayLabel, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                      if (room.isNotEmpty)
                                        Text('Rm $room', style: const TextStyle(color: Colors.white54, fontSize: 9)),
                                    ],
                                  )
                                : const Text('-', style: TextStyle(color: Colors.white24)),
                            ),
                          );
                        }),
                      ]
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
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
          Text('WEEKLY SCHEDULE', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildClassInfo() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.neonCyan.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(Icons.info_outline, 'Live Sync', 'Timetable is updated automatically'),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.neonCyan, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10)),
          ],
        ),
      ],
    );
  }
}
