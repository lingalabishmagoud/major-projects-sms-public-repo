import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

class TeacherAttendancePage extends StatefulWidget {
  const TeacherAttendancePage({super.key});

  @override
  State<TeacherAttendancePage> createState() => _TeacherAttendancePageState();
}

class _TeacherAttendancePageState extends State<TeacherAttendancePage>
    with TickerProviderStateMixin {
  late final Client _client;
  late final Databases _databases;

  // Teacher info
  String? _teacherId;
  String? _teacherName;

  // Classes this teacher teaches
  List<Map<String, dynamic>> _myClasses = [];
  String? _selectedClassId;
  String? _selectedCsId;

  Map<String, dynamic>? get _selectedClass {
    if (_selectedClassId == null) return null;
    try {
      return _myClasses.firstWhere((c) => c['class_id'] == _selectedClassId);
    } catch (_) { return null; }
  }

  Map<String, dynamic>? get _selectedSubject {
    if (_selectedCsId == null) return null;
    final cls = _selectedClass;
    if (cls == null) return null;
    final subjects = (cls['subjects'] ?? []) as List;
    try {
      return subjects.firstWhere((s) => s['cs_id'] == _selectedCsId);
    } catch (_) { return null; }
  }

  // schedule
  Map<String, dynamic>? _activeScheduleSlot; // Todays slot for class+subject

  // QR / session state
  String? _activeSessionId;
  String _currentToken = '';
  Timer? _qrRefreshTimer;
  Timer? _countdownTimer;
  int _secondsLeft = 30;
  bool _sessionActive = false;

  // Students + manual attendance
  List<Map<String, dynamic>> _enrolledStudents = [];
  // studentId -> present/absent
  Map<String, bool> _manualAttendance = {};
  // student IDs who scanned QR
  Set<String> _qrAttendedIds = {};

  bool _isLoading = true;
  String? _statusError;

  // Tabs
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(_client);
    _init();
  }

  Future<void> _init() async {
    setState(() { _isLoading = true; });
    try {
      final account = Account(_client);
      final user = await account.get();

      // Profile document ID == Auth user $id (set by admin on user creation)
      // Self-registered teachers may not have a profile doc — handle gracefully
      String profileId = user.$id;
      try {
        final profileDoc = await _databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          documentId: user.$id,
        );
        _teacherName = profileDoc.data['full_name'] ?? user.name;
        profileId = profileDoc.$id;
      } catch (_) {
        // No profile doc found — use Auth account name
        _teacherName = user.name.isNotEmpty ? user.name : 'Teacher';
      }

      // Try to find a dedicated teacher record by profile_id
      try {
        final teacherResult = await _databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.teachersCollection,
          queries: [Query.equal('profile_id', profileId), Query.limit(1)],
        );
        _teacherId = teacherResult.documents.isNotEmpty
            ? teacherResult.documents.first.$id
            : profileId; // Use profile/user ID as fallback
      } catch (_) {
        _teacherId = profileId;
      }

      await _loadMyClasses();
    } catch (e) {
      _statusError = 'Could not load teacher info: $e';
    }
    if (mounted) setState(() { _isLoading = false; });
  }

  Future<void> _loadMyClasses() async {
    if (_teacherId == null) return;
    try {
      // Get all class_subjects where teacher_id is me
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('teacher_id', _teacherId!), Query.limit(300)],
      );
      final Set<String> classIds = {};
      final List<Map<String, dynamic>> classes = [];
      for (var doc in res.documents) {
        final cid = doc.data['class_id'];
        final sid = doc.data['subject_id'];
        if (cid != null && sid != null && !classIds.contains(cid)) {
          classIds.add(cid);
          // Get class name
          try {
            final classDoc = await _databases.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classesCollection,
              documentId: cid,
            );
            classes.add({
              'class_id': cid,
              'class_name': classDoc.data['name'] ?? cid,
              'cs_id': doc.$id,
              'subject_id': sid,
            });
          } catch (_) {}
        }
      }
      // Build unique classes list with all their subjects
      final Map<String, Map<String, dynamic>> classMap = {};
      for (var doc in res.documents) {
        final cid = doc.data['class_id'] as String?;
        final sid = doc.data['subject_id'] as String?;
        if (cid == null || sid == null) continue;
        if (!classMap.containsKey(cid)) {
          classMap[cid] = {'class_id': cid, 'class_name': '', 'subjects': []};
        }
        // get subject name
        try {
          final subDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: sid,
          );
          (classMap[cid]!['subjects'] as List).add({
            'cs_id': doc.$id,
            'subject_id': sid,
            'subject_name': subDoc.data['name'] ?? sid,
          });
        } catch (_) {}
      }
      // Fill class names
      for (var cid in classMap.keys) {
        try {
          final classDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classesCollection,
            documentId: cid,
          );
          classMap[cid]!['class_name'] = classDoc.data['name'] ?? cid;
        } catch (_) {}
      }
      setState(() {
        _myClasses = classMap.values.toList();
      });
      await _loadTodaysSchedule();
    } catch (e) {
      debugPrint('Error loading classes: $e');
    }
  }

  Future<void> _loadStudents(String classId) async {
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('role', 'student'),
          Query.limit(300),
        ],
      );
      if (mounted) {
        setState(() {
          _enrolledStudents = res.documents.map((d) => {
            'id': d.$id,
            'name': d.data['full_name'] ?? 'Unknown',
          }).toList();
          _manualAttendance = {for (var s in _enrolledStudents) s['id']: false};
        });
      }
    } catch (e) {
      debugPrint('Error loading students: $e');
    }
  }

  bool _isClassTimeNow() {
    // We enforce strictly that the current time is within a scheduled slot for this teacher and selected class/subject combinations.
    if (_todaysSchedule.isEmpty || _selectedClass == null || _selectedSubject == null) {
      return false; // Cannot verify schedule, or no schedule exists.
    }
    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    
    // Check if there is any schedule entry for today matching the class & subject where current time is between start_time and end_time
    // Since Appwrite time is often a string "09:00", we can do basic string comparison if formatted properly
    for (var slot in _todaysSchedule) {
      if (slot['class_id'] == _selectedClass!['class_id'] && slot['subject_id'] == _selectedSubject!['subject_id']) {
        final start = slot['start_time'].toString().substring(0, 5);
        final end = slot['end_time'] != null ? slot['end_time'].toString().substring(0, 5) : '23:59';
        if (timeStr.compareTo(start) >= 0 && timeStr.compareTo(end) <= 0) {
          return true; // Match found!
        }
      }
    }
    return false; // Either not class time or wrong class selection
  }

  List<Map<String, dynamic>> _todaysSchedule = [];

  Future<void> _loadTodaysSchedule() async {
    if (_teacherId == null) return;
    try {
      final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      final todayStr = days[DateTime.now().weekday - 1]; // 1 = Mon, 7 = Sun
      
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [
          Query.equal('teacher_id', _teacherId!),
          Query.equal('day_of_week', todayStr),
          Query.limit(10),
        ],
      );
      _todaysSchedule = res.documents.map((d) => d.data).toList();
    } catch (e) {
      debugPrint('Error loading schedule: $e');
    }
  }

  Future<void> _startAttendanceSession() async {
    if (_selectedClass == null || _selectedSubject == null) return;

    if (!_isClassTimeNow()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR attendance is only available during class time!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() { _sessionActive = true; _secondsLeft = 30; });

    // Create a session document
    final token = const Uuid().v4();
    _currentToken = token;
    final expiresAt = DateTime.now().add(const Duration(seconds: 30));

    try {
      _activeSessionId = const Uuid().v4();
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceSessionsCollection,
        documentId: _activeSessionId!,
        data: {
          'class_id': _selectedClass!['class_id'],
          'subject_id': _selectedSubject!['subject_id'],
          'teacher_id': _teacherId ?? '',
          'qr_token': token,
          'expires_at': expiresAt.toIso8601String(),
          'status': 'active',
        },
      );
    } catch (e) {
      debugPrint('Session create error: $e');
    }

    // Start 30-second countdown
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _secondsLeft = 30;
          _refreshQrToken();
        }
      });
    });

    // Listen to realtime attendance submissions
    _listenForScans();
  }

  void _listenForScans() {
    if (_activeSessionId == null) return;
    final realtime = Realtime(_client);
    realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.attendanceCollection}.documents',
    ]).stream.listen((event) {
      if (!mounted) return;
      final data = event.payload;
      if (data['session_id'] == _activeSessionId) {
        setState(() {
          _qrAttendedIds.add(data['student_id'] as String);
        });
      }
    });
  }

  Future<void> _refreshQrToken() async {
    final newToken = const Uuid().v4();
    _currentToken = newToken;
    final expiresAt = DateTime.now().add(const Duration(seconds: 30));

    if (_activeSessionId != null) {
      try {
        await _databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.attendanceSessionsCollection,
          documentId: _activeSessionId!,
          data: {
            'qr_token': newToken,
            'expires_at': expiresAt.toIso8601String(),
          },
        );
      } catch (e) {
        debugPrint('Token refresh error: $e');
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _stopSession() async {
    _qrRefreshTimer?.cancel();
    _countdownTimer?.cancel();
    if (_activeSessionId != null) {
      try {
        await _databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.attendanceSessionsCollection,
          documentId: _activeSessionId!,
          data: {'status': 'closed'},
        );
      } catch (_) {}
    }
    setState(() {
      _sessionActive = false;
      _activeSessionId = null;
      _currentToken = '';
    });
  }

  Future<void> _submitManualAttendance() async {
    if (_activeSessionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Start an attendance session first!'), backgroundColor: Colors.orange),
      );
      return;
    }

    int count = 0;
    for (var student in _enrolledStudents) {
      final sid = student['id'] as String;
      final isPresent = _manualAttendance[sid] ?? false;
      if (!_qrAttendedIds.contains(sid)) {
        // Only submit manual for those who didn't scan
        try {
          await _databases.createDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.attendanceCollection,
            documentId: const Uuid().v4(),
            data: {
              'session_id': _activeSessionId!,
              'student_id': sid,
              'class_id': _selectedClass!['class_id'],
              'subject_id': _selectedSubject!['subject_id'],
              'status': isPresent ? 'present' : 'absent',
              'manual': true,
            },
          );
          count++;
        } catch (e) {
          debugPrint('Manual attendance error: $e');
        }
      }
    }
    await _stopSession();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance submitted for $count students!'), backgroundColor: Colors.green),
      );
      setState(() {
        _qrAttendedIds.clear();
        _manualAttendance = {for (var s in _enrolledStudents) s['id']: false};
      });
    }
  }

  @override
  void dispose() {
    _qrRefreshTimer?.cancel();
    _countdownTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Attendance', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.teacherSecondary,
          labelColor: AppTheme.teacherSecondary,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: 'QR Attendance'),
            Tab(text: 'Manual'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
          : _statusError != null
              ? Center(child: Text(_statusError!, style: const TextStyle(color: Colors.red)))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildQrTab(),
                    _buildManualTab(),
                    _buildHistoryTab(),
                  ],
                ),
    );
  }

  Widget _buildQrTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Class & Subject Selectors
          _buildClassSubjectSelector(),
          const SizedBox(height: 24),

          // QR section
          if (_selectedClass != null && _selectedSubject != null) ...[
            if (!_sessionActive) ...[
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.teacherSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.qr_code, color: Colors.white),
                  label: const Text('Start QR Session', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  onPressed: () async {
                    await _loadStudents(_selectedClass!['class_id']);
                    await _startAttendanceSession();
                  },
                ),
              ),
            ] else ...[
              _buildQrDisplay(),
              const SizedBox(height: 16),
              _buildScannedList(),
              const SizedBox(height: 24),
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.stop_circle, color: Colors.white),
                  label: const Text('Stop Session', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  onPressed: _stopSession,
                ),
              ),
            ],
          ] else ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.class_outlined, size: 64, color: Colors.white24),
                    const SizedBox(height: 16),
                    Text('Select a class and subject\nto begin attendance', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 16)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClassSubjectSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Class', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          borderRadius: BorderRadius.circular(14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedClassId,
              dropdownColor: const Color(0xFF1E1E2E),
              hint: const Text('Choose class', style: TextStyle(color: Colors.white54)),
              style: const TextStyle(color: Colors.white),
              isExpanded: true,
              items: _myClasses.map<DropdownMenuItem<String>>((c) => DropdownMenuItem<String>(
                value: c['class_id'] as String,
                child: Text(c['class_name'] ?? 'Class'),
              )).toList(),
              onChanged: _sessionActive ? null : (String? val) {
                setState(() {
                  _selectedClassId = val;
                  _selectedCsId = null;
                  _qrAttendedIds.clear();
                  _enrolledStudents.clear();
                });
              },
            ),
          ),
        ),
        if (_selectedClass != null) ...[
          const SizedBox(height: 16),
          Text('Select Subject', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            borderRadius: BorderRadius.circular(14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCsId,
                dropdownColor: const Color(0xFF1E1E2E),
                hint: const Text('Choose subject', style: TextStyle(color: Colors.white54)),
                style: const TextStyle(color: Colors.white),
                isExpanded: true,
                items: ((_selectedClass!['subjects'] ?? []) as List).map<DropdownMenuItem<String>>((s) => DropdownMenuItem<String>(
                  value: s['cs_id'] as String,
                  child: Text(s['subject_name'] ?? 'Subject'),
                )).toList(),
                onChanged: _sessionActive ? null : (val) {
                  setState(() {
                    _selectedCsId = val;
                    _qrAttendedIds.clear();
                  });
                },
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQrDisplay() {
    final qrData = 'sms_attendance:session=${_activeSessionId ?? ""}:token=$_currentToken';
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_selectedClass!['class_name'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                Text(_selectedSubject!['subject_name'] ?? '', style: const TextStyle(color: Colors.white60)),
              ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green)),
                child: const Text('LIVE', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 220,
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Countdown ring
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: _secondsLeft / 30,
                      strokeWidth: 4,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(_secondsLeft > 10 ? AppTheme.teacherSecondary : Colors.orange),
                    ),
                    Text('$_secondsLeft', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const Text('QR refreshes every\n30 seconds', style: TextStyle(color: Colors.white60, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScannedList() {
    if (_enrolledStudents.isEmpty) return const SizedBox();
    final scanned = _enrolledStudents.where((s) => _qrAttendedIds.contains(s['id'])).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Scanned In', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.teacherSecondary.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
              child: Text('$scanned / ${_enrolledStudents.length}', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...(_enrolledStudents.map((s) {
          final attended = _qrAttendedIds.contains(s['id']);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassContainer(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              borderRadius: BorderRadius.circular(12),
              opacity: attended ? 0.2 : 0.05,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: attended ? Colors.green.withOpacity(0.3) : Colors.white10,
                    child: Text((s['name'] as String)[0], style: TextStyle(color: attended ? Colors.green : Colors.white54)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(s['name'], style: const TextStyle(color: Colors.white))),
                  Icon(attended ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: attended ? Colors.green : Colors.white24, size: 20),
                ],
              ),
            ),
          );
        }).toList()),
      ],
    );
  }

  Widget _buildManualTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          if (_enrolledStudents.isEmpty) ...[
            if (_selectedClass != null) ...[
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text('Load Students', style: TextStyle(color: Colors.white)),
                onPressed: () => _loadStudents(_selectedClass!['class_id']),
              ),
            ] else ...[
              const Text('Please select a class from QR tab first.', style: TextStyle(color: Colors.white54)),
            ],
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Students: ${_enrolledStudents.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '${_manualAttendance.values.where((v) => v).length} Present',
                  style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: _enrolledStudents.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final s = _enrolledStudents[i];
                  final sid = s['id'] as String;
                  final qrScanned = _qrAttendedIds.contains(sid);
                  final isPresent = _manualAttendance[sid] ?? false;
                  return GlassContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    borderRadius: BorderRadius.circular(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white10,
                          child: Text((s['name'] as String)[0], style: const TextStyle(color: Colors.white)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              if (qrScanned) const Text('QR Scanned ✓', style: TextStyle(color: Colors.green, fontSize: 11)),
                            ],
                          ),
                        ),
                        if (qrScanned)
                          const Icon(Icons.qr_code, color: Colors.green, size: 20)
                        else
                          Switch(
                            value: isPresent,
                            activeColor: AppTheme.teacherSecondary,
                            inactiveThumbColor: Colors.redAccent,
                            inactiveTrackColor: Colors.red.withOpacity(0.3),
                            onChanged: (val) => setState(() => _manualAttendance[sid] = val),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.teacherSecondary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.check_circle, color: Colors.white),
                label: const Text('Submit Attendance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                onPressed: _submitManualAttendance,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_selectedClass == null || _selectedSubject == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_edu, size: 64, color: Colors.white24),
              SizedBox(height: 16),
              Text(
                'Select a class and subject\nin the QR tab to view history',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    final subjectId = _selectedSubject!['subject_id'] as String;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('subject_id', subjectId),
          Query.equal('class_id', _selectedClass!['class_id']),
          Query.orderDesc('date'),
          Query.limit(500),
        ],
      ).then((res) async {
        final List<Map<String, dynamic>> records = [];
        for (var doc in res.documents) {
          final data = doc.data;
          String studentName = 'Unknown';
          try {
            final profileRes = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.profilesCollection,
              queries: [Query.equal('\$id', data['student_id'] ?? ''), Query.limit(1)],
            );
            if (profileRes.documents.isNotEmpty) {
              studentName = profileRes.documents.first.data['full_name'] ?? 'Unknown';
            }
          } catch (_) {}
          records.add({
            'date': data['date'] ?? '',
            'status': data['status'] ?? 'absent',
            'studentName': studentName,
          });
        }
        return records;
      }),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        final records = snapshot.data ?? [];
        if (records.isEmpty) {
          return const Center(child: Text('No attendance records yet.', style: TextStyle(color: Colors.white54)));
        }

        // Group by date
        final Map<String, List<Map<String, dynamic>>> grouped = {};
        for (var r in records) {
          final date = r['date'] as String;
          grouped.putIfAbsent(date, () => []).add(r);
        }
        final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: sortedDates.length,
          itemBuilder: (context, i) {
            final date = sortedDates[i];
            final dayRecords = grouped[date]!;
            final presentCount = dayRecords.where((r) => r['status'] == 'present').length;
            final parsedDate = DateTime.tryParse(date) ?? DateTime.now();
            final dateStr = DateFormat('EEEE, MMM dd yyyy').format(parsedDate);

            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dateStr, style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
                      Text('$presentCount/${dayRecords.length} Present', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...dayRecords.map((r) {
                    final isPresent = r['status'] == 'present';
                    final isLate = r['status'] == 'late';
                    final color = isPresent ? Colors.green : isLate ? Colors.orange : Colors.redAccent;
                    final icon = isPresent ? Icons.check_circle : isLate ? Icons.schedule : Icons.cancel;
                    final label = isPresent ? 'Present' : isLate ? 'Late' : 'Absent';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: GlassContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: color.withOpacity(0.15),
                              child: Text((r['studentName'] as String).isNotEmpty ? (r['studentName'] as String)[0] : '?',
                                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(r['studentName'], style: const TextStyle(color: Colors.white))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icon, color: color, size: 14),
                                  const SizedBox(width: 4),
                                  Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
