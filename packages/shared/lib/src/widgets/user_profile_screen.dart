import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

/// Shown when tapping a user's name in chat.
/// QR code is intentionally NOT shown here (private to owner only).
class UserProfileScreen extends StatefulWidget {
  final String profileId;        // The profile doc $id of the user to view
  final String myProfileId;      // Viewer's own profile $id (for favorites)
  final Color accentColor;
  final Future<void> Function(String targetId, String targetName)? onMessage;

  const UserProfileScreen({
    super.key,
    required this.profileId,
    required this.myProfileId,
    this.accentColor = const Color(0xFF00D4FF),
    this.onMessage,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Databases _db;
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isFavorite = false;
  List<Map<String, String>> _socialLinks = [];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: widget.profileId,
      );
      // Check if I have favorited this person
      bool isFav = false;
      if (widget.myProfileId.isNotEmpty) {
        try {
          final myDoc = await _db.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            documentId: widget.myProfileId,
          );
          final favStr = myDoc.data['favorite_user_ids'] ?? '[]';
          final List favList = jsonDecode(favStr);
          isFav = favList.contains(widget.profileId);
        } catch (_) {}
      }
      // Parse social links
      List<Map<String, String>> links = [];
      try {
        final raw = doc.data['social_links'] ?? '[]';
        final decoded = jsonDecode(raw) as List;
        links = decoded
            .map((e) => {'label': e['label']?.toString() ?? '', 'url': e['url']?.toString() ?? ''})
            .toList();
      } catch (_) {}

