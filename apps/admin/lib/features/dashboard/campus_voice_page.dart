import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class CampusVoicePage extends ConsumerStatefulWidget {
  const CampusVoicePage({super.key});

  @override
  ConsumerState<CampusVoicePage> createState() => _CampusVoicePageState();
}

class _CampusVoicePageState extends ConsumerState<CampusVoicePage> {
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('campus_voices')
          .select('*, profiles!inner(full_name)')
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _posts = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(String postId, String status) async {
    try {
      await Supabase.instance.client
          .from('campus_voices')
          .update({'status': status})
          .eq('id', postId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Post ${status == 'approved' ? 'approved' : 'rejected'}!'), backgroundColor: Colors.green),
      );
      await _loadPosts();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deletePost(String postId) async {
    try {
      await Supabase.instance.client
          .from('campus_voices')
          .delete()
          .eq('id', postId);
      await _loadPosts();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Campus Voice Moderation', style: TextStyle(color: Colors.white)),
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
        ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
        : _posts.isEmpty
          ? const Center(child: Text('No campus voice posts yet.', style: TextStyle(color: Colors.white54)))
          : RefreshIndicator(
              onRefresh: _loadPosts,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                itemCount: _posts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _buildPostCard(_posts[index]),
              ),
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
                backgroundColor: AppTheme.adminPrimary.withOpacity(0.2),
                child: Text(authorName.isNotEmpty ? authorName[0].toUpperCase() : '?', style: const TextStyle(color: AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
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
              const Icon(Icons.thumb_up_alt_outlined, size: 16, color: Colors.white38),
              const SizedBox(width: 4),
              Text('$likes', style: const TextStyle(color: Colors.white38, fontSize: 12)),
              const Spacer(),
              if (status != 'approved')
                IconButton(
                  icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                  onPressed: () => _updateStatus(post['id'], 'approved'),
                  tooltip: 'Approve',
                  iconSize: 20,
                ),
              if (status != 'rejected')
                IconButton(
                  icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                  onPressed: () => _updateStatus(post['id'], 'rejected'),
                  tooltip: 'Reject',
                  iconSize: 20,
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white38),
                onPressed: () => _deletePost(post['id']),
                tooltip: 'Delete',
                iconSize: 20,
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
