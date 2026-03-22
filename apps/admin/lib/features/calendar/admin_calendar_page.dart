import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:table_calendar/table_calendar.dart';

class AdminCalendarPage extends StatefulWidget {
  const AdminCalendarPage({super.key});

  @override
  State<AdminCalendarPage> createState() => _AdminCalendarPageState();
}

class _AdminCalendarPageState extends State<AdminCalendarPage> {
  late Databases _db;
  late Account _account;
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _classes = [];
  bool _isLoading = true;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _myProfileId;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _init();
  }

  Future<void> _init() async {
    try {
      final user = await _account.get();
      final pRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (pRes.documents.isNotEmpty) _myProfileId = pRes.documents.first.$id;
    } catch (_) {}

    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(100)],
      );
      _classes = res.documents.map((d) => {'id': d.$id, 'name': d.data['name'] ?? 'Class'}).toList();
    } catch (_) {}

    await _fetchEvents();
  }

  Future<void> _fetchEvents() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.academicEventsCollection,
        queries: [Query.limit(200), Query.orderAsc('event_date')],
      );
      final all = res.documents.map((d) => {
        'id': d.$id,
        'title': d.data['title'] ?? '',
        'description': d.data['description'] ?? '',
        'event_date': d.data['event_date'],
        'type': d.data['type'] ?? 'event',
        'class_id': d.data['class_id'],
        'created_by': d.data['created_by'],
      }).toList();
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

  Future<void> _showAddEditDialog({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final descCtrl = TextEditingController(text: existing?['description'] ?? '');
    DateTime pickedDate = existing?['event_date'] != null
        ? DateTime.parse(existing!['event_date']).toLocal()
        : (_selectedDay ?? DateTime.now());
    String pickedType = existing?['type'] ?? 'event';
    String? pickedClassId = existing?['class_id'];

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Icon(existing == null ? Icons.add_circle : Icons.edit, color: AppTheme.adminPrimary),
            const SizedBox(width: 10),
            Text(existing == null ? 'Add Event' : 'Edit Event', style: const TextStyle(color: Colors.white)),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: titleCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Event Title *',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.adminPrimary)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                style: const TextStyle(color: Colors.white),
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx, initialDate: pickedDate,
                    firstDate: DateTime(2025), lastDate: DateTime(2030),
                  );
                  if (d != null) setS(() => pickedDate = d);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    const Icon(Icons.calendar_today, color: AppTheme.adminPrimary, size: 18),
                    const SizedBox(width: 10),
                    Text('${pickedDate.day}/${pickedDate.month}/${pickedDate.year}', style: const TextStyle(color: Colors.white)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: pickedType,
                dropdownColor: AppTheme.backgroundDark,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Event Type',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
                items: const [
                  DropdownMenuItem(value: 'event', child: Text('📅 Event (All Classes)')),
                  DropdownMenuItem(value: 'exam', child: Text('📝 Exam')),
                  DropdownMenuItem(value: 'holiday', child: Text('🏖️ Holiday')),
                  DropdownMenuItem(value: 'deadline', child: Text('⏰ Deadline')),
                  DropdownMenuItem(value: 'meeting', child: Text('👥 Meeting (Staff)')),
                  DropdownMenuItem(value: 'other', child: Text('📌 Other')),
                ],
                onChanged: (v) => setS(() => pickedType = v ?? 'event'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                value: pickedClassId,
                dropdownColor: AppTheme.backgroundDark,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Class (optional — leave blank for all)',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('🌐 All Classes')),
                  ..._classes.map((c) => DropdownMenuItem<String?>(value: c['id'], child: Text(c['name']))),
                ],
                onChanged: (v) => setS(() => pickedClassId = v),
              ),
            ]),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, 'save');
              },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    if (result == 'delete' && existing != null) {
      try {
        await _db.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.academicEventsCollection,
          documentId: existing['id'],
        );
        _fetchEvents();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
      return;
    }

    if (result == 'save') {
      try {
        final data = {
          'title': titleCtrl.text.trim(),
          'description': descCtrl.text.trim(),
          'event_date': pickedDate.toUtc().toIso8601String(),
          'type': pickedType,
          'created_by': _myProfileId,
          if (pickedClassId != null) 'class_id': pickedClassId,
        };
        if (existing == null) {
          await _db.createDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.academicEventsCollection,
            documentId: ID.unique(),
            data: data,
          );
        } else {
          await _db.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.academicEventsCollection,
            documentId: existing['id'],
            data: data,
          );
        }
        _fetchEvents();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(existing == null ? '✅ Event added!' : '✅ Event updated!'), backgroundColor: Colors.green),
        );
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'holiday': return Colors.greenAccent;
      case 'exam': return Colors.redAccent;
      case 'deadline': return Colors.orangeAccent;
      case 'meeting': return Colors.purpleAccent;
      case 'event': return AppTheme.adminPrimary;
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
    final upcoming = _events.where((e) {
      if (e['event_date'] == null) return false;
      try { return DateTime.parse(e['event_date']).isAfter(DateTime.now().subtract(const Duration(days: 1))); }
      catch (_) { return false; }
    }).take(30).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: AppTheme.adminPrimary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Event', style: TextStyle(color: Colors.white)),
      ),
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
                        decoration: BoxDecoration(color: AppTheme.adminPrimary.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.calendar_month, color: AppTheme.adminPrimary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('ACADEMIC CALENDAR', style: AppTheme.titleLarge, overflow: TextOverflow.ellipsis),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppTheme.adminPrimary.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                        child: const Text('ADMIN', style: TextStyle(color: AppTheme.adminPrimary, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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
                      onDaySelected: (sel, foc) => setState(() { _selectedDay = sel; _focusedDay = foc; }),
                      headerStyle: const HeaderStyle(
                        formatButtonVisible: false, titleCentered: true,
                        titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
                        rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
                      ),
                      calendarStyle: CalendarStyle(
                        defaultTextStyle: const TextStyle(color: Colors.white),
                        weekendTextStyle: const TextStyle(color: Colors.white60),
                        todayDecoration: BoxDecoration(color: AppTheme.adminPrimary, shape: BoxShape.circle),
                        selectedDecoration: BoxDecoration(color: AppTheme.adminPrimary.withOpacity(0.5), shape: BoxShape.circle),
                        markerDecoration: const BoxDecoration(color: Colors.orangeAccent, shape: BoxShape.circle),
                        outsideDaysVisible: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading
                      ? Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                      : _selectedDay != null && dayEvents.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.event_available, color: Colors.white24, size: 48),
                              const SizedBox(height: 8),
                              const Text('No events on this day', style: TextStyle(color: Colors.white38)),
                              const SizedBox(height: 16),
                              SpringButton(
                                onTap: () => _showAddEditDialog(),
                                child: GlassContainer(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                  borderRadius: BorderRadius.circular(16),
                                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.add, color: AppTheme.adminPrimary, size: 18),
                                    SizedBox(width: 6),
                                    Text('Add Event', style: TextStyle(color: AppTheme.adminPrimary)),
                                  ]),
                                ),
                              ),
                            ]))
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(children: [
                                    Text(
                                      _selectedDay != null ? 'Events on ${_formatDate(_selectedDay!.toIso8601String())}' : 'ALL UPCOMING EVENTS',
                                      style: AppTheme.labelSmall.copyWith(color: AppTheme.adminPrimary, letterSpacing: 1),
                                    ),
                                    const Spacer(),
                                    Text('${(_selectedDay != null ? dayEvents : upcoming).length} events', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                  ]),
                                ),
                                ...(_selectedDay != null ? dayEvents : upcoming).map((e) {
                                  final className = _classes.firstWhere(
                                    (c) => c['id'] == e['class_id'],
                                    orElse: () => {'name': 'All Classes'},
                                  )['name'];
                                  return GestureDetector(
                                    onTap: () => _showAddEditDialog(existing: e),
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: GlassContainer(
                                        padding: const EdgeInsets.all(16),
                                        borderRadius: BorderRadius.circular(20),
                                        child: Row(children: [
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: _colorForType(e['type'] ?? 'event').withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(color: _colorForType(e['type'] ?? 'event').withOpacity(0.3)),
                                            ),
                                            child: Icon(_iconForType(e['type'] ?? 'event'), color: _colorForType(e['type'] ?? 'event'), size: 24),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Text(e['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                            const SizedBox(height: 3),
                                            Text(_formatDate(e['event_date']), style: TextStyle(color: _colorForType(e['type'] ?? 'event'), fontSize: 12, fontWeight: FontWeight.w600)),
                                            Row(children: [
                                              const Icon(Icons.class_, color: Colors.white24, size: 12),
                                              const SizedBox(width: 4),
                                              Text(className ?? 'All Classes', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                            ]),
                                          ])),
                                          const Icon(Icons.edit_outlined, color: Colors.white24, size: 18),
                                        ]),
                                      ),
                                    ),
                                  );
                                }),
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
