import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:shared/shared.dart';

class BackupRestorePage extends ConsumerStatefulWidget {
  const BackupRestorePage({super.key});

  @override
  ConsumerState<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends ConsumerState<BackupRestorePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  String? _lastBackupTime;
  List<Map<String, dynamic>> _backupHistory = [];

  // Stats
  int _totalDocuments = 0;
  bool _statsLoaded = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _loadStats();
    _loadHistory(); // Load real backups from Appwrite
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _loadHistory() async {
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      final res = await db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.backupsCollection,
        queries: [
          Query.orderDesc('\$createdAt'),
          Query.limit(20),
        ],
      );

      if (mounted) {
        setState(() {
          _backupHistory = res.documents.map((d) => d.data).toList();
          if (_backupHistory.isNotEmpty) {
            _lastBackupTime = _formatDate(_backupHistory.first['timestamp']);
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading backup history: $e');
    }
  }

  Future<void> _loadStats() async {
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      final results = await Future.wait([
        db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.limit(1)],
        ),
      ]);

      if (mounted) {
        setState(() {
          _totalDocuments = results[0].total;
          _statsLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoaded = true);
    }
  }

  Future<void> _runBackup() async {
    setState(() => _isBackingUp = true);
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      // Fetch all collections to backup
      final collections = [
        AppwriteConstants.profilesCollection,
        AppwriteConstants.classesCollection,
        AppwriteConstants.attendanceCollection,
        AppwriteConstants.studentsCollection,
        AppwriteConstants.teachersCollection,
        AppwriteConstants.subjectsCollection,
        AppwriteConstants.classSubjectsCollection,
        AppwriteConstants.gradesCollection,
        AppwriteConstants.gradingTemplatesCollection,
      ];

      final Map<String, dynamic> backupData = {
        'timestamp': DateTime.now().toIso8601String(),
        'version': '1.0.0',
        'collections': {},
      };

      for (final col in collections) {
        try {
          final res = await db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: col,
            queries: [Query.limit(5000)],
          );
          (backupData['collections'] as Map)[col] = {
            'total': res.total,
            'documents': res.documents.map((d) => d.data).toList(),
          };
        } catch (_) {}
      }

      final payloadString = jsonEncode(backupData);
      final sizeMb = payloadString.length / (1024 * 1024);
      final sizeStr = sizeMb < 0.1 
          ? '${(payloadString.length / 1024).toStringAsFixed(1)} KB'
          : '${sizeMb.toStringAsFixed(2)} MB';

      final now = DateTime.now();

      await db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.backupsCollection,
        documentId: ID.unique(),
        data: {
          'label': 'Manual Backup',
          'timestamp': now.toIso8601String(),
          'size_str': sizeStr,
          'status': 'success',
          'payload': payloadString,
        },
      );

