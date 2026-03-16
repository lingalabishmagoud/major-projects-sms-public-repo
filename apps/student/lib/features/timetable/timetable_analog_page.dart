import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class TimetableAnalogPage extends ConsumerStatefulWidget {
  const TimetableAnalogPage({super.key});

  @override
  ConsumerState<TimetableAnalogPage> createState() => _TimetableAnalogPageState();
}

class _TimetableAnalogPageState extends ConsumerState<TimetableAnalogPage> {
  List<Map<String, dynamic>> _schedule = [];
  bool _isLoading = true;
  RealtimeSubscription? _subscription;
  late final Client _client;
  final String _currentDay = 'Monday'; // For demo, default to Monday
  Map<String, String> _subjectNames = {};
  Map<String, String> _teacherNames = {};

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadSchedule();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.classSchedulesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (mounted) _loadSchedule();
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final databases = Databases(_client);
      
      // Load current schedule
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [
          Query.equal('day_of_week', _currentDay),
          Query.orderAsc('start_time'),
        ],
      );
      
      final docs = response.documents.map((d) => d.data).toList();

      // Collect subject & teacher IDs to resolve names
      final Set<String> subjectIds = {};
      final Set<String> teacherIds = {};
      for (var s in docs) {
        if (s['subject_id'] != null) subjectIds.add(s['subject_id']);
        if (s['teacher_id'] != null) teacherIds.add(s['teacher_id']);
      }

      // Fetch subject names
      for (var sid in subjectIds) {
        if (!_subjectNames.containsKey(sid)) {
          try {
            final sub = await databases.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.subjectsCollection,
              documentId: sid,
            );
            _subjectNames[sid] = sub.data['name'] ?? 'Unknown Subject';
          } catch (_) { _subjectNames[sid] = 'Unknown Subject'; }
        }
      }

      // Fetch teacher names
      for (var tid in teacherIds) {
        if (!_teacherNames.containsKey(tid)) {
          try {
            final t = await databases.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.teachersCollection,
              documentId: tid,
            );
            final pId = t.data['profile_id'];
            if (pId != null) {
              final profile = await databases.getDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.profilesCollection,
                documentId: pId,
              );
              _teacherNames[tid] = profile.data['full_name'] ?? 'Unknown Teacher';
            } else {
              _teacherNames[tid] = 'Unknown Teacher';
            }
          } catch (_) { _teacherNames[tid] = 'Unknown Teacher'; }
        }
      }

      if (mounted) {
        setState(() {
          _schedule = docs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TODAY\'S ($_currentDay)', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 2)),
                    Text('TIMETABLE', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                  ],
                ),
                GestureDetector(
                  onTap: _loadSchedule,
                  child: GlassContainer(
                    padding: const EdgeInsets.all(12),
                    borderRadius: BorderRadius.circular(16),
                    child: const Icon(Icons.refresh, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
              : _schedule.isEmpty
                ? const Center(child: Text("No classes scheduled today.", style: TextStyle(color: Colors.white54)))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: _schedule.length,
                    itemBuilder: (context, index) {
                      final item = _schedule[index];
                      final isLast = index == _schedule.length - 1;
                      return _buildTimelineItem(item, isLast);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> item, bool isLast) {
    final subjectName = _subjectNames[item['subject_id']] ?? 'Subject';
    final teacherName = _teacherNames[item['teacher_id']] ?? 'Teacher';
    final startTime = item['start_time'] ?? '00:00';
    final endTime = item['end_time'] ?? '00:00';
    final room = item['room_number'] ?? 'TBA';
    // Just demo logic to display it beautifully
    final isBreak = subjectName.toLowerCase().contains('break');
    
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time Column
          SizedBox(
            width: 70,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(startTime, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(endTime, style: const TextStyle(color: Colors.white54, fontSize: 10)),
              ],
            ),
          ),
          
          // Line Column
          Container(
            width: 20,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isBreak ? Colors.orange : AppTheme.neonCyan,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.white24,
                    ),
                  ),
              ],
            ),
          ),
          
          // Card Column
          Expanded(
            child: Padding(
               padding: const EdgeInsets.only(bottom: 24),
               child: SpringButton(
                 child: GlassContainer(
                   padding: const EdgeInsets.all(16),
                   borderRadius: BorderRadius.circular(20),
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
                         children: [
                           Container(
                             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                             decoration: BoxDecoration(
                               color: isBreak ? Colors.orange.withOpacity(0.2) : AppTheme.neonCyan.withOpacity(0.2),
                               borderRadius: BorderRadius.circular(8),
                             ),
                             child: Text(isBreak ? 'Break' : 'Lecture', style: TextStyle(color: isBreak ? Colors.orange : AppTheme.neonCyan, fontSize: 10, fontWeight: FontWeight.bold)),
                           ),
                           Text(room, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                         ],
                       ),
                       const SizedBox(height: 8),
                       Text(subjectName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                       if (!isBreak) ...[
                         const SizedBox(height: 4),
                         Row(
                           children: [
                              const Icon(Icons.person, size: 14, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text(teacherName, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                           ],
                         ),
                       ]
                     ],
                   ),
                 ),
               ),
            ),
          ),
        ],
      ),
    );
  }
}
