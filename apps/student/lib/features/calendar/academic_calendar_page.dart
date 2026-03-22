import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:table_calendar/table_calendar.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Academic Calendar Page  (Student — read only)
// ─────────────────────────────────────────────────────────────────────────────
class AcademicCalendarPage extends ConsumerStatefulWidget {
  const AcademicCalendarPage({super.key});

  @override
  ConsumerState<AcademicCalendarPage> createState() => _AcademicCalendarPageState();
}

class _AcademicCalendarPageState extends ConsumerState<AcademicCalendarPage> {
  late Databases _db;
  List<Map<String, dynamic>> _events = [];
  bool _isLoading = true;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _myClassId;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _loadClassAndEvents();
  }

  Future<void> _loadClassAndEvents() async {
    try {
      final user = await Account(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId)).get();

      // Find class_id from profile
      try {
        final pDoc = await _db.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          documentId: user.$id,
        );
        _myClassId = pDoc.data['class_id']?.toString();
      } catch (_) {
        final pRes = await _db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('user_id', user.$id), Query.limit(1)],
        );
        if (pRes.documents.isNotEmpty) {
          _myClassId = pRes.documents.first.data['class_id']?.toString();
        }
      }
    } catch (_) {}
    await _fetchEvents();
  }

  Future<void> _fetchEvents() async {
    try {
      // Fetch global events (no class_id) + class-specific events
      final queries = [Query.limit(200), Query.orderAsc('event_date')];
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.academicEventsCollection,
        queries: queries,
      );
      final all = res.documents.map((d) => {
        'id': d.$id,
        'title': d.data['title'] ?? '',
        'description': d.data['description'] ?? '',
        'event_date': d.data['event_date'],
        'end_date': d.data['end_date'],
        'type': d.data['type'] ?? 'event',
        'class_id': d.data['class_id'],
      }).where((e) =>
        e['class_id'] == null || e['class_id'] == '' || e['class_id'] == _myClassId
      ).toList();

      if (mounted) setState(() { _events = all; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _eventsForDay(DateTime day) {
    return _events.where((e) {
      if (e['event_date'] == null) return false;
      try {
        final d = DateTime.parse(e['event_date']).toLocal();
        return d.year == day.year && d.month == day.month && d.day == day.day;
      } catch (_) { return false; }
    }).toList();
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'holiday': return Colors.greenAccent;
      case 'exam': return Colors.redAccent;
      case 'deadline': return Colors.orangeAccent;
      case 'meeting': return Colors.purpleAccent;
      case 'event': return AppTheme.neonCyan;
      default: return Colors.white54;
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'holiday': return Icons.beach_access;
      case 'exam': return Icons.quiz;
      case 'deadline': return Icons.timer;
      case 'meeting': return Icons.groups;
      case 'event': return Icons.celebration;
      default: return Icons.calendar_today;
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      final d = DateTime.parse(iso).toLocal();
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    final dayEvents = _selectedDay == null ? <Map<String, dynamic>>[] : _eventsForDay(_selectedDay!);
    final upcomingEvents = _events.where((e) {
      if (e['event_date'] == null) return false;
      try {
        return DateTime.parse(e['event_date']).isAfter(DateTime.now().subtract(const Duration(days: 1)));
      } catch (_) { return false; }
    }).take(10).toList();

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.calendar_month, color: AppTheme.neonCyan, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text('ACADEMIC CALENDAR', style: AppTheme.titleLarge, overflow: TextOverflow.ellipsis),
                      ),
                      const Spacer(),
                      SpringButton(
                        onTap: _fetchEvents,
                        child: const Icon(Icons.refresh, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Calendar widget
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(8),
                    borderRadius: BorderRadius.circular(24),
                    child: TableCalendar(
                      firstDay: DateTime.utc(2025, 1, 1),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                      eventLoader: _eventsForDay,
                      onDaySelected: (selected, focused) {
                        setState(() { _selectedDay = selected; _focusedDay = focused; });
                      },
                      headerStyle: const HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                        titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
                        rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
                      ),
                      calendarStyle: CalendarStyle(
                        defaultTextStyle: const TextStyle(color: Colors.white),
                        weekendTextStyle: const TextStyle(color: Colors.white60),
                        todayDecoration: const BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
                        selectedDecoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.5), shape: BoxShape.circle),
                        markerDecoration: const BoxDecoration(color: Colors.orangeAccent, shape: BoxShape.circle),
                        outsideDaysVisible: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Events list
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                      : _selectedDay != null && dayEvents.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.event_available, color: Colors.white24, size: 48),
                              const SizedBox(height: 8),
                              Text('No events on this day', style: TextStyle(color: Colors.white38)),
                            ]))
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(
                                    _selectedDay != null ? 'Events on ${_formatDate(_selectedDay!.toIso8601String())}' : 'UPCOMING EVENTS',
                                    style: AppTheme.labelSmall.copyWith(color: AppTheme.neonPurple, letterSpacing: 1),
                                  ),
                                ),
                                ...(_selectedDay != null ? dayEvents : upcomingEvents).map((e) => _EventCard(
                                  event: e,
                                  color: _colorForType(e['type'] ?? 'event'),
                                  icon: _iconForType(e['type'] ?? 'event'),
                                  formatDate: _formatDate,
                                )),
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
}

class _EventCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final Color color;
  final IconData icon;
  final String Function(String?) formatDate;

  const _EventCard({required this.event, required this.color, required this.icon, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    final desc = event['description']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3))),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 3),
                  Text(formatDate(event['event_date']), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(desc, style: const TextStyle(color: Colors.white54, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(
                (event['type'] ?? 'event').toString().toUpperCase(),
                style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
