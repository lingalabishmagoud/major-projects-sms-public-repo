import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/widgets/user_profile_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// WhatsApp-style date label
String _dateLabel(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(dt.year, dt.month, dt.day);
  if (d == today) return 'Today';
  if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

String _timeStr(String? iso) {
  if (iso == null) return '';
  try {
    final dt = DateTime.parse(iso).toLocal();
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  } catch (_) {
    return '';
  }
}

/// Per-sender stable color (same user always same color)
Color _senderColor(String senderId) {
  final colors = [
    const Color(0xFF00D4FF), // cyan
    const Color(0xFF7CFC00), // green
    const Color(0xFFFF6B6B), // red
    const Color(0xFFFFD700), // gold
    const Color(0xFFDA70D6), // orchid
    const Color(0xFFFF8C00), // orange
    const Color(0xFF00FA9A), // spring green
    const Color(0xFFFF69B4), // hot pink
  ];
  int hash = 0;
  for (final c in senderId.codeUnits) {
    hash = (hash * 31 + c) & 0x7FFFFFFF;
  }
  return colors[hash % colors.length];
}

// ─────────────────────────────────────────────────────────────────────────────
//  CHAT LIST PAGE
// ─────────────────────────────────────────────────────────────────────────────
class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  late Databases _db;
  late Account _account;
  String? _myProfileId;
  String? _myName;
  String _myClassId = '';
  Set<String> _favoriteIds = {};
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;
  int _activeTab = 0; // 0=All 1=Unread 2=Favorites 3=Groups
  final _searchController = TextEditingController();
  String _search = '';
  List<Map<String, dynamic>> _allUsers = [];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _loadProfile().then((_) { _loadConversations(); _loadFavorites(); });
  }

  Future<void> _loadProfile() async {
    try {
      final user = await _account.get();
      final profileRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (profileRes.documents.isNotEmpty) {
        _myProfileId = profileRes.documents.first.$id;
        _myName = profileRes.documents.first.data['full_name'] ?? 'Student';
        _myClassId = profileRes.documents.first.data['class_id'] ?? '';
      }
    } catch (_) {}
  }

  Future<void> _loadConversations() async {
    if (_myProfileId == null) return;
    setState(() => _isLoading = true);
    try {
      // ── Step 1: conversations I'm already a member of ──
      final memberRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        queries: [Query.equal('user_id', _myProfileId!), Query.limit(200)],
      );

      final Set<String> myConvIds = {};
      final List<Map<String, dynamic>> convos = [];

      for (final m in memberRes.documents) {
        final convId = m.data['conversation_id'] as String?;
        if (convId == null || myConvIds.contains(convId)) continue;
        myConvIds.add(convId);
        try {
          final convo = await _db.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationsCollection,
            documentId: convId,
          );
          final convType = convo.data['type'] ?? 'group';
          String otherProfileId = '';
          if (convType == 'private') {
            try {
              final membersRes = await _db.listDocuments(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.conversationMembersCollection,
                queries: [Query.equal('conversation_id', convId), Query.limit(10)],
              );
              for (final mem in membersRes.documents) {
                final uid = mem.data['user_id'] as String?;
                if (uid != null && uid != _myProfileId) { otherProfileId = uid; break; }
              }
            } catch (_) {}
          }
          convos.add({
            'id': convo.$id,
            'type': convType,
            'name': convo.data['name'] ?? 'Chat',
            'last_message': convo.data['last_message'] ?? '',
            'last_message_at': convo.data['last_message_at'],
            'other_profile_id': otherProfileId,
          });
        } catch (_) {}
      }

      // ── Step 2: KEY FIX — find all group chats for my class_id ──
      // Admin creates groups with class_id; students may not be members yet
      // (old seed IDs). We scan by class_id and auto-join.
      if (_myClassId.isNotEmpty) {
        try {
          final classGroupRes = await _db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationsCollection,
            queries: [
              Query.equal('type', 'group'),
              Query.equal('class_id', _myClassId),
              Query.limit(50),
            ],
          );
          for (final convo in classGroupRes.documents) {
            if (myConvIds.contains(convo.$id)) continue;
            myConvIds.add(convo.$id);
            // Auto-join: write a membership record so next load is fast
            try {
              await _db.createDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.conversationMembersCollection,
                documentId: ID.unique(),
                data: {
                  'conversation_id': convo.$id,
                  'user_id': _myProfileId!,
                  'role': 'member',
                  'user_name': _myName ?? 'Student',
                },
              );
            } catch (_) {} // safe to ignore duplicate errors
            convos.add({
              'id': convo.$id,
              'type': 'group',
              'name': convo.data['name'] ?? 'Class Group',
              'last_message': convo.data['last_message'] ?? '',
              'last_message_at': convo.data['last_message_at'],
            });
          }
        } catch (_) {}
      }

      convos.sort((a, b) {
        final ta = a['last_message_at'];
        final tb = b['last_message_at'];
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return DateTime.parse(tb).compareTo(DateTime.parse(ta));
      });

      if (mounted) setState(() { _conversations = convos; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  Future<void> _loadFavorites() async {
    if (_myProfileId == null) return;
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: _myProfileId!,
      );
      final raw = doc.data['favorite_user_ids'] ?? '[]';
      final List favList = jsonDecode(raw);
      if (mounted) setState(() => _favoriteIds = Set<String>.from(favList));
    } catch (_) {}
  }

  Future<void> _loadAllUsers() async {
    if (_allUsers.isNotEmpty) return;
    try {
      final teacherRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'teacher'), Query.limit(100)],
      );
      for (final d in teacherRes.documents) {
        _allUsers.add({'id': d.$id, 'name': d.data['full_name'] ?? 'Teacher', 'role': 'teacher'});
      }
    } catch (_) {}
    try {
      final studentRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'student'), Query.equal('is_active', true), Query.limit(200)],
      );
      for (final d in studentRes.documents) {
        if (d.$id == _myProfileId) continue;
        _allUsers.add({'id': d.$id, 'name': d.data['full_name'] ?? 'Student', 'role': 'student'});
      }
    } catch (_) {}
  }

  Future<void> _startPrivateChat(String targetUserId, String targetName) async {
    if (_myProfileId == null) return;
    // Check existing
    for (final c in _conversations) {
      if (c['type'] == 'private') {
        // Check if the other member is this target
        try {
          final members = await _db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationMembersCollection,
            queries: [Query.equal('conversation_id', c['id']), Query.equal('user_id', targetUserId), Query.limit(1)],
          );
          if (members.documents.isNotEmpty) {
            _openChat(c['id'], targetName, false);
            return;
          }
        } catch (_) {}
      }
    }
    try {
      final convId = ID.unique();
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: convId,
        data: {'type': 'private', 'name': '$_myName & $targetName', 'created_by': _myProfileId!, 'last_message': '', 'class_id': ''},
      );
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: ID.unique(),
        data: {'conversation_id': convId, 'user_id': _myProfileId!, 'role': 'member', 'user_name': _myName ?? ''},
      );
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: ID.unique(),
        data: {'conversation_id': convId, 'user_id': targetUserId, 'role': 'member', 'user_name': targetName},
      );
      _openChat(convId, targetName, false, otherProfileId: targetUserId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openChat(String convId, String name, bool isGroup, {String? otherProfileId}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          convId: convId,
          name: name,
          isGroup: isGroup,
          myProfileId: _myProfileId ?? '',
          myName: _myName ?? 'Me',
          accentColor: AppTheme.neonCyan,
          otherProfileId: otherProfileId,
          onStartPrivateChat: _startPrivateChat,
        ),
      ),
    ).then((_) => _loadConversations());
  }

  void _showNewChatSheet() async {
    await _loadAllUsers();
    if (!mounted) return;
    final searchCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(children: [
            const SizedBox(height: 16),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text('New Chat', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: searchCtrl,
                style: const TextStyle(color: Colors.white),
                onChanged: (v) => setS(() {}),
                decoration: InputDecoration(
                  hintText: 'Search teachers & students...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: _allUsers
                    .where((u) => searchCtrl.text.isEmpty || u['name'].toString().toLowerCase().contains(searchCtrl.text.toLowerCase()))
                    .map((u) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _senderColor(u['id']).withOpacity(0.3),
                            child: Text(u['name'][0], style: TextStyle(color: _senderColor(u['id']))),
                          ),
                          title: Text(u['name'], style: const TextStyle(color: Colors.white)),
                          subtitle: Text(
                              u['role'] == 'teacher' ? '👨‍🏫 Teacher' : '🎓 Student',
                              style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          onTap: () {
                            Navigator.pop(ctx);
                            _startPrivateChat(u['id'], u['name']);
                          },
                        ))
                    .toList(),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredConversations {
    var list = _conversations.where((c) {
      if (_search.isNotEmpty && !c['name'].toString().toLowerCase().contains(_search.toLowerCase())) return false;
      if (_activeTab == 1) return (c['unread'] ?? 0) > 0;
      if (_activeTab == 2) return _favoriteIds.contains(c['other_profile_id']);
      if (_activeTab == 3) return c['type'] == 'group';
      return true;
    }).toList();
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredConversations;
    const tabs = ['All', 'Unread', 'Favorites', 'Groups'];
    const tabIcons = [Icons.chat_outlined, Icons.mark_chat_unread_outlined, Icons.star_outline, Icons.groups_outlined];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('COMMUNICATIONS', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 2)),
                    Text('MESSAGES', style: AppTheme.displayLarge.copyWith(fontSize: 30)),
                  ]),
                ),
                // Call button
                SpringButton(
                  onTap: () => showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (_) => Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A2E),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.call, color: AppTheme.neonCyan, size: 40)),
                        const SizedBox(height: 16),
                        const Text('📞 Calls', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 6),
                        const Text('Coming soon 🚀', style: TextStyle(color: Colors.white38, fontSize: 14)),
                      ]),
                    ),
                  ),
                  child: GlassContainer(padding: const EdgeInsets.all(12), borderRadius: BorderRadius.circular(14),
                    child: const Icon(Icons.call_outlined, color: AppTheme.neonCyan, size: 22)),
                ),
                const SizedBox(width: 8),
                // New chat button
                SpringButton(
                  onTap: _showNewChatSheet,
                  child: GlassContainer(padding: const EdgeInsets.all(12), borderRadius: BorderRadius.circular(14),
                    child: const Icon(Icons.edit_square, color: AppTheme.neonGreen, size: 22)),
                ),
              ],
            ),
          ),

          // ── Search Bar ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: GlassContainer(
              borderRadius: BorderRadius.circular(16),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search conversations...',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                  icon: Icon(Icons.search, color: Colors.white38),
                ),
              ),
            ),
          ),

          // ── WhatsApp-style Tabs ──
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final active = _activeTab == i;
                return GestureDetector(
                  onTap: () => setState(() => _activeTab = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.neonCyan : Colors.white10,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: active ? AppTheme.neonCyan : Colors.white12),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(tabIcons[i], color: active ? Colors.black : Colors.white54, size: 14),
                      const SizedBox(width: 5),
                      Text(tabs[i], style: TextStyle(color: active ? Colors.black : Colors.white60, fontWeight: active ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // ── List ──
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                : filtered.isEmpty
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.chat_bubble_outline, color: Colors.white24, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            _activeTab == 2 ? 'No favorites yet\nTap ⭐ on a profile to add' :
                            _activeTab == 3 ? 'No groups yet' :
                            'No conversations yet',
                            textAlign: TextAlign.center,
                            style: AppTheme.bodyMedium.copyWith(color: Colors.white38)),
                          if (_activeTab == 0) ...[const SizedBox(height: 8), Text('Tap ✏️ to start a new chat', style: AppTheme.labelSmall.copyWith(color: Colors.white24))],
                        ]),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadConversations,
                        color: AppTheme.neonCyan,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          physics: const BouncingScrollPhysics(),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final chat = filtered[index];
                            final isGroup = chat['type'] == 'group';
                            final lastAt = chat['last_message_at'];
                            String timeStr = '';
                            if (lastAt != null) { try { timeStr = _timeStr(lastAt); } catch (_) {} }
                            final isFav = _favoriteIds.contains(chat['other_profile_id']);
                            return SpringButton(
                              onTap: () => _openChat(chat['id'], chat['name'], isGroup,
                                  otherProfileId: isGroup ? null : chat['other_profile_id']),
                              child: GlassContainer(
                                padding: const EdgeInsets.all(14),
                                borderRadius: BorderRadius.circular(22),
                                child: Row(children: [
                                  Container(
                                    width: 52, height: 52,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: isGroup
                                          ? const LinearGradient(colors: [Colors.purpleAccent, Colors.blueAccent])
                                          : LinearGradient(colors: [AppTheme.neonCyan.withOpacity(0.6), Colors.blue.withOpacity(0.4)]),
                                    ),
                                    child: Center(
                                      child: isGroup
                                          ? const Icon(Icons.groups, color: Colors.white, size: 26)
                                          : Text(chat['name'].isNotEmpty ? chat['name'][0].toUpperCase() : '?',
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Row(children: [
                                        Expanded(child: Text(chat['name'], style: AppTheme.titleLarge.copyWith(fontSize: 15))),
                                        if (isFav) const Icon(Icons.star, color: Colors.amber, size: 13),
                                        if (timeStr.isNotEmpty) ...[const SizedBox(width: 4), Text(timeStr, style: const TextStyle(color: Colors.white38, fontSize: 11))],
                                      ]),
                                      const SizedBox(height: 3),
                                      Text(
                                        chat['last_message'].isNotEmpty ? chat['last_message'] : 'No messages yet',
                                        style: const TextStyle(color: Colors.white38, fontSize: 13),
                                        maxLines: 1, overflow: TextOverflow.ellipsis,
                                      ),
                                    ]),
                                  ),
                                  if (isGroup)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.purpleAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                      child: const Text('GROUP', style: TextStyle(color: Colors.purpleAccent, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                    ),
                                ]),
                              ),
                            );
                          },
                        ),
                      ),
          ),
          const SizedBox(height: 90), // nav bar clearance
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CHAT DETAIL SCREEN  — shared across student/teacher
// ─────────────────────────────────────────────────────────────────────────────
class ChatDetailScreen extends StatefulWidget {
  final String convId;
  final String name;
  final bool isGroup;
  final String myProfileId;
  final String myName;
  final bool isAdmin;
  final Color accentColor;
  final String? otherProfileId; // for private chats: the other person's profile $id
  final Future<void> Function(String targetId, String targetName)? onStartPrivateChat;

