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
  
  // Existing doc IDs to allow overriding/upserting
  Map<String, String> _existingAttendanceDocs = {};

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
          Query.equal('is_active', true),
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
    await _loadExistingAttendance();
  }

  Future<void> _loadExistingAttendance() async {
    if (_selectedClass == null || _selectedSubject == null) return;
    final today = DateTime.now().toIso8601String().split('T')[0];
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('class_id', _selectedClass!['class_id']),
          Query.equal('subject_id', _selectedSubject!['subject_id']),
          Query.equal('date', today),
          Query.limit(300),
        ],
      );
      if (mounted) {
        setState(() {
          for (var doc in res.documents) {
            final sid = doc.data['student_id'] as String;
            final status = doc.data['status'] as String;
            final isManual = doc.data['manual'] == true;
            _manualAttendance[sid] = (status == 'present');
            _existingAttendanceDocs[sid] = doc.$id;
            
            if (!isManual && status == 'present') {
              _qrAttendedIds.add(sid);
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading existing attendance: $e');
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
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: const Text('Outside Class Time', style: TextStyle(color: Colors.orange)),
          content: const Text('There is no scheduled slot for this subject right now. Do you still want to start an extra/makeup attendance session?', style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Start Anyway'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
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
      if (data['session_id'] == _activeSessionId && data['manual'] != true) {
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
    final today = DateTime.now().toIso8601String().split('T')[0];
    
    for (var student in _enrolledStudents) {
      final sid = student['id'] as String;
      final isPresent = _manualAttendance[sid] ?? false;
      final existingDocId = _existingAttendanceDocs[sid];

      try {
        if (existingDocId != null) {
          // Update existing attendance
          await _databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.attendanceCollection,
            documentId: existingDocId,
            data: {
              'status': isPresent ? 'present' : 'absent',
              'manual': true,
            },
          );
          count++;
        } else {
          // Create new record only for students who didn't scan QR
          if (!_qrAttendedIds.contains(sid)) {
            final newDocId = const Uuid().v4();
            await _databases.createDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.attendanceCollection,
              documentId: newDocId,
              data: {
                'session_id': _activeSessionId ?? '',
                'student_id': sid,
                'class_id': _selectedClass!['class_id'],
                'subject_id': _selectedSubject!['subject_id'],
                'status': isPresent ? 'present' : 'absent',
                'manual': true,
                'date': today,
              },
            );
            _existingAttendanceDocs[sid] = newDocId;
            count++;
          }
        }
      } catch (e) {
        debugPrint('Manual attendance error: $e');
      }
    }
    await _stopSession();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance synchronized for $count students!'), backgroundColor: Colors.green),
      );
      // We don't wipe _manualAttendance or _qrAttendedIds here 
      // so the teacher can continue editing if they reopen the tab in the same class hour.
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
    final className = _selectedClass!['class_name'] as String? ?? 'Class';
    final subjectName = _selectedSubject!['subject_name'] as String? ?? 'Subject';

    return FutureBuilder<Map<String, dynamic>>(
      future: _loadHistoryStats(subjectId, _selectedClass!['class_id'] as String),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }

        final data = snapshot.data ?? {};
        final sessions = data['sessions'] as List<Map<String, dynamic>>? ?? [];
        final studentStats = data['studentStats'] as Map<String, Map<String, dynamic>>? ?? {};
        final totalSessions = sessions.length;
        final avgPct = data['avgPct'] as double? ?? 0.0;
        final atRiskStudents = studentStats.values.where((s) => (s['pct'] as double) < 0.60).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Banner ──
            GlassContainer(
              padding: const EdgeInsets.all(18),
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.bar_chart, color: AppTheme.teacherSecondary, size: 18),
                    const SizedBox(width: 8),
                    Text('CLASS STATS — $className',
                        style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 1)),
                  ]),
                  const SizedBox(height: 4),
                  Text(subjectName, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _histMiniStat('$totalSessions', 'Sessions', Icons.event_note, Colors.white70),
                      Container(width: 1, height: 36, color: Colors.white10),
                      _histMiniStat('${(avgPct * 100).toStringAsFixed(1)}%', 'Avg Attendance',
                          Icons.percent, avgPct >= 0.75 ? AppTheme.neonGreen : Colors.orangeAccent),
                      Container(width: 1, height: 36, color: Colors.white10),
                      _histMiniStat('${atRiskStudents.length}', 'At Risk',
                          Icons.warning_amber_rounded, Colors.redAccent),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── At-Risk Students ──
            if (atRiskStudents.isNotEmpty) ...[
              Text('AT-RISK STUDENTS (< 60%)',
                  style: AppTheme.labelSmall.copyWith(color: Colors.redAccent, letterSpacing: 1.5)),
              const SizedBox(height: 10),
              ...atRiskStudents.map((s) {
                final pct = (s['pct'] as double) * 100;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.redAccent.withOpacity(0.2),
                        child: Text((s['name'] as String).isNotEmpty ? (s['name'] as String)[0] : '?',
                            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            Text('${s['present']}/${s['total']} classes attended',
                                style: const TextStyle(color: Colors.white38, fontSize: 11)),
                          ],
                        ),
                      ),
                      Text('${pct.toStringAsFixed(1)}%',
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],

            // ── Sessions by date ──
            Text('SESSIONS',
                style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 1.5)),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No attendance sessions yet.', style: TextStyle(color: Colors.white54)),
              ))
            else
              ...sessions.map((session) {
                final presentCount = session['present'] as int;
                final total = session['total'] as int;
                final pct = total == 0 ? 0.0 : presentCount / total;
                final color = pct >= 0.75
                    ? Colors.green
                    : pct >= 0.60
                        ? Colors.orangeAccent
                        : Colors.redAccent;
                final dateStr = session['dateStr'] as String;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [
                            const Icon(Icons.calendar_today, color: Colors.white54, size: 14),
                            const SizedBox(width: 6),
                            Text(dateStr, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                          ]),
                          Text('${(pct * 100).toStringAsFixed(1)}%',
                              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: Colors.white10,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _sessionStat('$presentCount', 'Present', Colors.green),
                          _sessionStat('${total - presentCount}', 'Absent', Colors.redAccent),
                          _sessionStat('$total', 'Total', Colors.white54),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 100),
          ],
        );
      },
    );
  }

  Widget _histMiniStat(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _sessionStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }

  /// Loads aggregated history: sessions grouped by date + per-student stats.
  Future<Map<String, dynamic>> _loadHistoryStats(String subjectId, String classId) async {
    final res = await _databases.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.attendanceCollection,
      queries: [
        Query.equal('subject_id', subjectId),
        Query.equal('class_id', classId),
        Query.orderDesc('\$createdAt'),
        Query.limit(1000),
      ],
    );

    // Build session groups (group by date string truncated to day)
    final Map<String, Map<String, int>> sessionMap = {};
    final Map<String, Map<String, dynamic>> studentMap = {};

    // Fetch student names in bulk
    final studentProfiles = await _databases.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.profilesCollection,
      queries: [
        Query.equal('class_id', classId),
        Query.equal('role', 'student'),
        Query.equal('is_active', true),
        Query.limit(300),
      ],
    );
    final profileMap = {
      for (var d in studentProfiles.documents) d.$id: d.data['full_name'] ?? 'Unknown'
    };

    // Now look up student doc id → profile id mapping
    final studentDocs = await _databases.listDocuments(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.studentsCollection,
      queries: [Query.limit(500)],
    );
    final studentProfileMap = {
      for (var d in studentDocs.documents) d.$id: d.data['profile_id'] as String? ?? ''
    };

    for (var doc in res.documents) {
      final data = doc.data;
      final rawDate = data['date']?.toString() ?? doc.$createdAt;
      String dayKey;
      try {
        dayKey = DateFormat('yyyy-MM-dd').format(DateTime.parse(rawDate).toLocal());
      } catch (_) {
        dayKey = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      }

      sessionMap.putIfAbsent(dayKey, () => {'present': 0, 'total': 0});
      sessionMap[dayKey]!['total'] = sessionMap[dayKey]!['total']! + 1;
      if (data['status'] == 'present') {
        sessionMap[dayKey]!['present'] = sessionMap[dayKey]!['present']! + 1;
      }

      // Per-student stats
      final studentId = data['student_id'] as String? ?? '';
      if (studentId.isNotEmpty) {
        final profileId = studentProfileMap[studentId] ?? '';
        final name = profileMap[profileId] ?? profileMap[studentId] ?? 'Unknown';
        studentMap.putIfAbsent(studentId, () => {
          'name': name,
          'present': 0,
          'total': 0,
          'pct': 0.0,
        });
        studentMap[studentId]!['total'] = (studentMap[studentId]!['total'] as int) + 1;
        if (data['status'] == 'present') {
          studentMap[studentId]!['present'] = (studentMap[studentId]!['present'] as int) + 1;
        }
      }
    }

    // Compute student percentages
    for (final s in studentMap.values) {
      final t = s['total'] as int;
      final p = s['present'] as int;
      s['pct'] = t == 0 ? 0.0 : p / t;
    }

    // Build sessions list sorted by date desc
    final sortedKeys = sessionMap.keys.toList()..sort((a, b) => b.compareTo(a));
    final sessions = sortedKeys.map((k) {
      final v = sessionMap[k]!;
      DateTime? parsed;
      try { parsed = DateTime.parse(k); } catch (_) {}
      return {
        'dateStr': parsed != null ? DateFormat('EEEE, MMM dd yyyy').format(parsed) : k,
        'present': v['present']!,
        'total': v['total']!,
      };
    }).toList();

    // Average attendance across all sessions
    final totalRecs = res.documents.length;
    final totalPresent = res.documents.where((d) => d.data['status'] == 'present').length;
    final avgPct = totalRecs == 0 ? 0.0 : totalPresent / totalRecs;

    return {
      'sessions': sessions,
      'studentStats': studentMap,
      'avgPct': avgPct,
    };
  }
}
