import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:google_fonts/google_fonts.dart';
import '../auth/login_screen.dart';

class TeacherProfilePage extends ConsumerStatefulWidget {
  const TeacherProfilePage({super.key});
  @override
  ConsumerState<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends ConsumerState<TeacherProfilePage> {
  late Databases _db;
  late Account _account;
  String? _profileId;
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;

  final _bioCtrl = TextEditingController();
  List<Map<String, String>> _socialLinks = [];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = await _account.get();
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (res.documents.isNotEmpty) {
        _profileId = res.documents.first.$id;
        final data = res.documents.first.data;
        _profile = data;
        _bioCtrl.text = data['bio'] ?? '';
        try {
          final raw = data['social_links'] ?? '[]';
          final decoded = jsonDecode(raw) as List;
          _socialLinks = decoded
              .map((e) => {'label': e['label']?.toString() ?? '', 'url': e['url']?.toString() ?? ''})
              .toList();
        } catch (_) { _socialLinks = []; }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveProfile() async {
    if (_profileId == null) return;
    setState(() => _isSaving = true);
    try {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: _profileId!,
        data: {'bio': _bioCtrl.text.trim(), 'social_links': jsonEncode(_socialLinks)},
      );
      await _loadProfile();
      if (mounted) { setState(() => _isEditing = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profile updated!'), backgroundColor: Colors.green)); }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => _isSaving = false);
  }

  void _addSocialLink() {
    final lCtrl = TextEditingController(); final uCtrl = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF0F2A1E),
      title: const Text('Add Social Link', style: TextStyle(color: Colors.white)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: lCtrl, style: const TextStyle(color: Colors.white), decoration: _inp('Label (e.g. LinkedIn)')),
        const SizedBox(height: 12),
        TextField(controller: uCtrl, style: const TextStyle(color: Colors.white), decoration: _inp('URL')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherSecondary),
          onPressed: () { if (lCtrl.text.trim().isNotEmpty && uCtrl.text.trim().isNotEmpty) setState(() => _socialLinks.add({'label': lCtrl.text.trim(), 'url': uCtrl.text.trim()})); Navigator.pop(ctx); },
          child: const Text('Add', style: TextStyle(color: Colors.black)),
        ),
      ],
    ));
  }

  InputDecoration _inp(String hint) => InputDecoration(
    hintText: hint, hintStyle: const TextStyle(color: Colors.white38),
    filled: true, fillColor: Colors.white10,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  );

  String get _qrData { final id = _profileId ?? ''; final n = _profile?['full_name'] ?? ''; return 'SMS:STAFF:$id:$n'; }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
    if (_profile == null) return const Center(child: Text('Profile not found', style: TextStyle(color: Colors.white)));

    final name = _profile!['full_name'] ?? 'Teacher';
    final email = _profile!['email'] ?? '';
    final dept = _profile!['department'] ?? '';
    final staffType = _profile!['staff_type'] ?? 'Faculty';
    final avatarUrl = _profile!['avatar_url'] ?? '';
    final bio = _profile!['bio'] ?? '';
    const accent = AppTheme.teacherSecondary;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const BouncingScrollPhysics(),
        child: Column(children: [
          const SizedBox(height: 12),
          // Avatar
          Stack(alignment: Alignment.center, children: [
            Container(width: 140, height: 140, decoration: BoxDecoration(shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: accent.withOpacity(0.5), blurRadius: 40, spreadRadius: 10)])),
            ClipOval(child: Container(width: 120, height: 120,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accent, width: 3)),
              child: avatarUrl.isNotEmpty
                  ? Image.network(avatarUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fb(name))
                  : _fb(name))),
            Positioned(bottom: 4, right: 100,
              child: SpringButton(onTap: _showAvatarDialog,
                child: Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: AppTheme.teacherPrimary, shape: BoxShape.circle),
                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 16)))),
          ]),
          const SizedBox(height: 16),
          Text(name.toUpperCase(), style: AppTheme.displayLarge.copyWith(fontSize: 22, letterSpacing: 2)),
          Text(email, style: AppTheme.bodyMedium.copyWith(color: accent)),
          const SizedBox(height: 4),
          Text([if (staffType.isNotEmpty) staffType, if (dept.isNotEmpty) dept].join(' • '),
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 24),

          // Edit toggle
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (!_isEditing)
              SpringButton(onTap: () => setState(() => _isEditing = true),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(border: Border.all(color: accent), borderRadius: BorderRadius.circular(20), color: accent.withOpacity(0.1)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.edit, color: AppTheme.teacherSecondary, size: 16), const SizedBox(width: 6), const Text('Edit Profile', style: TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold))])))
            else ...[
              SpringButton(onTap: _isSaving ? null : _saveProfile,
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, Colors.teal]), borderRadius: BorderRadius.circular(20)),
                  child: _isSaving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save Changes', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
              const SizedBox(width: 12),
              SpringButton(onTap: () => setState(() { _isEditing = false; _loadProfile(); }),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(border: Border.all(color: Colors.white12), borderRadius: BorderRadius.circular(20)),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)))),
            ],
          ]),
          const SizedBox(height: 20),

          // Bio
          GlassContainer(padding: const EdgeInsets.all(16), borderRadius: BorderRadius.circular(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(Icons.person_outline, color: accent, size: 16), const SizedBox(width: 8), Text('Bio', style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 13))]),
            const SizedBox(height: 10),
            if (_isEditing)
              TextField(controller: _bioCtrl, style: const TextStyle(color: Colors.white), maxLines: 4, maxLength: 500,
                decoration: InputDecoration(hintText: 'Tell students about yourself...', hintStyle: const TextStyle(color: Colors.white38), counterStyle: const TextStyle(color: Colors.white24), filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))
            else
              Text(bio.isNotEmpty ? bio : 'No bio yet.', style: TextStyle(color: bio.isNotEmpty ? Colors.white70 : Colors.white30, fontSize: 14, height: 1.5)),
          ])),
          const SizedBox(height: 16),

          // Social Links
          GlassContainer(padding: const EdgeInsets.all(16), borderRadius: BorderRadius.circular(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.share_outlined, color: accent, size: 16), const SizedBox(width: 8),
              Text('Social Links', style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              if (_isEditing) GestureDetector(onTap: _addSocialLink,
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: accent.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add, color: accent, size: 14), const SizedBox(width: 4), Text('Add', style: TextStyle(color: accent, fontSize: 12))]))),
            ]),
            const SizedBox(height: 12),
            if (_socialLinks.isEmpty)
              Text(_isEditing ? 'Tap + Add to add links' : 'No links added.', style: const TextStyle(color: Colors.white30, fontSize: 13))
            else
              ..._socialLinks.asMap().entries.map((e) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: accent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.link, color: accent, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.value['label']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(e.value['url']!, style: const TextStyle(color: Colors.white38, fontSize: 11), overflow: TextOverflow.ellipsis),
                ])),
                if (_isEditing) IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18), onPressed: () => setState(() => _socialLinks.removeAt(e.key))),
              ]))),
          ])),
          const SizedBox(height: 16),

          // Staff ID preview with QR
          SpringButton(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffIdPage())),
            child: GlassContainer(padding: const EdgeInsets.all(16), borderRadius: BorderRadius.circular(20), child: Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
                child: QrImageView(data: _qrData, size: 60, version: QrVersions.auto, backgroundColor: Colors.white)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('STAFF ID CARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text('QR for staff verification', style: TextStyle(color: accent.withOpacity(0.8), fontSize: 11)),
                const Text('🔒 QR visible only to you', style: TextStyle(color: Colors.white30, fontSize: 10)),
              ])),
              const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 14),
            ]))),
          const SizedBox(height: 24),

          SpringButton(onTap: () async {
            await ref.read(authServiceProvider).signOut();
            if (mounted) {
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            }
          },
            child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(border: Border.all(color: Colors.redAccent), borderRadius: BorderRadius.circular(16), color: Colors.redAccent.withOpacity(0.1)),
              child: const Center(child: Text('LOG OUT', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 1.5))))),
          const SizedBox(height: 100),
        ]),
      ),
    );
  }

  Widget _fb(String n) => Container(color: AppTheme.teacherSecondary.withOpacity(0.3),
    child: Center(child: Text(n.isNotEmpty ? n[0].toUpperCase() : '?', style: const TextStyle(color: AppTheme.teacherSecondary, fontSize: 40, fontWeight: FontWeight.bold))));

  void _showAvatarDialog() {
    final ctrl = TextEditingController(text: _profile?['avatar_url'] ?? '');
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF0A1628),
      title: const Text('Profile Picture URL', style: TextStyle(color: Colors.white)),
      content: TextField(controller: ctrl, style: const TextStyle(color: Colors.white), decoration: _inp('Paste image URL...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherSecondary),
          onPressed: () async {
            Navigator.pop(ctx);
            if (_profileId == null) return;
            try { await _db.updateDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, documentId: _profileId!, data: {'avatar_url': ImageUtils.formatImageUrl(ctrl.text.trim())}); _loadProfile(); } catch (_) {}
          },
          child: const Text('Save', style: TextStyle(color: Colors.black)),
        ),
      ],
    ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Staff ID Card page  