  const ChatDetailScreen({
    super.key,
    required this.convId,
    required this.name,
    required this.isGroup,
    required this.myProfileId,
    required this.myName,
    this.isAdmin = false,
    this.accentColor = AppTheme.neonCyan,
    this.otherProfileId,
    this.onStartPrivateChat,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  late Databases _db;
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _loadMessages();
    _loadMembers();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _loadMessages(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.messagesCollection,
        queries: [
          Query.equal('conversation_id', widget.convId),
          Query.orderAsc('created_at'),
          Query.limit(500),
        ],
      );
      final msgs = res.documents.map((d) => {
        'id': d.$id,
        'sender_id': d.data['sender_id'] ?? '',
        'sender_name': d.data['sender_name'] ?? 'Unknown',
        'text': d.data['is_deleted'] == true ? '🚫 This message was deleted' : (d.data['text'] ?? ''),
        'is_deleted': d.data['is_deleted'] ?? false,
        'created_at': d.data['created_at'],
        'isMe': d.data['sender_id'] == widget.myProfileId,
      }).toList();

      if (mounted) {
        final shouldScroll = _messages.length != msgs.length;
        setState(() { _messages = msgs; _isLoading = false; });
        if (shouldScroll) {
          Future.delayed(const Duration(milliseconds: 120), () {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMembers() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        queries: [Query.equal('conversation_id', widget.convId), Query.limit(200)],
      );
      final members = res.documents.map((d) => {
        'id': d.$id,
        'user_id': d.data['user_id'] ?? '',
        'user_name': d.data['user_name'] ?? 'Unknown',
        'role': d.data['role'] ?? 'member',
      }).toList();
      if (mounted) setState(() => _members = members);
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || widget.myProfileId.isEmpty) return;
    _msgController.clear();
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.messagesCollection,
        documentId: ID.unique(),
        data: {
          'conversation_id': widget.convId,
          'sender_id': widget.myProfileId,
          'sender_name': widget.myName,
          'text': text,
          'is_deleted': false,
          'created_at': now,
        },
      );
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: widget.convId,
        data: {'last_message': '${widget.myName}: $text', 'last_message_at': now},
      );
      _loadMessages(silent: true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteForEveryone(String msgId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.messagesCollection,
        documentId: msgId,
        data: {'is_deleted': true, 'text': ''},
      );
      _loadMessages(silent: true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _showMsgOptions(Map<String, dynamic> msg) {
    final isMe = msg['isMe'] as bool;
    final isDeleted = msg['is_deleted'] as bool;
    if (isDeleted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.copy, color: Colors.white70),
            title: const Text('Copy Text', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(ctx);
              Clipboard.setData(ClipboardData(text: msg['text']));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied!')));
            },
          ),
          // WhatsApp: tap sender -> private chat
          if (!isMe && widget.isGroup && widget.onStartPrivateChat != null)
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline, color: Colors.blueAccent),
              title: Text('Private Message ${msg['sender_name']}', style: const TextStyle(color: Colors.blueAccent)),
              onTap: () {
                Navigator.pop(ctx);
                widget.onStartPrivateChat!(msg['sender_id'], msg['sender_name']);
                Navigator.pop(context); // go back to chat list first
              },
            ),
          if (isMe || widget.isAdmin)
            ListTile(
              leading: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              title: const Text('Delete for Everyone', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(ctx);
                _deleteForEveryone(msg['id']);
              },
            ),
        ]),
      ),
    );
  }

  void _showGroupInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.65,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 30,
            backgroundColor: widget.accentColor.withOpacity(0.2),
            child: Icon(Icons.groups, color: widget.accentColor, size: 30),
          ),
          const SizedBox(height: 10),
          Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('${_members.length} members', style: TextStyle(color: widget.accentColor.withOpacity(0.7))),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          Expanded(
            child: ListView(
              children: _members.map((m) {
                final color = _senderColor(m['user_id']);
                final isGroupAdmin = m['role'] == 'admin';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(0.2),
                    child: Text(m['user_name'].isNotEmpty ? m['user_name'][0] : '?',
                        style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(m['user_name'], style: const TextStyle(color: Colors.white)),
                  subtitle: Text(isGroupAdmin ? 'Group Admin' : 'Member',
                      style: TextStyle(color: isGroupAdmin ? Colors.orangeAccent : Colors.white38, fontSize: 12)),
                  trailing: isGroupAdmin
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Admin', style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
                        )
                      : (widget.onStartPrivateChat != null && m['user_id'] != widget.myProfileId)
                          ? GestureDetector(
                              onTap: () async {
                                Navigator.pop(ctx);
                                await widget.onStartPrivateChat!(m['user_id'], m['user_name']);
                                if (context.mounted) Navigator.pop(context);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.chat_bubble_outline, size: 12, color: Colors.blueAccent),
                                  SizedBox(width: 4),
                                  Text('DM', style: TextStyle(color: Colors.blueAccent, fontSize: 11)),
                                ]),
                              ),
                            )
                          : null,
                );
              }).toList(),
            ),
          ),
        ]),
      ),
    );
  }

  // ── Build date-separated message list ──
  List<Widget> _buildMessageWidgets(BuildContext ctx) {
    final widgets = <Widget>[];
    String? lastDateLabel;

    for (int i = 0; i < _messages.length; i++) {
      final msg = _messages[i];
      final isMe = msg['isMe'] as bool;
      final isDeleted = msg['is_deleted'] as bool;
      final senderColor = isMe ? widget.accentColor : _senderColor(msg['sender_id']);

      // Date separator
      final createdAt = msg['created_at'];
      if (createdAt != null) {
        try {
          final dt = DateTime.parse(createdAt).toLocal();
          final label = _dateLabel(dt);
          if (label != lastDateLabel) {
            lastDateLabel = label;
            widgets.add(_buildDateSeparator(label));
          }
        } catch (_) {}
      }

      // Message bubble
      widgets.add(
        GestureDetector(
          onLongPress: () => _showMsgOptions(msg),
          child: Align(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.75),
              decoration: BoxDecoration(
                color: isDeleted
                    ? Colors.white10
                    : isMe
                        ? widget.accentColor.withOpacity(0.18)
                        : Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isMe ? const Radius.circular(18) : Radius.zero,
                  bottomRight: isMe ? Radius.zero : const Radius.circular(18),
                ),
                border: Border.all(
                  color: isDeleted
                      ? Colors.transparent
                      : isMe
                          ? widget.accentColor.withOpacity(0.3)
                          : Colors.white12,
                ),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  // Sender name in group (tappable → view profile)
                  if (widget.isGroup && !isMe)
                    GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(
                          profileId: msg['sender_id'],
                          myProfileId: widget.myProfileId,
                          accentColor: widget.accentColor,
                          onMessage: widget.onStartPrivateChat != null ? (id, name) async {
                            await widget.onStartPrivateChat!(id, name);
                          } : null,
                        )));
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(
                            msg['sender_name'],
                            style: TextStyle(
                              color: senderColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.open_in_new, size: 9, color: senderColor.withOpacity(0.5)),
                        ]),
                      ),
                    ),
                  Text(
                    msg['text'],
                    style: TextStyle(
                      color: isDeleted ? Colors.white30 : Colors.white,
                      fontSize: 14.5,
                      fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _timeStr(msg['created_at']),
                    style: const TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _buildDateSeparator(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        const Expanded(child: Divider(color: Colors.white12)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w500)),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider(color: Colors.white12)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(
          child: Column(children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                SpringButton(
                  onTap: () => Navigator.pop(context),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(10),
                    borderRadius: BorderRadius.circular(12),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: widget.isGroup
                      ? _showGroupInfo
                      : (widget.otherProfileId != null
                          ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(
                              profileId: widget.otherProfileId!,
                              myProfileId: widget.myProfileId,
                              accentColor: widget.accentColor,
                              onMessage: widget.onStartPrivateChat,
                            )))
                          : null),
                  child: CircleAvatar(
                    backgroundColor: widget.isGroup ? Colors.purpleAccent.withOpacity(0.5) : widget.accentColor.withOpacity(0.4),
                    radius: 22,
                    child: widget.isGroup
                        ? const Icon(Icons.groups, color: Colors.white)
                        : Text(widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.isGroup
                        ? _showGroupInfo
                        : (widget.otherProfileId != null
                            ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(
                                profileId: widget.otherProfileId!,
                                myProfileId: widget.myProfileId,
                                accentColor: widget.accentColor,
                                onMessage: widget.onStartPrivateChat,
                              )))
                            : null),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        widget.isGroup
                            ? '${_members.length} members • Tap for info'
                            : (widget.otherProfileId != null ? 'Tap to view profile' : 'Private Chat'),
                        style: TextStyle(color: widget.accentColor.withOpacity(0.8), fontSize: 12),
                      ),
                    ]),
                  ),
                ),
                if (widget.isGroup)
                  IconButton(
                    icon: Icon(Icons.info_outline, color: widget.accentColor),
                    onPressed: _showGroupInfo,
                  ),
              ]),
            ),
            const Divider(height: 1, color: Colors.white10),

            // ── Messages ──
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: widget.accentColor))
                  : _messages.isEmpty
                      ? Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.chat_bubble_outline, color: Colors.white24, size: 48),
                            const SizedBox(height: 12),
                            Text('No messages yet. Say hi! 👋',
                                style: AppTheme.labelSmall.copyWith(color: Colors.white38)),
                          ]),
                        )
                      : ListView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          children: _buildMessageWidgets(context),
                        ),
            ),

            // ── Input ──
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                border: const Border(top: BorderSide(color: Colors.white10)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(children: [
                Expanded(
                  child: GlassContainer(
                    borderRadius: BorderRadius.circular(30),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                    child: TextField(
                      controller: _msgController,
                      style: const TextStyle(color: Colors.white),
                      maxLines: null,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Colors.white38),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SpringButton(
                  onTap: _sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [widget.accentColor, Colors.blueAccent]),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: widget.accentColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
