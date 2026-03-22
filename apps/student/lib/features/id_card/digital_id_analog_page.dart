import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:google_fonts/google_fonts.dart';

/// Updated Digital ID Card — shows real data + real QR code.
/// Only visible to the owner (navigated from their own profile tab).
class DigitalIdAnalogPage extends StatefulWidget {
  const DigitalIdAnalogPage({super.key});
  @override
  State<DigitalIdAnalogPage> createState() => _DigitalIdAnalogPageState();
}

class _DigitalIdAnalogPageState extends State<DigitalIdAnalogPage> {
  late Databases _db;
  late Account _account;
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _load();
  }

  Future<void> _load() async {
    try {
      final user = await _account.get();
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (res.documents.isNotEmpty && mounted) {
        final data = res.documents.first.data;
        final mergedProfile = Map<String, dynamic>.from(data)..['\$id'] = res.documents.first.$id;
        try {
          final classId = data['class_id'];
          if (classId != null && classId.toString().isNotEmpty) {
            final classRes = await _db.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classesCollection,
              documentId: classId,
            );
            mergedProfile['branch'] = classRes.data['branch'] ?? '';
            mergedProfile['year'] = classRes.data['year'];
            mergedProfile['semester'] = classRes.data['semester'];
          }
        } catch (_) {}
        setState(() { _profile = mergedProfile; _isLoading = false; });
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                SpringButton(
                  onTap: () => Navigator.pop(context),
                  child: GlassContainer(padding: const EdgeInsets.all(10), borderRadius: BorderRadius.circular(12),
                    child: const Icon(Icons.arrow_back, color: Colors.white)),
                ),
                const SizedBox(width: 16),
                Text('STUDENT ID CARD', style: AppTheme.titleLarge),
              ]),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        const SizedBox(height: 8),
                        _buildCard(),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.withOpacity(0.3)),
                          ),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.lock_outline, color: Colors.redAccent, size: 14),
                            SizedBox(width: 8),
                            Text('QR is private — only you can see this', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        const Text('Show QR code at event entry points', style: TextStyle(color: Colors.white38, fontSize: 12)),
                      ]),
                    ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildCard() {
    final name = _profile?['full_name'] ?? 'Student Name';
    final branch = _profile?['branch'] ?? 'Engineering';
    final year = _profile?['year'];
    final roll = _profile?['roll_number'] ?? 'N/A';
    final profileId = _profile?['\$id'] ?? '';
    final avatarUrl = _profile?['avatar_url'] ?? '';
    final qrData = 'SMS:STUDENT:$profileId:$roll:$name';
    final firstName = name.split(' ').first;

    return Hero(
      tag: 'digital_id',
      child: Container(
        width: double.infinity,
        height: 540,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEEF2FF), Color(0xFFF8FAFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: AppTheme.studentPrimary.withOpacity(0.4), blurRadius: 30, offset: const Offset(0, 12)),
          ],
        ),
        child: Stack(children: [
          // Watermark
          Positioned(bottom: -40, right: -40,
            child: Opacity(opacity: 0.04, child: const Icon(Icons.school, size: 280, color: Colors.black))),

          // Header strip
          Container(
            height: 110,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [AppTheme.studentPrimary, Color(0xFF1A3A5C)]),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                child: const Icon(Icons.school, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Text('INSTITUTE OF TECHNOLOGY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text('Student Identity Card', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
              ]),
            ]),
          ),

          // Profile Image
          Positioned(
            top: 65, left: 20,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(
                child: SizedBox(width: 90, height: 90,
                  child: avatarUrl.isNotEmpty
                      ? Image.network(avatarUrl, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _photoFallback(name))
                      : _photoFallback(name)),
              ),
            ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.only(top: 162, left: 24, right: 24, bottom: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.toUpperCase(),
                  style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              const SizedBox(height: 2),
              Text(branch, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 20),
              _idField('ROLL NO', roll),
              const SizedBox(height: 10),
              _idField('YEAR', year != null ? 'Year $year' : 'N/A'),
              const SizedBox(height: 10),
              _idField('VALID THRU', 'JUNE 2027'),
              const Spacer(),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$firstName.', style: GoogleFonts.dancingScript(fontSize: 22, color: Colors.black45)),
                  Container(height: 1, width: 80, color: Colors.black12),
                  const SizedBox(height: 4),
                  const Text('Holder Signature', style: TextStyle(fontSize: 9, color: Colors.black38)),
                ]),
                const Spacer(),
                // REAL QR Code
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6)],
                    ),
                    child: QrImageView(data: qrData, size: 80, version: QrVersions.auto, backgroundColor: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  const Text('SCAN FOR ENTRY', style: TextStyle(fontSize: 8, color: Colors.black38, letterSpacing: 0.5)),
                ]),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _photoFallback(String name) => Container(
    color: AppTheme.studentPrimary.withOpacity(0.3),
    child: Center(
      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
    ),
  );

  Widget _idField(String label, String value) {
    return Row(children: [
      SizedBox(width: 90, child: Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
      Text(value, style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 13, fontWeight: FontWeight.w600)),
    ]);
  }
}
