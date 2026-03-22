import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// Providers
final _allAttendanceProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return [];
  return ref.watch(studentRepositoryProvider).getAttendanceRecords(user.$id);
});

final _subjectStatsProvider =
    FutureProvider<Map<String, Map<String, dynamic>>>((ref) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return {};
  return ref.watch(studentRepositoryProvider).getSubjectWiseAttendance(user.$id);
});

class AttendanceAnalogPage extends ConsumerStatefulWidget {
  const AttendanceAnalogPage({super.key});

  @override
  ConsumerState<AttendanceAnalogPage> createState() =>
      _AttendanceAnalogPageState();
}

class _AttendanceAnalogPageState extends ConsumerState<AttendanceAnalogPage>
    with SingleTickerProviderStateMixin {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(_allAttendanceProvider);
    final subjectStatsAsync = ref.watch(_subjectStatsProvider);

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                 TabBar(
                  controller: _tabController,
                  indicatorColor: AppTheme.neonCyan,
                  labelColor: AppTheme.neonCyan,
                  unselectedLabelColor: Colors.white38,
                  tabs: const [
                    Tab(icon: Icon(Icons.bar_chart, size: 18), text: 'Subjects'),
                    Tab(icon: Icon(Icons.calendar_month, size: 18), text: 'Calendar'),
                    Tab(icon: Icon(Icons.analytics, size: 18), text: 'Overview'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // --- TAB 1: Subject-wise (main view) ---
                      subjectStatsAsync.when(
                        loading: () => const Center(
                            child: CircularProgressIndicator(
                                color: AppTheme.neonCyan)),
                        error: (e, _) => Center(
                            child: Text('Error: $e',
                                style:
                                    const TextStyle(color: Colors.red))),
                        data: (stats) =>
                            _buildSubjectTab(stats),
                      ),
                      // --- TAB 2: Calendar view ---
                      recordsAsync.when(
                        loading: () => const Center(
                            child: CircularProgressIndicator(
                                color: AppTheme.neonCyan)),
                        error: (e, _) => Center(
                            child: Text('Error: $e',
                                style:
                                    const TextStyle(color: Colors.red))),
                        data: (records) =>
                            _buildCalendarTab(records),
                      ),
                      // --- TAB 3: Overall ---
                      recordsAsync.when(
                        loading: () => const Center(
                            child: CircularProgressIndicator(
                                color: AppTheme.neonCyan)),
                        error: (e, _) => Center(
                            child: Text('Error: $e',
                                style:
                                    const TextStyle(color: Colors.red))),
                        data: (records) =>
                            _buildOverviewTab(records),
                      ),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ATTENDANCE TRACKER',
                    style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.neonCyan, letterSpacing: 1.5)),
                Text('My Attendance',
                    style: AppTheme.titleLarge
                        .copyWith(color: Colors.white)),
              ],
            ),
          ),
          SpringButton(
            onTap: () {
              ref.invalidate(_allAttendanceProvider);
              ref.invalidate(_subjectStatsProvider);
            },
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── TAB 1: CALENDAR ─────────────────────

  Widget _buildCalendarTab(List<Map<String, dynamic>> records) {
    final selectedRecords = _getRecordsForDay(_selectedDay!, records);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildCalendar(records),
          const SizedBox(height: 16),
          // Selected day records
          Row(
            children: [
              const Icon(Icons.event_note, color: Colors.white54, size: 16),
              const SizedBox(width: 8),
              Text(
                DateFormat('EEEE, MMMM d, y').format(_selectedDay!),
                style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (selectedRecords.isEmpty)
            GlassContainer(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              borderRadius: BorderRadius.circular(16),
              child: const Column(
                children: [
                  Icon(Icons.event_busy, color: Colors.white24, size: 36),
                  SizedBox(height: 10),
                  Text('No attendance records for this date.',
                      style: TextStyle(color: Colors.white38)),
                ],
              ),
            )
          else
            ...selectedRecords.map((r) => _buildDayRecordCard(r)),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getRecordsForDay(
      DateTime day, List<Map<String, dynamic>> records) {
    return records.where((r) {
      try {
        final d = DateTime.parse(r['date'].toString()).toLocal();
        return d.year == day.year &&
            d.month == day.month &&
            d.day == day.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  Widget _buildCalendar(List<Map<String, dynamic>> records) {
    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(8),
      child: TableCalendar(
        firstDay: DateTime.utc(2024, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
        onDaySelected: (selected, focused) {
          setState(() {
            _selectedDay = selected;
            _focusedDay = focused;
          });
        },
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold),
          leftChevronIcon:
              Icon(Icons.chevron_left, color: Colors.white70),
          rightChevronIcon:
              Icon(Icons.chevron_right, color: Colors.white70),
        ),
        calendarStyle: CalendarStyle(
          defaultTextStyle:
              const TextStyle(color: Colors.white),
          weekendTextStyle:
              const TextStyle(color: Colors.white60),
          outsideTextStyle:
              const TextStyle(color: Colors.white24),
          todayDecoration: BoxDecoration(
            color: AppTheme.neonCyan.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.neonCyan, width: 2),
          ),
          todayTextStyle: const TextStyle(
              color: AppTheme.neonCyan, fontWeight: FontWeight.bold),
          selectedDecoration: BoxDecoration(
            color: AppTheme.neonCyan.withOpacity(0.8),
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
              color: Colors.black, fontWeight: FontWeight.bold),
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (ctx, date, _) {
            final dayRecs = _getRecordsForDay(date, records);
            if (dayRecs.isEmpty) return null;
            final hasAbsent = dayRecs.any((r) => r['status'] == 'absent');
            final allPresent = !hasAbsent;
            return Positioned(
              bottom: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (allPresent)
                    _dot(AppTheme.neonGreen)
                  else ...[
                    if (dayRecs.any((r) => r['status'] == 'present'))
                      _dot(Colors.orangeAccent),
                    _dot(Colors.redAccent),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 6,
      height: 6,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildDayRecordCard(Map<String, dynamic> record) {
    final isPresent = record['status'] == 'present';
    final color = isPresent ? AppTheme.neonGreen : Colors.redAccent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassContainer(
        padding: const EdgeInsets.all(14),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                  isPresent ? Icons.check_circle : Icons.cancel,
                  color: color,
                  size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(record['subject_name'] ?? 'Unknown Subject',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  Text(isPresent ? 'Present' : 'Absent',
                      style: TextStyle(color: color, fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isPresent ? 'PRESENT' : 'ABSENT',
                style: TextStyle(
                    color: color,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────── TAB 2: SUBJECTS ─────────────────────

  Widget _buildSubjectTab(Map<String, Map<String, dynamic>> stats) {
    if (stats.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.library_books_outlined,
                size: 64, color: Colors.white12),
            SizedBox(height: 12),
            Text('No subject attendance data yet.',
                style: TextStyle(color: Colors.white38, fontSize: 16)),
          ],
        ),
      );
    }

    final sorted = stats.values.toList()
      ..sort((a, b) => (a['percentage'] as double)
          .compareTo(b['percentage'] as double));

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // Quick summary banner
        _buildSubjectSummaryBanner(stats),
        const SizedBox(height: 16),
        Text('SUBJECT-WISE BREAKDOWN',
            style: AppTheme.labelSmall
                .copyWith(color: AppTheme.neonCyan, letterSpacing: 1.5)),
        const SizedBox(height: 12),
        ...sorted.map((s) => _buildSubjectCard(s)),
      ],
    );
  }

  Widget _buildSubjectSummaryBanner(
      Map<String, Map<String, dynamic>> stats) {
    final below75 =
        stats.values.where((s) => (s['percentage'] as double) < 0.75).length;
    final above75 =
        stats.values.where((s) => (s['percentage'] as double) >= 0.75).length;
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          _miniStat('${stats.length}', 'Subjects',
              Icons.book_outlined, Colors.white70),
          _divider(),
          _miniStat('$above75', 'Safe (≥75%)',
              Icons.check_circle_outline, AppTheme.neonGreen),
          _divider(),
          _miniStat('$below75', 'Low (<75%)',
              Icons.warning_amber_rounded, Colors.redAccent),
        ],
      ),
    );
  }

  Widget _miniStat(
      String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 18)),
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 9),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 40, color: Colors.white10);

  Widget _buildSubjectCard(Map<String, dynamic> s) {
    final pct = (s['percentage'] as double).clamp(0.0, 1.0);
    final pctPct = (pct * 100);
    final isLow = pct < 0.75;
    final isCritical = pct < 0.60;
    final color = isCritical
        ? Colors.redAccent
        : isLow
            ? Colors.orangeAccent
            : AppTheme.neonGreen;
    final canSkip = s['can_skip'] as int? ?? 0;
    final needsMore = s['needs_more'] as int? ?? 0;
    final total = s['total'] as int;
    final present = s['present'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s['name'] ?? 'Unknown',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${pctPct.toStringAsFixed(1)}%',
                    style: TextStyle(
                        color: color,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  Text('$present / $total classes',
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 10)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 10),
          // 75% threshold line indicator
          Stack(
            children: [
              Container(height: 2, color: Colors.white10),
              Positioned(
                left: (MediaQuery.of(context).size.width - 80) * 0.75,
                child: Container(
                  width: 2, height: 8,
                  color: Colors.white30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (pct >= 0.75 && canSkip > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.neonGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.neonGreen.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.airline_seat_recline_normal,
                      color: AppTheme.neonGreen, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'You can skip $canSkip more period${canSkip != 1 ? 's' : ''}',
                    style: const TextStyle(
                        color: AppTheme.neonGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else if (isLow)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded, color: color, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Attend $needsMore more class${needsMore != 1 ? 'es' : ''} to reach 75%',
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ───────────────────── TAB 3: OVERVIEW ─────────────────────

  Widget _buildOverviewTab(List<Map<String, dynamic>> records) {
    final total = records.length;
    final present = records.where((r) => r['status'] == 'present').length;
    final absent = total - present;
    final pct = total == 0 ? 0.0 : present / total;

    // Weekly data
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    // Monthly grouped
    final Map<String, Map<String, int>> monthlyStats = {};
    for (final r in records) {
      try {
        final d = DateTime.parse(r['date'].toString()).toLocal();
        final key = DateFormat('MMM yyyy').format(d);
        monthlyStats.putIfAbsent(key, () => {'present': 0, 'total': 0});
        monthlyStats[key]!['total'] = monthlyStats[key]!['total']! + 1;
        if (r['status'] == 'present') {
          monthlyStats[key]!['present'] = monthlyStats[key]!['present']! + 1;
        }
      } catch (_) {}
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall gauge card
          _buildOverallGauge(pct, present, absent, total),
          const SizedBox(height: 20),

          // Weekly row
          Text('THIS WEEK',
              style: AppTheme.labelSmall
                  .copyWith(color: AppTheme.neonCyan, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          _buildWeeklyRow(records, weekStart),
          const SizedBox(height: 20),

          // Monthly breakdown
          if (monthlyStats.isNotEmpty) ...[
            Text('MONTHLY BREAKDOWN',
                style: AppTheme.labelSmall
                    .copyWith(color: AppTheme.neonCyan, letterSpacing: 1.5)),
            const SizedBox(height: 12),
            ...monthlyStats.entries.map((e) =>
                _buildMonthCard(e.key, e.value['present']!,
                    e.value['total']!)),
          ],
        ],
      ),
    );
  }

  Widget _buildOverallGauge(
      double pct, int present, int absent, int total) {
    final color = pct >= 0.75
        ? AppTheme.neonGreen
        : pct >= 0.60
            ? Colors.orangeAccent
            : Colors.redAccent;
    return GlassContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(28),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined,
                  color: Colors.white54, size: 16),
              const SizedBox(width: 8),
              Text('OVERALL ATTENDANCE',
                  style: AppTheme.labelSmall
                      .copyWith(color: Colors.white54)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            width: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pct,
                  strokeWidth: 14,
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  strokeCap: StrokeCap.round,
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${(pct * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                          color: color,
                          fontSize: 34,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      pct >= 0.75 ? 'Safe ✓' : 'Low ⚠',
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statPill('$present', 'Present', AppTheme.neonGreen),
              _statPill('$absent', 'Absent', Colors.redAccent),
              _statPill('$total', 'Total', Colors.white70),
            ],
          ),
          if (pct < 0.75) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: Colors.redAccent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded,
                      color: Colors.redAccent, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Overall attendance is below 75%. You may face eligibility issues.',
                      style: const TextStyle(
                          color: Colors.redAccent, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statPill(String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ],
    );
  }

  Widget _buildWeeklyRow(
      List<Map<String, dynamic>> records, DateTime weekStart) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(7, (i) {
          final day = weekStart.add(Duration(days: i));
          final dayRecs = records.where((r) {
            try {
              final d = DateTime.parse(r['date'].toString()).toLocal();
              return d.year == day.year &&
                  d.month == day.month &&
                  d.day == day.day;
            } catch (_) {
              return false;
            }
          }).toList();
          final isToday = isSameDay(day, DateTime.now());
          final hasPresent = dayRecs.any((r) => r['status'] == 'present');
          final hasAbsent = dayRecs.any((r) => r['status'] == 'absent');
          final dotColor = dayRecs.isEmpty
              ? Colors.white12
              : (hasPresent && !hasAbsent)
                  ? AppTheme.neonGreen
                  : hasAbsent
                      ? Colors.redAccent
                      : Colors.orangeAccent;

          return Column(
            children: [
              Text(days[i],
                  style: TextStyle(
                      color: isToday ? AppTheme.neonCyan : Colors.white38,
                      fontSize: 10,
                      fontWeight: isToday
                          ? FontWeight.bold
                          : FontWeight.normal)),
              const SizedBox(height: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: isToday
                      ? Border.all(
                          color: AppTheme.neonCyan, width: 2)
                      : null,
                ),
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      color: dayRecs.isEmpty
                          ? Colors.white12
                          : Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dayRecs.isEmpty
                    ? '—'
                    : '${dayRecs.where((r) => r['status'] == 'present').length}/${dayRecs.length}',
                style: const TextStyle(
                    color: Colors.white38, fontSize: 9),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildMonthCard(String month, int present, int total) {
    final pct = total == 0 ? 0.0 : present / total;
    final color = pct >= 0.75
        ? AppTheme.neonGreen
        : pct >= 0.60
            ? Colors.orangeAccent
            : Colors.redAccent;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(month,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                const SizedBox(height: 4),
                Text('$present present out of $total classes',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${(pct * 100).toStringAsFixed(1)}%',
            style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
