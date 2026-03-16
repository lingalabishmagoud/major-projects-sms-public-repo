import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Shared helpers (duplicated from student app — same logic)
// ─────────────────────────────────────────────────────────────────────────────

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
  } catch (_) { return ''; }
}

Color _senderColor(String senderId) {
  final colors = [
    const Color(0xFF00D4FF),
    const Color(0xFF7CFC00),
    const Color(0xFFFF6B6B),
    const Color(0xFFFFD700),
    const Color(0xFFDA70D6),
    const Color(0xFFFF8C00),
    const Color(0xFF00FA9A),
    const Color(0xFFFF69B4),
  ];
  int hash = 0;
  for (final c in senderId.codeUnits) {
    hash = (hash * 31 + c) & 0x7FFFFFFF;
  }
  return colors[hash % colors.length];
}

// ─────────────────────────────────────────────────────────────────────────────
//  TEACHER CHAT PAGE
// ─────────────────────────────────────────────────────────────────────────────
class TeacherChatPage extends ConsumerStatefulWidget {
  const TeacherChatPage({super.key});
  @override
  ConsumerState<TeacherChatPage> createState() => _TeacherChatPageState();
}

class _TeacherChatPageState extends ConsumerState<TeacherChatPage> {
  late Databases _db;
  late Account _account;
  String? _myProfileId;
  String? _myName;
  String _myClassId = '';
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;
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
    _loadProfile().then((_) => _loadConversations());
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
        _myName = profileRes.documents.first.data['full_name'] ?? 'Teacher';
        _myClassId = profileRes.documents.first.data['class_id'] ?? '';
      }
    } catch (_) {}
  }

  Future<void> _loadConversations() async {
    if (_myProfileId == null) return;
    setState(() => _isLoading = true);
    try {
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
          convos.add({
            'id': convo.$id,
            'type': convo.data['type'] ?? 'group',
            'name': convo.data['name'] ?? 'Chat',
            'last_message': convo.data['last_message'] ?? '',
            'last_message_at': convo.data['last_message_at'],
          });
        } catch (_) {}
      }
      // Also scan groups by class_id (fixes admin-created groups)
      if (_myClassId.isNotEmpty) {
        try {
          final classGroupRes = await _db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationsCollection,
            queries: [Query.equal('type', 'group'), Query.equal('class_id', _myClassId), Query.limit(50)],
          );
          for (final convo in classGroupRes.documents) {
            if (myConvIds.contains(convo.$id)) continue;
            myConvIds.add(convo.$id);
            try {
              await _db.createDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.conversationMembersCollection,
                documentId: ID.unique(),
                data: {'conversation_id': convo.$id, 'user_id': _myProfileId!, 'role': 'member', 'user_name': _myName ?? 'Teacher'},
              );
            } catch (_) {}
            convos.add({
              'id': convo.$id, 'type': 'group',
              'name': convo.data['name'] ?? 'Class Group',
              'last_message': convo.data['last_message'] ?? '',
              'last_message_at': convo.data['last_message_at'],
            });
          }
        } catch (_) {}
      }
      convos.sort((a, b) {
        final ta = a['last_message_at']; final tb = b['last_message_at'];
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1; if (tb == null) return -1;
        return DateTime.parse(tb).compareTo(DateTime.parse(ta));
      });
      if (mounted) setState(() { _conversations = convos; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAllUsers() async {
    if (_allUsers.isNotEmpty) return;
    try {
      // Students
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'student'), Query.equal('is_active', true), Query.limit(300)],
      );
      for (final d in res.documents) {
        _allUsers.add({'id': d.$id, 'name': d.data['full_name'] ?? 'Student', 'role': 'student'});
      }
    } catch (_) {}
    try {
      // Other teachers
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'teacher'), Query.limit(100)],
      );
      for (final d in res.documents) {
        if (d.$id == _myProfileId) continue;
        _allUsers.add({'id': d.$id, 'name': d.data['full_name'] ?? 'Teacher', 'role': 'teacher'});
      }
    } catch (_) {}
  }

  Future<void> _startPrivateChat(String targetId, String targetName) async {
    if (_myProfileId == null) return;
    // Check existing
    for (final c in _conversations) {
      if (c['type'] == 'private') {
        try {
          final members = await _db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationMembersCollection,
            queries: [Query.equal('conversation_id', c['id']), Query.equal('user_id', targetId), Query.limit(1)],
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
        data: {'conversation_id': convId, 'user_id': targetId, 'role': 'member', 'user_name': targetName},
      );
      if (mounted) _openChat(convId, targetName, false);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openChat(String convId, String name, bool isGroup) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          convId: convId,
          name: name,
          isGroup: isGroup,
          myProfileId: _myProfileId ?? '',
          myName: _myName ?? 'Teacher',
          accentColor: AppTheme.teacherSecondary,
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
            color: const Color(0xFF0F2A1E),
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
                  hintText: 'Search students & teachers...',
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
                              u['role'] == 'teacher' ? '👩‍🏫 Teacher' : '🎓 Student',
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

  @override
  Widget build(BuildContext context) {
    final filtered = _conversations
        .where((c) => _search.isEmpty || c['name'].toString().toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('COMMUNICATIONS', style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 2)),
                  Text('MESSAGES', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                ]),
                SpringButton(
                  onTap: _showNewChatSheet,
                  child: GlassContainer(
                    padding: const EdgeInsets.all(12),
                    borderRadius: BorderRadius.circular(16),
                    child: const Icon(Icons.edit_square, color: AppTheme.teacherSecondary),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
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
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
                : filtered.isEmpty
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.chat_bubble_outline, color: Colors.white24, size: 64),
                          const SizedBox(height: 16),
                          Text('No conversations yet', style: AppTheme.bodyMedium.copyWith(color: Colors.white38)),
                          const SizedBox(height: 8),
                          Text('Tap ✏️ to message a student', style: AppTheme.labelSmall.copyWith(color: Colors.white24)),
                        ]),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadConversations,
                        color: AppTheme.teacherSecondary,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          physics: const BouncingScrollPhysics(),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final chat = filtered[index];
                            final isGroup = chat['type'] == 'group';
                            final lastAt = chat['last_message_at'];
                            final timeStr = lastAt != null ? _timeStr(lastAt) : '';
                            return SpringButton(
                              onTap: () => _openChat(chat['id'], chat['name'], isGroup),
                              child: GlassContainer(
                                padding: const EdgeInsets.all(16),
                                borderRadius: BorderRadius.circular(24),
                                child: Row(children: [
                                  Container(
                                    width: 52, height: 52,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: isGroup
                                          ? const LinearGradient(colors: [Colors.teal, Colors.green])
                                          : LinearGradient(colors: [AppTheme.teacherSecondary.withOpacity(0.6), Colors.teal.withOpacity(0.4)]),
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
                                        if (timeStr.isNotEmpty)
                                          Text(timeStr, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                      ]),
                                      const SizedBox(height: 4),
                                      Text(
                                        chat['last_message'].isNotEmpty ? chat['last_message'] : 'No messages yet',
                                        style: const TextStyle(color: Colors.white38, fontSize: 13),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ]),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isGroup)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text('GROUP', style: TextStyle(color: Colors.teal, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                    ),
                                ]),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CHAT DETAIL SCREEN  (Teacher-themed, same features as student)
// ─────────────────────────────────────────────────────────────────────────────
class ChatDetailScreen extends StatefulWidget {
  final String convId;
  final String name;
  final bool isGroup;
  final String myProfileId;
  final String myName;
  final bool isAdmin;
  final Color accentColor;
  final Future<void> Function(String targetId, String targetName)? onStartPrivateChat;

  const ChatDetailScreen({
    super.key,
    required this.convId,
    required this.name,
    required this.isGroup,
    required this.myProfileId,
    required this.myName,
    this.isAdmin = false,
    this.accentColor = AppTheme.teacherSecondary,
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
          color: const Color(0xFF0F2A1E),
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
          if (!isMe && widget.isGroup && widget.onStartPrivateChat != null)
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline, color: Colors.blueAccent),
              title: Text('Message ${msg['sender_name']} privately', style: const TextStyle(color: Colors.blueAccent)),
              onTap: () {
                Navigator.pop(ctx);
                widget.onStartPrivateChat!(msg['sender_id'], msg['sender_name']);
                Navigator.pop(context);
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
          color: const Color(0xFF0F2A1E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 28,
            backgroundColor: widget.accentColor.withOpacity(0.2),
            child: Icon(Icons.groups, color: widget.accentColor, size: 28),
          ),
          const SizedBox(height: 10),
          Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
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
                  trailing: (!isGroupAdmin && m['user_id'] != widget.myProfileId && widget.onStartPrivateChat != null)
                      ? GestureDetector(
                          onTap: () {
                            Navigator.pop(ctx);
                            widget.onStartPrivateChat!(m['user_id'], m['user_name']);
                            Navigator.pop(context);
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
                      : isGroupAdmin
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                              child: const Text('Admin', style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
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

  List<Widget> _buildMessageWidgets(BuildContext ctx) {
    final widgets = <Widget>[];
    String? lastLabel;
    for (final msg in _messages) {
      final isMe = msg['isMe'] as bool;
      final isDeleted = msg['is_deleted'] as bool;
      final senderColor = isMe ? widget.accentColor : _senderColor(msg['sender_id']);

      final createdAt = msg['created_at'];
      if (createdAt != null) {
        try {
          final dt = DateTime.parse(createdAt).toLocal();
          final label = _dateLabel(dt);
          if (label != lastLabel) {
            lastLabel = label;
            widgets.add(_buildDateSeparator(label));
          }
        } catch (_) {}
      }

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
                  color: isDeleted ? Colors.transparent : isMe ? widget.accentColor.withOpacity(0.3) : Colors.white12,
                ),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (widget.isGroup && !isMe)
                    GestureDetector(
                      onTap: widget.onStartPrivateChat != null
                          ? () {
                              widget.onStartPrivateChat!(msg['sender_id'], msg['sender_name']);
                              Navigator.pop(context);
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(
                            msg['sender_name'],
                            style: TextStyle(color: senderColor, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          if (widget.onStartPrivateChat != null) ...[
                            const SizedBox(width: 4),
                            Icon(Icons.arrow_forward_ios, size: 9, color: senderColor.withOpacity(0.6)),
                          ],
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
                  Text(_timeStr(msg['created_at']),
                      style: const TextStyle(color: Colors.white38, fontSize: 10)),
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
    final accent = widget.accentColor;
    return Scaffold(
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(
          child: Column(children: [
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
                  onTap: widget.isGroup ? _showGroupInfo : null,
                  child: CircleAvatar(
                    backgroundColor: widget.isGroup ? Colors.teal.withOpacity(0.5) : accent.withOpacity(0.4),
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
                    onTap: widget.isGroup ? _showGroupInfo : null,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        widget.isGroup ? '${_members.length} members • Tap for info' : 'Private Chat',
                        style: TextStyle(color: accent.withOpacity(0.8), fontSize: 12),
                      ),
                    ]),
                  ),
                ),
                if (widget.isGroup)
                  IconButton(
                    icon: Icon(Icons.info_outline, color: accent),
                    onPressed: _showGroupInfo,
                  ),
              ]),
            ),
            const Divider(height: 1, color: Colors.white10),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: accent))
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
                      gradient: LinearGradient(colors: [accent, Colors.teal]),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: accent.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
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
