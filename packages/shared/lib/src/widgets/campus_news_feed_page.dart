import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared.dart';
import 'campus_news_create_page.dart';
import 'campus_news_detail_page.dart';
import '../services/campus_news_service.dart';
import 'package:appwrite/models.dart' as appwrite_models;

class CampusNewsFeedPage extends ConsumerStatefulWidget {
  const CampusNewsFeedPage({super.key});

  @override
  ConsumerState<CampusNewsFeedPage> createState() => _CampusNewsFeedPageState();
}

class _CampusNewsFeedPageState extends ConsumerState<CampusNewsFeedPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _newsList = [];
  late final CampusNewsService _newsService;

  @override
  void initState() {
    super.initState();
    _newsService = ref.read(campusNewsServiceProvider);
    _loadNews();
  }

  Future<void> _loadNews() async {
    setState(() => _isLoading = true);
    try {
      final news = await _newsService.getNewsFeed();
      if (mounted) {
        setState(() {
          _newsList = news;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePost(String id) async {
    final curUser = ref.read(currentUserProvider).value;
    if (curUser == null) return;
    final String role = curUser.prefs.data['role'] ?? 'student';

    final post = _newsList.firstWhere((p) => p['\$id'] == id, orElse: () => {});
    if (post.isEmpty) return;

    final canDelete = role == 'admin' || post['poster_id'] == curUser.$id;
    if (!canDelete) return;

    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F2A1E),
        title: const Text('Delete Post', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this post?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _newsService.deleteNewsPost(id);
      _loadNews();
    }
  }

  String _formatTimeAgo(String dateStr) {
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final diff = DateTime.now().difference(date);
      if (diff.inDays > 0) {
        final d = diff.inDays;
        return '${d}d ago';
      }
      if (diff.inHours > 0) {
        final h = diff.inHours;
        return '${h}h ago';
      }
      if (diff.inMinutes > 0) {
        final m = diff.inMinutes;
        return '${m}m ago';
      }
      return 'Just now';
    } catch (_) {
      return 'Recently';
    }
  }

  @override
  Widget build(BuildContext context) {
    final curUserAsync = ref.watch(currentUserProvider);
    final curUser = curUserAsync.value;

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                      : _newsList.isEmpty
                          ? const Center(child: Text('No news available yet.', style: TextStyle(color: Colors.white54)))
                          : RefreshIndicator(
                              onRefresh: _loadNews,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(20),
                                physics: const BouncingScrollPhysics(),
                                itemCount: _newsList.length,
                                itemBuilder: (context, index) => _buildNewsCard(curUser, _newsList[index]),
                              ),
                            ),
                ),
              ],
            ),
          ),
          if (curUser != null && (curUser.prefs.data['role'] ?? 'student') != 'admin')
            Positioned(
              bottom: 24,
              right: 24,
              child: FloatingActionButton(
                heroTag: 'add_news_fab',
                backgroundColor: AppTheme.neonPink,
                onPressed: () async {
                  bool? result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CampusNewsCreatePage()));
                  if (result == true) {
                    _loadNews();
                  }
                },
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
          const SizedBox(width: 16),
          Text('CAMPUS NEWS', style: AppTheme.titleLarge),
          const Spacer(),
          SpringButton(
            onTap: _loadNews,
            child: const Icon(Icons.refresh_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCard(appwrite_models.User? currentUser, Map<String, dynamic> newsItem) {
    final id = newsItem['\$id'];
    final imageUrl = ImageUtils.formatImageUrl(newsItem['image_url'] ?? '');
    final title = newsItem['title'] ?? 'Notice';
    final pName = newsItem['poster_name'] ?? 'Unknown';
    final pRole = newsItem['poster_role'] ?? 'student';
    final timeAgo = _formatTimeAgo(newsItem['\$createdAt'] ?? '');
    final roleLabel = pRole == 'teacher' ? ' (Teacher)' : '';
    final authorLabel = pName + roleLabel;

    bool canDelete = false;
    if (currentUser != null) {
      final role = currentUser.prefs.data['role'] ?? 'student';
      if (role == 'admin' || newsItem['poster_id'] == currentUser.$id) {
        canDelete = true;
      }
    }

    // Role-based avatar color fallback
    final avatarColor = pRole == 'teacher' ? Colors.orangeAccent : Colors.pinkAccent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: SpringButton(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => CampusNewsDetailPage(newsItem: newsItem)));
        },
        child: GlassContainer(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image section
              if (imageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Image.network(
                    imageUrl,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 150,
                      color: Colors.white10,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.broken_image_rounded, size: 40, color: Colors.white24),
                            SizedBox(height: 8),
                            Text('Image unavailable', style: TextStyle(color: Colors.white24, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  height: 150,
                  decoration: const BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: const Center(
                    child: Icon(Icons.newspaper, size: 60, color: Colors.white24),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: avatarColor.withValues(alpha: 0.3),
                              child: Text(pName[0].toUpperCase(), style: TextStyle(color: avatarColor, fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(authorLabel, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(timeAgo, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                              ],
                            ),
                          ],
                        ),
                        if (canDelete)
                          GestureDetector(
                            onTap: () => _deletePost(id),
                            child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Text('Read Article', style: TextStyle(color: AppTheme.neonCyan, fontSize: 13, fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, color: AppTheme.neonCyan, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
