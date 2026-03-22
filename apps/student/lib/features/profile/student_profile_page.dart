import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import '../id_card/digital_id_analog_page.dart';
import '../auth/login_screen.dart';

class StudentProfilePage extends ConsumerStatefulWidget {
  const StudentProfilePage({super.key});
  @override
  ConsumerState<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends ConsumerState<StudentProfilePage> {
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
        _profile = Map<String, dynamic>.from(data);
        _bioCtrl.text = data['bio'] ?? '';
        
        // Fetch class details
        try {
          final classId = data['class_id'];
          if (classId != null && classId.toString().isNotEmpty) {
            final classRes = await _db.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classesCollection,
              documentId: classId,
            );
            _profile!['branch'] = classRes.data['branch'] ?? '';
            _profile!['year'] = classRes.data['year'];
            _profile!['semester'] = classRes.data['semester'];
          }
        } catch (_) {}

        try {
          final raw = data['social_links'] ?? '[]';
          final decoded = jsonDecode(raw) as List;
          _socialLinks = decoded
              .map((e) => {'label': e['label']?.toString() ?? '', 'url': e['url']?.toString() ?? ''})
              .toList();
        } catch (_) {
          _socialLinks = [];
        }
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
        data: {
          'bio': _bioCtrl.text.trim(),
          'social_links': jsonEncode(_socialLinks),
        },
      );
      await _loadProfile();
      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Profile updated!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => _isSaving = false);
  }

  void _addSocialLink() {
    final labelCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F2A1E),
        title: const Text('Add Social Link', style: TextStyle(color: Colors.white)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: labelCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Label (e.g. GitHub)',
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true, fillColor: Colors.white10,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: urlCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'URL (e.g. https://github.com/you)',
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true, fillColor: Colors.white10,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan),
            onPressed: () {
              if (labelCtrl.text.trim().isNotEmpty && urlCtrl.text.trim().isNotEmpty) {
                setState(() => _socialLinks.add({'label': labelCtrl.text.trim(), 'url': urlCtrl.text.trim()}));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  String get _qrData {
    final id = _profileId ?? '';
    final roll = _profile?['roll_number'] ?? '';
    final name = _profile?['full_name'] ?? '';
    return 'SMS:STUDENT:$id:$roll:$name';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan));
    }
    if (_profile == null) {
      return const Center(child: Text('Profile not found', style: TextStyle(color: Colors.white)));
    }

    final name = _profile!['full_name'] ?? 'Student';
    final email = _profile!['email'] ?? '';
    final branch = _profile!['branch'] ?? '';
    final year = _profile!['year'];
    final roll = _profile!['roll_number'] ?? '';
    final avatarUrl = _profile!['avatar_url'] ?? '';
    final bio = _profile!['bio'] ?? '';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const BouncingScrollPhysics(),
        child: Column(children: [
          const SizedBox(height: 12),

          // ── Avatar ──
          Stack(alignment: Alignment.center, children: [
            Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppTheme.neonCyan.withOpacity(0.5), blurRadius: 40, spreadRadius: 10)],
              ),
            ),
            ClipOval(
              child: Container(
                width: 120, height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.neonCyan, width: 3),
                ),
                child: avatarUrl.isNotEmpty
                    ? Image.network(avatarUrl, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _avatarFallback(name))
                    : _avatarFallback(name),
              ),
            ),
            Positioned(
              bottom: 4, right: 100,
              child: SpringButton(
                onTap: _showAvatarUrlDialog,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: AppTheme.neonPurple, shape: BoxShape.circle),
                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Name & basic info ──
          Text(name.toUpperCase(), style: AppTheme.displayLarge.copyWith(fontSize: 22, letterSpacing: 2)),
          Text(email, style: AppTheme.bodyMedium.copyWith(color: AppTheme.neonCyan)),
          const SizedBox(height: 6),
          if (roll.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white10, borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Text('Roll No: $roll', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          const SizedBox(height: 4),
          if (branch.isNotEmpty || year != null)
            Text(
              [if (year != null) 'Year $year', if (branch.isNotEmpty) branch].join(' • '),
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),

          const SizedBox(height: 28),

          // ── Edit / Save toggle ──
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (!_isEditing)
              SpringButton(
                onTap: () => setState(() => _isEditing = true),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.neonCyan),
                    borderRadius: BorderRadius.circular(20),
                    color: AppTheme.neonCyan.withOpacity(0.1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.edit, color: AppTheme.neonCyan, size: 16),
                    const SizedBox(width: 6),
                    const Text('Edit Profile', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
                  ]),
                ),
              )
            else ...[
              SpringButton(
                onTap: _isSaving ? null : _saveProfile,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.neonCyan, Colors.teal]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Save Changes', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              SpringButton(
                onTap: () => setState(() { _isEditing = false; _loadProfile(); }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
              ),
            ],
          ]),

          const SizedBox(height: 24),

          // ── Bio ──
          GlassContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.person_outline, color: AppTheme.neonCyan, size: 16),
                const SizedBox(width: 8),
                const Text('Bio', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 13)),
              ]),
              const SizedBox(height: 10),
              if (_isEditing)
                TextField(
                  controller: _bioCtrl,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: 'Tell others about yourself...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    counterStyle: const TextStyle(color: Colors.white24),
                    filled: true, fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                )
              else
                Text(
                  bio.isNotEmpty ? bio : 'No bio yet. Tap Edit Profile to add one.',
                  style: TextStyle(color: bio.isNotEmpty ? Colors.white70 : Colors.white30, fontSize: 14, height: 1.5),
                ),
            ]),
          ),

          const SizedBox(height: 16),

          // ── Social Links ──
          GlassContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.share_outlined, color: AppTheme.neonCyan, size: 16),
                const SizedBox(width: 8),
                const Text('Social Links', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 13)),
                const Spacer(),
                if (_isEditing)
                  GestureDetector(
                    onTap: _addSocialLink,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.neonCyan.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.add, color: AppTheme.neonCyan, size: 14),
                        SizedBox(width: 4),
                        Text('Add', style: TextStyle(color: AppTheme.neonCyan, fontSize: 12)),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 12),
              if (_socialLinks.isEmpty)
                Text(
                  _isEditing ? 'Tap + Add to add your social profiles' : 'No social links added yet.',
                  style: const TextStyle(color: Colors.white30, fontSize: 13),
                )
              else
                Column(
                  children: _socialLinks.asMap().entries.map((entry) {
                    final i = entry.key;
                    final link = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.neonCyan.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(_socialIcon(link['label']!), color: AppTheme.neonCyan, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(link['label']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(link['url']!, style: const TextStyle(color: Colors.white38, fontSize: 11), overflow: TextOverflow.ellipsis),
                        ])),
                        if (_isEditing)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                            onPressed: () => setState(() => _socialLinks.removeAt(i)),
                          ),
                      ]),
                    );
                  }).toList(),
                ),
            ]),
          ),

          const SizedBox(height: 16),

          // ── Digital ID Card with REAL QR ──
          SpringButton(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DigitalIdAnalogPage())),
            child: GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(20),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
                  child: QrImageView(data: _qrData, size: 60, version: QrVersions.auto, backgroundColor: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('DIGITAL ID CARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('QR valid for event entry', style: TextStyle(color: AppTheme.neonCyan.withOpacity(0.8), fontSize: 11)),
                  const SizedBox(height: 2),
                  const Text('🔒 QR visible only to you', style: TextStyle(color: Colors.white30, fontSize: 10)),
                ])),
                const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 14),
              ]),
            ),
          ),

          const SizedBox(height: 24),

          // ── Settings ──
          _buildMenuItem(Icons.history, 'Activity History', () {}),
          _buildMenuItem(Icons.help_outline, 'Help & Support', () {}),

          const SizedBox(height: 24),

          // ── Logout ──
          SpringButton(
            onTap: () async {
              // Sign out from Appwrite
              await ref.read(authServiceProvider).signOut();
              // Navigate to login screen, removing all routes from the stack
              if (mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.redAccent),
                borderRadius: BorderRadius.circular(16),
                color: Colors.redAccent.withOpacity(0.1),
              ),
              child: const Center(child: Text('LOG OUT', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 1.5))),
            ),
          ),
          const SizedBox(height: 100),
        ]),
      ),
    );
  }

  Widget _avatarFallback(String name) => Container(
    color: AppTheme.neonCyan.withOpacity(0.3),
    child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(color: AppTheme.neonCyan, fontSize: 40, fontWeight: FontWeight.bold))),
  );

  IconData _socialIcon(String label) {
    final l = label.toLowerCase();
    if (l.contains('github')) return Icons.code;
    if (l.contains('linkedin')) return Icons.work_outline;
    if (l.contains('instagram')) return Icons.photo_camera_outlined;
    if (l.contains('twitter') || l.contains('x')) return Icons.tag;
    if (l.contains('youtube')) return Icons.play_circle_outline;
    return Icons.link;
  }

  void _showAvatarUrlDialog() {
    final ctrl = TextEditingController(text: _profile?['avatar_url'] ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1628),
        title: const Text('Profile Picture URL', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Paste image URL here...',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true, fillColor: Colors.white10,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan),
            onPressed: () async {
              Navigator.pop(ctx);
              if (_profileId == null) return;
              try {
                await _db.updateDocument(
                  databaseId: AppwriteConstants.databaseId,
                  collectionId: AppwriteConstants.profilesCollection,
                  documentId: _profileId!,
                  data: {'avatar_url': ImageUtils.formatImageUrl(ctrl.text.trim())},
                );
                _loadProfile();
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SpringButton(
        onTap: onTap,
        child: GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          borderRadius: BorderRadius.circular(16),
          child: Row(children: [
            Icon(icon, color: Colors.white70),
            const SizedBox(width: 16),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16))),
            const Icon(Icons.chevron_right, color: Colors.white30),
          ]),
        ),
      ),
    );
  }
}
