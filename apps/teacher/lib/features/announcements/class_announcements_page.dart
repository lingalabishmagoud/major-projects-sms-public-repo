import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class ClassAnnouncementsPage extends StatefulWidget {
  const ClassAnnouncementsPage({super.key});

  @override
  State<ClassAnnouncementsPage> createState() => _ClassAnnouncementsPageState();
}

class _ClassAnnouncementsPageState extends State<ClassAnnouncementsPage> {
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoading = true;
  RealtimeSubscription? _subscription;
  late final Client _client;

  @override
  void initState() {
    super.initState();
    _client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _loadAnnouncements();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.announcementsCollection}.documents',
    ]);
    
    _subscription?.stream.listen((event) {
      if (mounted) _loadAnnouncements();
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  Future<void> _loadAnnouncements() async {
    if (_announcements.isEmpty) setState(() => _isLoading = true);
    try {
      final databases = Databases(_client);
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [
          Query.orderDesc(r'$createdAt'),
        ],
      );
      if (mounted) {
        setState(() {
          _announcements = response.documents.map((d) {
            final data = d.data;
            data['created_at'] = d.$createdAt;
            return data;
          }).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                 Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          padding: const EdgeInsets.all(10),
                          borderRadius: BorderRadius.circular(12),
                          child: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text('BROADCASTS', style: AppTheme.titleLarge),
                      const Spacer(),
                      GestureDetector(
                        onTap: _loadAnnouncements,
                        child: const Icon(Icons.refresh, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading 
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
                    : _announcements.isEmpty
                      ? const Center(child: Text('No announcements available', style: TextStyle(color: Colors.white54)))
                      : RefreshIndicator(
                          onRefresh: _loadAnnouncements,
                          color: AppTheme.teacherSecondary,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(20),
                            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                            itemCount: _announcements.length,
                            separatorBuilder: (c, i) => const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              final item = _announcements[index];
                              return _buildAnnouncementCard(item, index);
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(Map<String, dynamic> item, int index) {
    bool isImportant = (item['target_role'] == 'all' || item['target_role'] == 'teacher');
    Color color = isImportant ? AppTheme.teacherSecondary : Colors.blueAccent;

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color),
                ),
                child: Text(
                  (item['target_role'] ?? 'General').toString().toUpperCase(), 
                  style: TextStyle(
                    color: color, 
                    fontSize: 10, 
                    fontWeight: FontWeight.bold
                  )
                ),
              ),
              Text(_formatTime(item['created_at']), style: AppTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(item['title'] ?? 'Notice', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(item['content'] ?? '', style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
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
