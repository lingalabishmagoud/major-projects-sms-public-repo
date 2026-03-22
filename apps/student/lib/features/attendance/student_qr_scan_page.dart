import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';

class StudentQrScanPage extends StatefulWidget {
  const StudentQrScanPage({super.key});

  @override
  State<StudentQrScanPage> createState() => _StudentQrScanPageState();
}

class _StudentQrScanPageState extends State<StudentQrScanPage> {
  late final Client _client;
  late final Databases _databases;

  String? _studentId;    // profile doc id
  String? _classId;      // class the student belongs to

  bool _isLoading = true;
  bool _scanning = true;
  bool _isProcessing = false;
  String? _message;
  bool _success = false;

  MobileScannerController? _scannerController;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(_client);
    _scannerController = MobileScannerController();
    _init();
  }

  Future<void> _init() async {
    try {
      final account = Account(_client);
      final user = await account.get();
      // First get profile
      try {
        final profileDoc = await _databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          documentId: user.$id,
        );
        _classId = profileDoc.data['class_id'];
        
        // Now get student doc ID
        final studentResp = await _databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.studentsCollection,
          queries: [Query.equal('profile_id', user.$id), Query.limit(1)],
        );
        
        if (studentResp.documents.isNotEmpty) {
           _studentId = studentResp.documents.first.$id;
        } else {
           _studentId = user.$id; // fallback
        }

      } catch (_) {
        _studentId = user.$id;
        _classId = null;
      }
    } catch (e) {
      debugPrint('Init error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _processBarcode(String rawValue) async {
    if (_isProcessing || !_scanning) return;
    setState(() { _isProcessing = true; _scanning = false; });
    _scannerController?.stop();

    // Validate format: sms_attendance:session=XXX:token=YYY
    if (!rawValue.startsWith('sms_attendance:')) {
      _showResult(false, 'Invalid QR code. This is not an attendance QR.');
      return;
    }

    try {
      final parts = rawValue.split(':');
      String? sessionId;
      String? token;
      for (var part in parts) {
        if (part.startsWith('session=')) sessionId = part.substring(8);
        if (part.startsWith('token=')) token = part.substring(6);
      }

      if (sessionId == null || token == null) {
        _showResult(false, 'Malformed QR code.');
        return;
      }

      // Fetch the session
      final sessionDoc = await _databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceSessionsCollection,
        documentId: sessionId,
      );

      final sessionData = sessionDoc.data;

      // 1. Check session is active
      if (sessionData['status'] != 'active') {
        _showResult(false, 'This attendance session has already closed.');
        return;
      }

      // 2. Check token matches
      if (sessionData['qr_token'] != token) {
        _showResult(false, 'QR code has expired. Please ask your teacher to show the current QR.');
        return;
      }

      // 3. Check token not expired
      final expiresAtStr = sessionData['expires_at'] as String?;
      if (expiresAtStr != null) {
        final expiresAt = DateTime.parse(expiresAtStr);
        if (DateTime.now().isAfter(expiresAt)) {
          _showResult(false, 'QR has expired. Refresh the QR and try again.');
          return;
        }
      }

      // 4. Check student belongs to this class
      final sessionClassId = sessionData['class_id'] as String?;
      if (_classId == null || _classId != sessionClassId) {
        _showResult(false, 'You are not enrolled in this class. Attendance not marked.');
        return;
      }

      // 5. Check student hasn't already submitted for this class today!
      final today = DateTime.now().toIso8601String().split('T')[0];
      final sessionSubjectId = sessionData['subject_id'] ?? '';
      
      final existing = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('class_id', sessionClassId!),
          Query.equal('subject_id', sessionSubjectId),
          Query.equal('date', today),
          Query.equal('student_id', _studentId!),
          Query.limit(1),
        ],
      );

      if (existing.documents.isNotEmpty) {
        final existingDoc = existing.documents.first;
        if (existingDoc.data['status'] == 'present') {
           _showResult(true, 'Attendance already marked for this class today!');
           return;
        } else {
           // Update absent to present
           await _databases.updateDocument(
             databaseId: AppwriteConstants.databaseId,
             collectionId: AppwriteConstants.attendanceCollection,
             documentId: existingDoc.$id,
             data: {
               'status': 'present',
               'manual': false,
               'session_id': sessionId,
             },
           );
           _showResult(true, '✅ Attendance updated successfully!');
           return;
        }
      }

      // 6. Submit attendance new record
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        documentId: const Uuid().v4(),
        data: {
          'session_id': sessionId,
          'student_id': _studentId!,
          'class_id': sessionClassId,
          'subject_id': sessionSubjectId,
          'status': 'present',
          'manual': false,
          'date': today,
        },
      );

      _showResult(true, '✅ Attendance marked successfully!');
    } catch (e) {
      _showResult(false, 'Error: ${e.toString()}');
    }
  }

  void _showResult(bool success, String msg) {
    if (mounted) {
      setState(() {
        _isProcessing = false;
        _message = msg;
        _success = success;
      });
    }
  }

  void _rescan() {
    setState(() {
      _scanning = true;
      _message = null;
      _isProcessing = false;
      _success = false;
    });
    _scannerController?.start();
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Scan Attendance QR', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _message != null
              ? _buildResultScreen()
              : _buildScannerScreen(),
    );
  }

  Widget _buildScannerScreen() {
    return Stack(
      children: [
        MobileScanner(
          controller: _scannerController,
          onDetect: (capture) {
            final barcode = capture.barcodes.firstOrNull;
            if (barcode != null && barcode.rawValue != null) {
              _processBarcode(barcode.rawValue!);
            }
          },
        ),
        // Overlay UI
        Positioned.fill(
          child: Column(
            children: [
              const Spacer(),
              Container(
                margin: const EdgeInsets.all(40),
                height: 250,
                width: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.studentPrimary, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.qr_code_scanner, color: Colors.white70, size: 32),
                    const SizedBox(height: 8),
                    const Text(
                      'Point camera at the QR code\ndisplayed by your teacher',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    if (_isProcessing) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(color: Colors.white),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (_success ? Colors.green : Colors.red).withOpacity(0.2),
                border: Border.all(color: _success ? Colors.green : Colors.red, width: 3),
              ),
              child: Icon(
                _success ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 80,
                color: _success ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              _success ? 'Success!' : 'Failed',
              style: TextStyle(
                color: _success ? Colors.green : Colors.red,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 40),
            if (!_success)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.studentPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                label: const Text('Try Again', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onPressed: _rescan,
              ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go Back', style: TextStyle(color: Colors.white54)),
            ),
          ],
        ),
      ),
    );
  }
}