// ─────────────────────────────────────────────────────────────────────────────
class StaffIdPage extends StatefulWidget {
  const StaffIdPage({super.key});
  @override
  State<StaffIdPage> createState() => _StaffIdPageState();
}

class _StaffIdPageState extends State<StaffIdPage> {
  late Databases _db; late Account _account;
  Map<String, dynamic>? _profile; bool _isLoading = true;
  @override
  void initState() {
    super.initState();
    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    _db = Databases(client); _account = Account(client); _load();
  }
  Future<void> _load() async {
    try {
      final user = await _account.get();
      final res = await _db.listDocuments(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, queries: [Query.equal('user_id', user.$id), Query.limit(1)]);
      if (res.documents.isNotEmpty && mounted) setState(() { _profile = res.documents.first.data..['\$id'] = res.documents.first.$id; _isLoading = false; });
      else if (mounted) setState(() => _isLoading = false);
    } catch (_) { if (mounted) setState(() => _isLoading = false); }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            SpringButton(onTap: () => Navigator.pop(context),
              child: GlassContainer(padding: const EdgeInsets.all(10), borderRadius: BorderRadius.circular(12), child: const Icon(Icons.arrow_back, color: Colors.white))),
            const SizedBox(width: 16), Text('STAFF ID CARD', style: AppTheme.titleLarge),
          ])),
          Expanded(child: _isLoading ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)) : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              _buildCard(),
              const SizedBox(height: 16),
              Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.3))),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline, color: Colors.redAccent, size: 14), SizedBox(width: 8), Text('QR is private — only you can see this', style: TextStyle(color: Colors.redAccent, fontSize: 12))])),
            ]),
          )),
        ])),
      ]),
    );
  }
  Widget _buildCard() {
    final name = _profile?['full_name'] ?? 'Staff Name';
    final dept = _profile?['department'] ?? 'Department';
    final staffType = _profile?['staff_type'] ?? 'Faculty';
    final profileId = _profile?['\$id'] ?? '';
    final avatarUrl = _profile?['avatar_url'] ?? '';
    final qrData = 'SMS:STAFF:$profileId:$name';
    final firstName = name.split(' ').first;
    return Hero(tag: 'digital_id', child: Container(
      width: double.infinity, height: 520,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFE8F5E9), Color(0xFFF5FFF5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppTheme.teacherPrimary.withOpacity(0.4), blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: Stack(children: [
        Positioned(bottom: -40, right: -40, child: Opacity(opacity: 0.04, child: const Icon(Icons.school, size: 280, color: Colors.black))),
        Container(height: 110, decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppTheme.teacherPrimary, Color(0xFF1B5E20)]), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(children: [Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle), child: const Icon(Icons.school, color: Colors.white, size: 32)),
            const SizedBox(width: 14), Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [const Text('INSTITUTE OF TECHNOLOGY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)), Text('Staff Identity Card', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11))])])),
        Positioned(top: 65, left: 20, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: ClipOval(child: SizedBox(width: 90, height: 90, child: avatarUrl.isNotEmpty ? Image.network(avatarUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fb(name)) : _fb(name))))),
        Padding(padding: const EdgeInsets.only(top: 162, left: 24, right: 24, bottom: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.toUpperCase(), style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 20, fontWeight: FontWeight.bold)),
          Text('$staffType — $dept', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 20),
          _idField('STAFF ID', 'EMP-${profileId.substring(0, 6).toUpperCase()}'),
          const SizedBox(height: 10),
          _idField('ROLE', staffType),
          const SizedBox(height: 10),
          _idField('VALID THRU', 'PERMANENT'),
          const Spacer(),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$firstName.', style: GoogleFonts.dancingScript(fontSize: 22, color: Colors.black45)),
              Container(height: 1, width: 80, color: Colors.black12), const SizedBox(height: 4),
              const Text('Authorized Signature', style: TextStyle(fontSize: 9, color: Colors.black38)),
            ]),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Container(padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.black12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6)]),
                child: QrImageView(data: qrData, size: 80, version: QrVersions.auto, backgroundColor: Colors.white)),
              const SizedBox(height: 4),
              const Text('SCAN FOR VERIFICATION', style: TextStyle(fontSize: 8, color: Colors.black38, letterSpacing: 0.5)),
            ]),
          ]),
        ])),
      ]),
    ));
  }
  Widget _fb(String n) => Container(color: AppTheme.teacherPrimary.withOpacity(0.4), child: Center(child: Text(n.isNotEmpty ? n[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold))));
  Widget _idField(String label, String value) => Row(children: [SizedBox(width: 90, child: Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5))), Text(value, style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 13, fontWeight: FontWeight.w600))]);
}
