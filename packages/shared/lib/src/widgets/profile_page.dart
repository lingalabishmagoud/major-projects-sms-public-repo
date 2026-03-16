import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ProfilePage extends ConsumerStatefulWidget {
  final String appName;
  final Color primaryColor;
  final Gradient gradient;
  final VoidCallback? onDigitalIdTap;

  const ProfilePage({
    super.key,
    required this.appName,
    required this.primaryColor,
    required this.gradient,
    this.onDigitalIdTap,
  });

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late Databases _db;
  late Account _account;
  String? _profileId;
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
        _profile = res.documents.first.data;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _showAvatarDialog() {
    final ctrl = TextEditingController(text: _profile?['avatar_url'] ?? '');
    showDialog(context: context, builder: (ctx) => AlertDialog(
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
          style: ElevatedButton.styleFrom(backgroundColor: widget.primaryColor),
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
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return Center(child: CircularProgressIndicator(color: widget.primaryColor));
    
    final userAsync = ref.watch(currentUserProvider);
    final email = userAsync.valueOrNull?.email ?? 'No Email';
    final fullName = _profile?['full_name'] ?? userAsync.valueOrNull?.name ?? 'User';
    final role = _profile?['role'] ?? 'user';
    final avatarUrl = _profile?['avatar_url'] ?? '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: widget.gradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.primaryColor.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _fallbackAvatar(fullName),
                        )
                      : _fallbackAvatar(fullName),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: SpringButton(
                    onTap: _showAvatarDialog,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: widget.primaryColor, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(fullName.toUpperCase(), style: AppTheme.displayLarge.copyWith(fontSize: 24, color: Colors.white)),
            Text(email, style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: widget.primaryColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: widget.primaryColor.withOpacity(0.5)),
              ),
              child: Text(
                role.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Info Section
            GlassContainer(
              borderRadius: BorderRadius.circular(20),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildRow(Icons.business, 'Institution', widget.appName),
                  const Divider(color: Colors.white10),
                  _buildRow(Icons.verified_user, 'Account Status', 'Active'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (widget.onDigitalIdTap != null) ...[
              SpringButton(
                onTap: widget.onDigitalIdTap!,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                     gradient: widget.gradient,
                     borderRadius: BorderRadius.circular(20),
                     boxShadow: [BoxShadow(color: widget.primaryColor.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.qr_code_2, size: 40, color: Colors.white),
                      const SizedBox(width: 16),
                      Expanded(
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             const Text('DIGITAL ID CARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                             Text('Tap to view full card', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
                           ],
                         ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white70),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Logout
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  backgroundColor: Colors.redAccent.withOpacity(0.1),
                ),
                child: const Text('Log Out', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
  
  Widget _fallbackAvatar(String fullName) {
    return Center(
      child: Text(
        fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 24),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.white)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