      if (mounted) {
        setState(() {
          _profile = doc.data;
          _isFavorite = isFav;
          _socialLinks = links;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    if (widget.myProfileId.isEmpty) return;
    try {
      final myDoc = await _db.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: widget.myProfileId,
      );
      final raw = myDoc.data['favorite_user_ids'] ?? '[]';
      List favList = List.from(jsonDecode(raw));
      if (_isFavorite) {
        favList.remove(widget.profileId);
      } else {
        if (!favList.contains(widget.profileId)) favList.add(widget.profileId);
      }
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: widget.myProfileId,
        data: {'favorite_user_ids': jsonEncode(favList)},
      );
      if (mounted) setState(() => _isFavorite = !_isFavorite);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  IconData _socialIcon(String label) {
    final l = label.toLowerCase();
    if (l.contains('github')) return Icons.code;
    if (l.contains('linkedin')) return Icons.work_outline;
    if (l.contains('instagram')) return Icons.photo_camera_outlined;
    if (l.contains('twitter') || l.contains('x.com')) return Icons.tag;
    if (l.contains('youtube')) return Icons.play_circle_outline;
    if (l.contains('website') || l.contains('portfolio')) return Icons.language;
    return Icons.link;
  }

  Color _socialColor(String label) {
    final l = label.toLowerCase();
    if (l.contains('github')) return Colors.white;
    if (l.contains('linkedin')) return const Color(0xFF0077B5);
    if (l.contains('instagram')) return const Color(0xFFE1306C);
    if (l.contains('twitter') || l.contains('x')) return const Color(0xFF1DA1F2);
    if (l.contains('youtube')) return Colors.red;
    return widget.accentColor;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: widget.accentColor))
                : _profile == null
                    ? const Center(child: Text('Profile not found', style: TextStyle(color: Colors.white)))
                    : _buildProfile(context),
          ),
        ],
      ),
    );
  }

  Widget _buildProfile(BuildContext context) {
    final isOwnProfile = widget.profileId == widget.myProfileId;
    final name = _profile!['full_name'] ?? 'Unknown';
    final role = _profile!['role'] ?? 'student';
    final branch = _profile!['branch'] ?? '';
    final year = _profile!['year'];
    final bio = _profile!['bio'] ?? '';
    final avatarUrl = _profile!['avatar_url'] ?? '';
    final rollNumber = _profile!['roll_number'] ?? '';
    final email = _profile!['email'] ?? '';

    String subtitle = '';
    if (role == 'student') {
      if (year != null) subtitle += 'Year $year';
      if (branch.isNotEmpty) subtitle += (subtitle.isNotEmpty ? ' • ' : '') + branch;
    } else if (role == 'teacher') {
      subtitle = 'Faculty';
      final dept = _profile!['department'] ?? '';
      if (dept.isNotEmpty) subtitle += ' • $dept';
    } else {
      subtitle = 'Administrator';
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Hero header ──
        SliverToBoxAdapter(
          child: Stack(
            children: [
              // Gradient banner
              Container(
                height: 200,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [widget.accentColor.withOpacity(0.6), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              // Back button
              Padding(
                padding: const EdgeInsets.all(12),
                child: SpringButton(
                  onTap: () => Navigator.pop(context),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(10),
                    borderRadius: BorderRadius.circular(12),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
              ),
              // Favorite button (top right)
              if (!isOwnProfile)
                Positioned(
                  top: 12,
                  right: 12,
                  child: SpringButton(
                    onTap: _toggleFavorite,
                    child: GlassContainer(
                      padding: const EdgeInsets.all(10),
                      borderRadius: BorderRadius.circular(12),
                      child: Icon(
                        _isFavorite ? Icons.star : Icons.star_border,
                        color: _isFavorite ? Colors.amber : Colors.white,
                      ),
                    ),
                  ),
                ),
              // Avatar centred
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 110, height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: widget.accentColor, width: 3),
                          boxShadow: [BoxShadow(color: widget.accentColor.withOpacity(0.5), blurRadius: 24)],
                        ),
                        child: ClipOval(
                          child: avatarUrl.isNotEmpty
                              ? Image.network(avatarUrl, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _avatarFallback(name))
                              : _avatarFallback(name),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Name & subtitle ──
        SliverToBoxAdapter(
          child: Column(children: [
            const SizedBox(height: 16),
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: widget.accentColor, fontSize: 14)),
            if (rollNumber.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: Text('Roll No: $rollNumber', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            ],
            const SizedBox(height: 20),
          ]),
        ),

        // ── Action buttons (Message / Favorite) ──
        if (!isOwnProfile)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(children: [
                if (widget.onMessage != null)
                  Expanded(
                    child: SpringButton(
                      onTap: () {
                        Navigator.pop(context);
                        widget.onMessage!(widget.profileId, name);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [widget.accentColor, Colors.teal]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.chat_bubble_outline, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text('MESSAGE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ]),
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                SpringButton(
                  onTap: _toggleFavorite,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _isFavorite ? Colors.amber.withOpacity(0.2) : Colors.white10,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _isFavorite ? Colors.amber : Colors.white12),
                    ),
                    child: Icon(_isFavorite ? Icons.star : Icons.star_border,
                        color: _isFavorite ? Colors.amber : Colors.white54),
                  ),
                ),
              ]),
            ),
          ),

        // ── Bio ──
        if (bio.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: GlassContainer(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.person_outline, color: widget.accentColor, size: 16),
                    const SizedBox(width: 8),
                    Text('Bio', style: TextStyle(color: widget.accentColor, fontWeight: FontWeight.bold, fontSize: 13)),
                  ]),
                  const SizedBox(height: 8),
                  Text(bio, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
                ]),
              ),
            ),
          ),

        // ── Info card ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.info_outline, color: widget.accentColor, size: 16),
                  const SizedBox(width: 8),
                  Text('Details', style: TextStyle(color: widget.accentColor, fontWeight: FontWeight.bold, fontSize: 13)),
                ]),
                const SizedBox(height: 12),
                if (email.isNotEmpty) _infoRow(Icons.email_outlined, email),
                if (role == 'student' && branch.isNotEmpty) _infoRow(Icons.school_outlined, branch),
                if (role == 'student' && year != null) _infoRow(Icons.class_outlined, 'Year $year'),
                if (role == 'teacher') _infoRow(Icons.work_outline, _profile!['staff_type'] ?? 'Faculty'),
              ]),
            ),
          ),
        ),

        // ── Social Links ──
        if (_socialLinks.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: GlassContainer(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.share_outlined, color: widget.accentColor, size: 16),
                    const SizedBox(width: 8),
                    Text('Social Links', style: TextStyle(color: widget.accentColor, fontWeight: FontWeight.bold, fontSize: 13)),
                  ]),
                  const SizedBox(height: 12),
                  ..._socialLinks.map((link) => _socialTile(link['label']!, link['url']!)),
                ]),
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: widget.accentColor.withOpacity(0.3),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(color: widget.accentColor, fontSize: 40, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, color: Colors.white38, size: 16),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13))),
      ]),
    );
  }

  Widget _socialTile(String label, String url) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SpringButton(
        onTap: () {
          Clipboard.setData(ClipboardData(text: url));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label link copied!'), duration: const Duration(seconds: 1)),
          );
        },
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _socialColor(label).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _socialColor(label).withOpacity(0.3)),
            ),
            child: Icon(_socialIcon(label), color: _socialColor(label), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              Text(url, style: const TextStyle(color: Colors.white38, fontSize: 11), overflow: TextOverflow.ellipsis),
            ]),
          ),
          const Icon(Icons.copy, color: Colors.white24, size: 14),
        ]),
      ),
    );
  }
}
