import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class CampusVoiceStaffPage extends ConsumerStatefulWidget {
  const CampusVoiceStaffPage({super.key});

  @override
  ConsumerState<CampusVoiceStaffPage> createState() => _CampusVoiceStaffPageState();
}

class _CampusVoiceStaffPageState extends ConsumerState<CampusVoiceStaffPage> {
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  final _postController = TextEditingController();
  final _titleController = TextEditingController();
  bool _isPosting = false;
  RealtimeSubscription? _subscription;
  late final Client _client;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadPosts();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.campusVoicesCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (mounted) {
        _loadPosts();
      }
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    if (_posts.isEmpty) setState(() => _isLoading = true);
    try {
      final databases = Databases(_client);

      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.campusVoicesCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(50)],
      );

      if (mounted) {
        setState(() {
          _posts = response.documents.map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            data['created_at'] = doc.$createdAt;
            return data;
          }).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitPost() async {
    if (_titleController.text.trim().isEmpty || _postController.text.trim().isEmpty) return;

    setState(() => _isPosting = true);
    try {
      final account = Account(_client);
      final databases = Databases(_client);

      final user = await account.get();

      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.campusVoicesCollection,
        documentId: ID.unique(),
        data: {
          'user_id': user.$id,
          'title': _titleController.text.trim(),
          'content': _postController.text.trim(),
          'status': 'approved', // Staff posts might be auto-approved
          'likes': 0,
        },
      );
      _titleController.clear();
      _postController.clear();
      if (mounted) Navigator.pop(context);
      await _loadPosts();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to post: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  Future<void> _likePost(String postId, int currentLikes) async {
    try {
      final databases = Databases(_client);

      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.campusVoicesCollection,
        documentId: postId,
        data: {'likes': currentLikes + 1},
      );
      await _loadPosts();
    } catch (_) {}
  }

  void _showPostDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: GlassContainer(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Staff Announcement / Post', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: _titleController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Title',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _postController,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Message content...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  onPressed: _isPosting ? () {} : _submitPost,
                  text: _isPosting ? 'Posting...' : 'Post to Campus Voice',
                  gradient: const LinearGradient(colors: [AppTheme.teacherSecondary, AppTheme.teacherPrimary]),
                  isLoading: _isPosting,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Campus Voice - Faculty', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPosts,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
          : _posts.isEmpty
              ? const Center(child: Text('No posts yet.', style: TextStyle(color: Colors.white54)))
              : RefreshIndicator(
                  onRefresh: _loadPosts,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: _posts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _buildPostCard(_posts[index]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showPostDialog,
        backgroundColor: AppTheme.teacherSecondary,
        icon: const Icon(Icons.edit, color: Colors.white),
        label: const Text('New Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final String status = post['status'] ?? 'pending';
    final Color statusColor = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.redAccent : Colors.orangeAccent;
    final String authorName = post['profiles']?['full_name'] ?? 'Unknown';
    final int likes = post['likes'] ?? 0;

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.teacherSecondary.withOpacity(0.2),
                child: Text(authorName.isNotEmpty ? authorName[0].toUpperCase() : '?', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(authorName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(_formatTime(post['created_at']), style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: statusColor.withOpacity(0.5))),
                child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(post['title'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(post['content'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: () => _likePost(post['id'], likes),
                child: Row(
                  children: [
                    const Icon(Icons.thumb_up_alt_outlined, color: AppTheme.teacherSecondary, size: 20),
                    const SizedBox(width: 6),
                    Text('$likes', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(String? ts) {
    if (ts == null) return '';
    final dt = DateTime.tryParse(ts);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}
