import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// ── Date/time helpers ──────────────────────────────────────────────────────
String _dateLabel(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(dt.year, dt.month, dt.day);
  if (d == today) return 'Today';
  if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

Color _senderColor(String senderId) {
  const colors = [
    Color(0xFF00D4FF), Color(0xFF7CFC00), Color(0xFFFF6B6B),
    Color(0xFFFFD700), Color(0xFFDA70D6), Color(0xFFFF8C00),
    Color(0xFF00FA9A), Color(0xFFFF69B4),
  ];
  int hash = 0;
  for (final c in senderId.codeUnits) { hash = (hash * 31 + c) & 0x7FFFFFFF; }
  return colors[hash % colors.length];
}

// ─────────────────────────────────────────────────────────────────────────────
//  ADMIN CHAT PAGE
// ─────────────────────────────────────────────────────────────────────────────
class AdminChatPage extends ConsumerStatefulWidget {
  const AdminChatPage({super.key});
  @override
  ConsumerState<AdminChatPage> createState() => _AdminChatPageState();
}

class _AdminChatPageState extends ConsumerState<AdminChatPage> {
  late Databases _db;
  late Account _account;
  String? _myProfileId;
  String? _myName;
  List<Map<String, dynamic>> _conversations = [];
  List<Map<String, dynamic>> _classes = [];
  bool _isLoading = true;
  final _searchCtrl = TextEditingController();
  String _search = '';

  // All profiles for member management
  List<Map<String, dynamic>> _allProfiles = [];

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _initAdmin();
  }

  Future<void> _initAdmin() async {
    try {
      final user = await _account.get();
      final profileRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (profileRes.documents.isNotEmpty) {
        _myProfileId = profileRes.documents.first.$id;
        _myName = profileRes.documents.first.data['full_name'] ?? 'Admin';
      }
    } catch (_) {}
    await _loadClasses();
    await _loadConversations();
  }

  Future<void> _loadClasses() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(100)],
      );
      _classes = res.documents.map((d) => {'id': d.$id, 'name': d.data['name'] ?? 'Class'}).toList();
    } catch (_) {}
  }

  Future<void> _loadConversations() async {
    try {
      // Admin ONLY sees group chats — private chats are completely hidden
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        queries: [
          Query.equal('type', 'group'),  // ← strict filter: groups only
          Query.limit(200),
          Query.orderDesc(r'$createdAt'),
        ],
      );
      final convos = res.documents.map((d) => {
        'id': d.$id,
        'type': d.data['type'] ?? 'group',
        'name': d.data['name'] ?? 'Chat',
        'last_message': d.data['last_message'] ?? '',
        'last_message_at': d.data['last_message_at'],
        'class_id': d.data['class_id'] ?? '',
      }).toList();
      if (mounted) setState(() { _conversations = convos; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAllProfiles() async {
    if (_allProfiles.isNotEmpty) return;
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.limit(500)],
      );
      _allProfiles = res.documents.map((d) => {
        'id': d.$id,
        'name': d.data['full_name'] ?? 'Unknown',
        'role': d.data['role'] ?? 'student',
      }).toList();
    } catch (_) {}
  }

  // Create a CLASS GROUP CHAT for a specific class
  Future<void> _createClassGroup(String classId, String className) async {
    if (_myProfileId == null) return;

    // Check if group already exists for this class
    final existing = _conversations.where((c) => c['class_id'] == classId && c['type'] == 'group');
    if (existing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group already exists for this class'), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      final convId = ID.unique();
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: convId,
        data: {
          'type': 'group',
          'name': '$className Group 🎓',
          'class_id': classId,
          'created_by': _myProfileId!,
          'last_message': 'Group created by Admin',
          'last_message_at': DateTime.now().toUtc().toIso8601String(),
        },
      );

      // Add admin as group admin
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: ID.unique(),
        data: {'conversation_id': convId, 'user_id': _myProfileId!, 'role': 'admin', 'user_name': _myName ?? 'Admin'},
      );

      // ── Add students from profilesCollection (class_id match) ──
      // The student chat app uses profilesCollection document IDs as user_id,
      // so we MUST use profilesCollection here — NOT studentsCollection.
      try {
        final studentRes = await _db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [
            Query.equal('role', 'student'),
            Query.equal('class_id', classId),
            Query.equal('is_active', true),
            Query.limit(500),
          ],
        );
        for (final d in studentRes.documents) {
          try {
            await _db.createDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.conversationMembersCollection,
              documentId: ID.unique(),
              data: {'conversation_id': convId, 'user_id': d.$id, 'role': 'member', 'user_name': d.data['full_name'] ?? 'Student'},
            );
          } catch (_) {}
        }
      } catch (_) {}

      // ── Add teachers from profilesCollection (class subjects join) ──
      try {
        final teacherRes = await _db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classSubjectsCollection,
          queries: [Query.equal('class_id', classId), Query.limit(100)],
        );
        final addedTeachers = <String>{};
        for (final d in teacherRes.documents) {
          final tid = d.data['teacher_id'] ?? '';
          if (tid.isEmpty || addedTeachers.contains(tid)) continue;
          addedTeachers.add(tid);
          // Lookup teacher profile (by their profile doc, not teachers collection)
          try {
            final tProfiles = await _db.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.profilesCollection,
              queries: [Query.equal('role', 'teacher'), Query.limit(1)],
            );
            // Try to find by teacher_id field or fallback to teachers collection
            try {
              final tDoc = await _db.getDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.profilesCollection,
                documentId: tid,
              );
              await _db.createDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.conversationMembersCollection,
                documentId: ID.unique(),
                data: {'conversation_id': convId, 'user_id': tid, 'role': 'member', 'user_name': tDoc.data['full_name'] ?? 'Teacher'},
              );
            } catch (_) {
              // Fallback: try teachersCollection
              try {
                final tDoc = await _db.getDocument(
                  databaseId: AppwriteConstants.databaseId,
                  collectionId: AppwriteConstants.teachersCollection,
                  documentId: tid,
                );
                // Also look up teacher profile doc by user_id
                final tProfRes = await _db.listDocuments(
                  databaseId: AppwriteConstants.databaseId,
                  collectionId: AppwriteConstants.profilesCollection,
                  queries: [Query.equal('user_id', tDoc.data['user_id'] ?? ''), Query.limit(1)],
                );
                final profId = tProfRes.documents.isNotEmpty ? tProfRes.documents.first.$id : tid;
                final profName = tProfRes.documents.isNotEmpty
                    ? (tProfRes.documents.first.data['full_name'] ?? 'Teacher')
                    : (tDoc.data['full_name'] ?? 'Teacher');
                if (!addedTeachers.contains(profId)) {
                  addedTeachers.add(profId);
                  await _db.createDocument(
                    databaseId: AppwriteConstants.databaseId,
                    collectionId: AppwriteConstants.conversationMembersCollection,
                    documentId: ID.unique(),
                    data: {'conversation_id': convId, 'user_id': profId, 'role': 'member', 'user_name': profName},
                  );
                }
              } catch (_) {}
            }
            tProfiles; // suppress unused warning
          } catch (_) {}
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Group "$className Group" created with all members!'), backgroundColor: Colors.green),
        );
        _loadConversations();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _showCreateGroupSheet() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: AppTheme.adminPrimary.withOpacity(0.3)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text('Create Class Group', style: AppTheme.titleLarge.copyWith(color: AppTheme.adminPrimary)),
          const SizedBox(height: 4),
          const Text('Select a class to auto-create its group chat', style: TextStyle(color: Colors.white38, fontSize: 13)),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          Expanded(
            child: _classes.isEmpty
                ? const Center(child: Text('No classes found', style: TextStyle(color: Colors.white38)))
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: _classes.map((cls) {
                      final hasGroup = _conversations.any((c) => c['class_id'] == cls['id'] && c['type'] == 'group');
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: hasGroup ? Colors.white10 : Colors.white10,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: hasGroup ? Colors.white12 : AppTheme.adminPrimary.withOpacity(0.3)),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: hasGroup ? Colors.white12 : AppTheme.adminPrimary.withOpacity(0.2),
                            child: Icon(Icons.groups, color: hasGroup ? Colors.white38 : AppTheme.adminPrimary),
                          ),
                          title: Text(cls['name'], style: TextStyle(color: hasGroup ? Colors.white38 : Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text(hasGroup ? 'Group exists ✓' : 'Tap to create group', style: TextStyle(color: hasGroup ? Colors.green.withOpacity(0.7) : Colors.white38, fontSize: 12)),
                          trailing: hasGroup
                              ? Icon(Icons.check_circle, color: Colors.green.withOpacity(0.7))
                              : Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(gradient: AppTheme.adminGradient, borderRadius: BorderRadius.circular(12)),
                                  child: const Text('Create', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                          onTap: hasGroup ? null : () {
                            Navigator.pop(ctx);
                            _createClassGroup(cls['id'], cls['name']);
                          },
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ]),
      ),
    );
  }

  void _openChat(Map<String, dynamic> chat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminChatDetailScreen(
          convId: chat['id'],
          name: chat['name'],
          isGroup: chat['type'] == 'group',
          myProfileId: _myProfileId ?? '',
          myName: _myName ?? 'Admin',
        ),
      ),
    ).then((_) => _loadConversations());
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
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ADMIN', style: AppTheme.labelSmall.copyWith(color: AppTheme.adminPrimary, letterSpacing: 2)),
                  Text('MESSAGES', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                ]),
                Row(children: [
                  SpringButton(
                    onTap: _showCreateGroupSheet,
                    child: GlassContainer(
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(16),
                      child: const Icon(Icons.group_add, color: AppTheme.adminPrimary),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          // Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GlassContainer(
              borderRadius: BorderRadius.circular(16),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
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
          // List
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                : filtered.isEmpty
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.mark_chat_unread_outlined, color: Colors.white24, size: 64),
                          const SizedBox(height: 16),
                          Text('No group chats yet', style: AppTheme.bodyMedium.copyWith(color: Colors.white38)),
                          const SizedBox(height: 8),
                          Text('Tap the 👥 button to create class groups', style: AppTheme.labelSmall.copyWith(color: Colors.white24)),
                        ]),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadConversations,
                        color: AppTheme.adminPrimary,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          physics: const BouncingScrollPhysics(),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final chat = filtered[index];
                            final isGroup = chat['type'] == 'group';
                            return SpringButton(
                              onTap: () => _openChat(chat),
                              child: GlassContainer(
                                padding: const EdgeInsets.all(16),
                                borderRadius: BorderRadius.circular(24),
                                child: Row(children: [
                                  Container(
                                    width: 52, height: 52,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: isGroup
                                          ? AppTheme.adminGradient
                                          : LinearGradient(colors: [AppTheme.adminPrimary.withOpacity(0.4), Colors.purple.withOpacity(0.3)]),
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
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.adminPrimary.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text('ADMIN', style: TextStyle(color: AppTheme.adminPrimary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                        ),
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
//  ADMIN CHAT DETAIL SCREEN  (with admin powers: delete any msg, manage members)
// ─────────────────────────────────────────────────────────────────────────────
class AdminChatDetailScreen extends StatefulWidget {
  final String convId;
  final String name;
  final bool isGroup;
  final String myProfileId;
  final String myName;

  const AdminChatDetailScreen({
    super.key,
    required this.convId,
    required this.name,
    required this.isGroup,
    required this.myProfileId,
    required this.myName,
  });

  @override
  State<AdminChatDetailScreen> createState() => _AdminChatDetailScreenState();
}

class _AdminChatDetailScreenState extends State<AdminChatDetailScreen> {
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
          Query.limit(200),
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
          Future.delayed(const Duration(milliseconds: 100), () {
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
        'doc_id': d.$id,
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

  Future<void> _removeMember(String docId, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Remove Member', style: TextStyle(color: Colors.white)),
        content: Text('Remove "$name" from this group?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _db.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.conversationMembersCollection,
          documentId: docId,
        );
        _loadMembers();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _makeAdmin(String docId, String name) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: docId,
        data: {'role': 'admin'},
      );
      _loadMembers();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name is now a group admin ✅'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _showMsgOptions(Map<String, dynamic> msg) {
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
          // Admin can ALWAYS delete any message
          ListTile(
            leading: const Icon(Icons.delete_sweep, color: Colors.redAccent),
            title: const Text('Delete for Everyone', style: TextStyle(color: Colors.redAccent)),
            subtitle: const Text('Admin power – removes from all devices', style: TextStyle(color: Colors.white38, fontSize: 11)),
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: AppTheme.adminPrimary.withOpacity(0.3)),
          ),
          child: Column(children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${_members.length} members', style: const TextStyle(color: Colors.white38)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppTheme.adminPrimary.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: const Text('You are the Group Admin', style: TextStyle(color: AppTheme.adminPrimary, fontSize: 12)),
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white10),
            Expanded(
              child: ListView(
                children: _members.map((m) {
                  final isGroupAdmin = m['role'] == 'admin';
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isGroupAdmin ? Colors.orangeAccent.withOpacity(0.3) : AppTheme.adminPrimary.withOpacity(0.2),
                      child: Text(m['user_name'].isNotEmpty ? m['user_name'][0] : '?',
                          style: TextStyle(color: isGroupAdmin ? Colors.orangeAccent : AppTheme.adminPrimary)),
                    ),
                    title: Text(m['user_name'], style: const TextStyle(color: Colors.white)),
                    subtitle: Text(isGroupAdmin ? 'Group Admin' : 'Member', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    trailing: PopupMenuButton<String>(
                      color: const Color(0xFF1A1A2E),
                      icon: const Icon(Icons.more_vert, color: Colors.white38),
                      onSelected: (val) async {
                        if (val == 'admin') await _makeAdmin(m['doc_id'], m['user_name']);
                        if (val == 'remove') await _removeMember(m['doc_id'], m['user_name']);
                        setS(() {});
                      },
                      itemBuilder: (ctx) => [
                        if (!isGroupAdmin)
                          const PopupMenuItem(value: 'admin', child: Row(children: [
                            Icon(Icons.star, color: Colors.orangeAccent, size: 18),
                            SizedBox(width: 8),
                            Text('Make Group Admin', style: TextStyle(color: Colors.white)),
                          ])),
                        const PopupMenuItem(value: 'remove', child: Row(children: [
                          Icon(Icons.person_remove, color: Colors.redAccent, size: 18),
                          SizedBox(width: 8),
                          Text('Remove from Group', style: TextStyle(color: Colors.redAccent)),
                        ])),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return ''; }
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
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(children: [
              // Header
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
                      radius: 22,
                      backgroundColor: widget.isGroup ? AppTheme.adminPrimary.withOpacity(0.6) : Colors.purple.withOpacity(0.4),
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
                        Text(widget.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(
                          widget.isGroup ? '${_members.length} members • Tap to manage' : 'Private Chat',
                          style: const TextStyle(color: AppTheme.adminPrimary, fontSize: 12),
                        ),
                      ]),
                    ),
                  ),
                  if (widget.isGroup)
                    IconButton(
                      icon: const Icon(Icons.manage_accounts, color: AppTheme.adminPrimary),
                      onPressed: _showGroupInfo,
                    ),
                ]),
              ),

              // Messages
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                    : _messages.isEmpty
                        ? Center(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.chat_bubble_outline, color: Colors.white24, size: 48),
                              const SizedBox(height: 12),
                              Text('No messages yet', style: AppTheme.labelSmall.copyWith(color: Colors.white38)),
                            ]),
                          )
                        : ListView(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                            children: () {
                              final widgets = <Widget>[];
                              String? lastLabel;
                              for (final msg in _messages) {
                                final isMe = msg['isMe'] as bool;
                                final isDeleted = msg['is_deleted'] as bool;
                                final senderColor = isMe ? AppTheme.adminPrimary : _senderColor(msg['sender_id']);
                                // Date separator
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
                                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                        decoration: BoxDecoration(
                                          color: isDeleted ? Colors.white10
                                              : isMe ? AppTheme.adminPrimary.withOpacity(0.2)
                                              : Colors.white.withOpacity(0.07),
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(18),
                                            topRight: const Radius.circular(18),
                                            bottomLeft: isMe ? const Radius.circular(18) : Radius.zero,
                                            bottomRight: isMe ? Radius.zero : const Radius.circular(18),
                                          ),
                                          border: Border.all(
                                            color: isDeleted ? Colors.transparent
                                                : isMe ? AppTheme.adminPrimary.withOpacity(0.4) : Colors.white12,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            if (widget.isGroup && !isMe)
                                              Padding(
                                                padding: const EdgeInsets.only(bottom: 4),
                                                child: Text(
                                                  msg['sender_name'],
                                                  style: TextStyle(color: senderColor, fontSize: 12, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                            Text(msg['text'],
                                                style: TextStyle(
                                                  color: isDeleted ? Colors.white30 : Colors.white,
                                                  fontSize: 14.5,
                                                  fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
                                                )),
                                            const SizedBox(height: 4),
                                            Text(_formatTime(msg['created_at']),
                                                style: const TextStyle(color: Colors.white38, fontSize: 10)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return widgets;
                            }(),
                          ),
              ),

              // Input
              Padding(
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
                          hintText: 'Send announcement...',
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
                        gradient: AppTheme.adminGradient,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppTheme.adminPrimary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