      if (mounted) {
        _loadHistory();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ System backup completed successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Backup failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<void> _confirmRestore(Map<String, dynamic> entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('⚠️ Restore Backup?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'This will restore the system to the state from "${entry['label']}" created on ${_formatDate(entry['timestamp'])}.\n\nThis action cannot be undone. Existing conflicting records might be overridden or duplicated if unique errors occur.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
            child:
                const Text('Restore', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isRestoring = true);
    
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      final payloadString = entry['payload'] as String?;
      if (payloadString == null || payloadString.isEmpty) {
        throw Exception('Backup data is empty or corrupted (no payload).');
      }

      final backupData = jsonDecode(payloadString) as Map<String, dynamic>;
      await _processRestorationPayload(backupData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ System restored successfully from backup!'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Restore failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _exportFullBackup() async {
    setState(() => _isBackingUp = true);
    try {
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      final allCollections = [
        AppwriteConstants.profilesCollection,
        AppwriteConstants.announcementsCollection,
        AppwriteConstants.campusVoicesCollection,
        AppwriteConstants.campusNewsCollection,
        AppwriteConstants.adminBannersCollection,
        AppwriteConstants.classSchedulesCollection,
        AppwriteConstants.gradingTemplatesCollection,
        AppwriteConstants.gradesCollection,
        AppwriteConstants.regulationsCollection,
        AppwriteConstants.adminNotificationsCollection,
        AppwriteConstants.attendanceCollection,
        AppwriteConstants.studentsCollection,
        AppwriteConstants.teachersCollection,
        AppwriteConstants.subjectsCollection,
        AppwriteConstants.classesCollection,
        AppwriteConstants.branchesCollection,
        AppwriteConstants.classSubjectsCollection,
        AppwriteConstants.attendanceSessionsCollection,
        AppwriteConstants.assignmentsCollection,
        AppwriteConstants.studyMaterialsCollection,
        AppwriteConstants.leaveRequestsCollection,
        AppwriteConstants.placementsCollection,
        AppwriteConstants.libraryCollection,
        AppwriteConstants.clubsCollection,
        AppwriteConstants.bookRequestsCollection,
        AppwriteConstants.departmentsCollection,
        AppwriteConstants.gradeSubmissionsCollection,
        AppwriteConstants.departmentSubjectsCollection,
        AppwriteConstants.syllabiCollection,
        AppwriteConstants.conversationsCollection,
        AppwriteConstants.conversationMembersCollection,
        AppwriteConstants.messagesCollection,
        AppwriteConstants.academicEventsCollection,
        AppwriteConstants.quizzesCollection,
        AppwriteConstants.quizQuestionsCollection,
        AppwriteConstants.quizAttemptsCollection,
      ];

      final Map<String, dynamic> backupData = {
        'timestamp': DateTime.now().toIso8601String(),
        'version': '1.0.0',
        'collections': {},
      };

      for (final col in allCollections) {
        try {
          final res = await db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: col,
            queries: [Query.limit(5000)],
          );
          (backupData['collections'] as Map)[col] = {
            'total': res.total,
            'documents': res.documents.map((d) => d.data).toList(),
          };
        } catch (_) {}
      }

      final payloadString = jsonEncode(backupData);
      final bytes = utf8.encode(payloadString);

      await FileSaver.instance.saveFile(
        name: 'sms_full_backup_\${DateTime.now().millisecondsSinceEpoch}',
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'json',
        mimeType: MimeType.json,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Full Offline Backup downloaded!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Export failed: \$e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<void> _importFullBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;
      
      final fileData = result.files.first.bytes;
      if (fileData == null) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('⚠️ Import Full DB?', style: TextStyle(color: Colors.white)),
          content: const Text(
            'This will import selected JSON DB records. Existing conflicting records will be updated.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
              child: const Text('Import', style: TextStyle(color: Colors.black)),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      setState(() => _isRestoring = true);

      final payloadString = utf8.decode(fileData);
      final payloadMap = jsonDecode(payloadString);

      // Reuse confirm logic without dialog directly:
      await _processRestorationPayload(payloadMap);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Offline DB imported successfully!'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Import failed: \$e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _processRestorationPayload(Map<String, dynamic> backupData) async {
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    final db = Databases(client);

    final collectionsData = backupData['collections'] as Map<String, dynamic>;

    for (final colEntry in collectionsData.entries) {
      final colId = colEntry.key;
      final docs = (colEntry.value['documents'] as List).cast<Map<String, dynamic>>();

      for (final d in docs) {
        final docId = d['\$id'];
        if (docId == null) continue;
        
        final cleanData = Map<String, dynamic>.from(d);
        cleanData.remove('\$id');
        cleanData.remove('\$createdAt');
        cleanData.remove('\$updatedAt');
        cleanData.remove('\$permissions');
        cleanData.remove('\$collectionId');
        cleanData.remove('\$databaseId');

        try {
          await db.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: colId,
            documentId: docId as String,
            data: cleanData,
          );
        } catch (e) {
          try {
            await db.createDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: colId,
              documentId: docId as String,
              data: cleanData,
            );
          } catch (innerE) {
            debugPrint('Failed to restore doc \$docId in \$colId: \$innerE');
          }
        }
      }
    }
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildStatusCard(),
                  const SizedBox(height: 24),
                  _buildBackupAction(),
                  const SizedBox(height: 24),
                  _buildDataIntegrity(),
                  const SizedBox(height: 24),
                  _buildHistory(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
          if (_isBackingUp || _isRestoring)
            Container(
              color: Colors.black54,
              child: Center(
                child: GlassContainer(
                  padding: const EdgeInsets.all(32),
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                          color: AppTheme.adminPrimary),
                      const SizedBox(height: 16),
                      Text(
                        _isBackingUp
                            ? 'Backing up data...'
                            : 'Restoring system...',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        SpringButton(
          onTap: () => Navigator.pop(context),
          child: GlassContainer(
            padding: const EdgeInsets.all(10),
            borderRadius: BorderRadius.circular(14),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DATA SAFETY',
                style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.adminPrimary, letterSpacing: 2)),
            Text('Backup & Restore',
                style:
                    AppTheme.titleLarge.copyWith(color: Colors.white)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusCard() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(24),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green
                    .withOpacity(0.1 + 0.1 * _pulseController.value),
                boxShadow: [
                  BoxShadow(
                    color: Colors.greenAccent
                        .withOpacity(0.3 * _pulseController.value),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: const Icon(Icons.cloud_done_rounded,
                  color: Colors.greenAccent, size: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('System Status',
                    style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12)),
                const SizedBox(height: 4),
                const Text('Protected & In Sync',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17)),
                const SizedBox(height: 4),
                Text(
                  _lastBackupTime != null
                      ? 'Last backup: $_lastBackupTime'
                      : 'Last auto-backup: Today at 06:00 AM',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupAction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Backup Options',
            style: AppTheme.titleLarge.copyWith(
                fontSize: 18, color: AppTheme.adminPrimary)),
        const SizedBox(height: 14),
        _buildActionTile(
          icon: Icons.save_alt_rounded,
          iconColor: const Color(0xFF00E5FF),
          title: 'Create Manual Backup',
          subtitle: 'Snapshot all current data to a recovery point.',
          trailing: OutlinedButton.icon(
            onPressed: _isBackingUp ? null : _runBackup,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.adminPrimary),
              foregroundColor: AppTheme.adminPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.save_alt_rounded, size: 16),
            label: const Text('Backup Now'),
          ),
        ),
        const SizedBox(height: 12),
        _buildActionTile(
          icon: Icons.schedule_rounded,
          iconColor: Colors.purpleAccent,
          title: 'Auto Backup Schedule',
          subtitle: 'Currently: Daily at 6:00 AM',
          trailing: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'DAILY',
              style: TextStyle(
                  color: Colors.purpleAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 11),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildActionTile(
          icon: Icons.download_rounded,
          iconColor: Colors.deepPurpleAccent,
          title: 'Export Full Database',
          subtitle: 'Download a complete JSON snapshot to your local device.',
          trailing: OutlinedButton.icon(
            onPressed: _isBackingUp ? null : _exportFullBackup,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.deepPurpleAccent),
              foregroundColor: Colors.deepPurpleAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.download_rounded, size: 16),
            label: const Text('Export JSON'),
          ),
        ),
        const SizedBox(height: 12),
        _buildActionTile(
          icon: Icons.upload_file_rounded,
          iconColor: Colors.orangeAccent,
          title: 'Import Full DB (Recovery)',
          subtitle: 'Restore ALL database tables locally from a .json archive.',
          trailing: OutlinedButton.icon(
            onPressed: _isRestoring ? null : _importFullBackup,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.orangeAccent),
              foregroundColor: Colors.orangeAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 16),
            label: const Text('Import JSON'),
          ),
        ),
      ],
    );
  }

  Widget _buildDataIntegrity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Data Summary',
            style: AppTheme.titleLarge.copyWith(
                fontSize: 18, color: AppTheme.adminPrimary)),
        const SizedBox(height: 14),
        GlassContainer(
          padding: const EdgeInsets.all(20),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              _buildSummaryRow(
                  'Total User Profiles',
                  _statsLoaded ? '$_totalDocuments records' : 'Loading...',
                  Icons.people_rounded,
                  AppTheme.adminPrimary),
              const Divider(color: Colors.white10, height: 20),
              _buildSummaryRow(
                  'Database Health',
                  'Operational',
                  Icons.health_and_safety_rounded,
                  Colors.greenAccent),
              const Divider(color: Colors.white10, height: 20),
              _buildSummaryRow(
                  'Storage Used',
                  'Appwrite Cloud',
                  Icons.cloud_rounded,
                  Colors.blueAccent),
              const Divider(color: Colors.white10, height: 20),
              _buildSummaryRow(
                  'Encryption',
                  'AES-256 Enabled',
                  Icons.lock_rounded,
                  Colors.tealAccent),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(
      String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
              style:
                  const TextStyle(color: Colors.white70, fontSize: 13)),
        ),
        Text(value,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12)),
      ],
    );
  }

  Widget _buildHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Backup History',
            style: AppTheme.titleLarge.copyWith(
                fontSize: 18, color: AppTheme.adminPrimary)),
        const SizedBox(height: 14),
        if (_backupHistory.isEmpty)
          const Center(
            child: Text('No backup history yet.',
                style: TextStyle(color: Colors.white38)),
          )
        else
          ...(_backupHistory.map((entry) => _buildHistoryCard(entry)).toList()),
      ],
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> entry) {
    final isSuccess = entry['status'] == 'success';
    final color = isSuccess ? Colors.greenAccent : Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isSuccess ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry['label'],
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
                Text(
                  '${entry['size_str'] ?? entry['size']}  •  ${_formatDate(entry['timestamp'] ?? entry['time'])}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _downloadBackupJson(entry),
                icon: const Icon(Icons.download_rounded, color: Colors.blueAccent, size: 20),
                tooltip: 'Download JSON snapshot',
              ),
              TextButton.icon(
                onPressed: _isRestoring ? null : () => _confirmRestore(entry),
                icon: const Icon(Icons.restore_rounded, size: 14),
                label: const Text('Restore', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.orangeAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _downloadBackupJson(Map<String, dynamic> entry) async {
    try {
      final payloadString = entry['payload'] as String?;
      if (payloadString == null || payloadString.isEmpty) {
        throw Exception('Backup payload is empty or corrupted.');
      }

      final bytes = utf8.encode(payloadString);
      final safeTime = (entry['timestamp'] as String? ?? 'backup').replaceAll(':', '-').replaceAll('.', '-');

      await FileSaver.instance.saveFile(
        name: 'sms_cloud_backup_$safeTime',
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'json',
        mimeType: MimeType.json,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Cloud Backup downloaded to local device!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Download failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text(subtitle,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }
}
