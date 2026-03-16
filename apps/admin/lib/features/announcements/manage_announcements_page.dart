import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'create_announcement_page.dart';

class ManageAnnouncementsPage extends ConsumerStatefulWidget {
  const ManageAnnouncementsPage({super.key});

  @override
  ConsumerState<ManageAnnouncementsPage> createState() => _ManageAnnouncementsPageState();
}

class _ManageAnnouncementsPageState extends ConsumerState<ManageAnnouncementsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _announcements = [];

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
  }

  Future<void> _fetchAnnouncements() async {
    setState(() => _isLoading = true);
    try {
      final list = await ref.read(adminRepositoryProvider).getAnnouncements();
      if (mounted) setState(() => _announcements = list);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAnnouncement(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Announcement?', style: TextStyle(color: Colors.white)),
        content: const Text('This action cannot be undone.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      )
    );

    if (confirm != true) return;

    try {
      await ref.read(adminRepositoryProvider).deleteAnnouncement(id);
      _fetchAnnouncements();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Announcement deleted'), backgroundColor: Colors.redAccent));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openCreateOrEdit([Map<String, dynamic>? announcement]) async {
    final shouldRefresh = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateAnnouncementPage(existingAnnouncement: announcement)),
    );
    if (shouldRefresh == true) {
      _fetchAnnouncements();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateOrEdit,
        backgroundColor: AppTheme.adminPrimary,
        icon: const Icon(Icons.campaign, color: Colors.white),
        label: const Text('New Broadcast', style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
                      : _announcements.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.campaign, color: Colors.white24, size: 64),
                                  const SizedBox(height: 16),
                                  Text('No broadcasts yet', style: const TextStyle(color: Colors.white54, fontSize: 16)),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _fetchAnnouncements,
                              color: AppTheme.adminPrimary,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16).copyWith(bottom: 100),
                                itemCount: _announcements.length,
                                itemBuilder: (context, index) {
                                  final announcement = _announcements[index];
                                  return _buildAnnouncementCard(announcement);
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

  Widget _buildHeader(BuildContext context) {
    return Padding(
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
          Text('Global Broadcasts', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(Map<String, dynamic> act) {
    final date = DateTime.tryParse(act['\$createdAt'] ?? '') ?? DateTime.now();
    final timeStr = timeago.format(date);
    String target = act['target_role'] ?? 'all';
    
    IconData targetIcon = Icons.public;
    Color targetColor = Colors.white54;
    
    if (target == 'student') { targetIcon = Icons.school; targetColor = Colors.orangeAccent; }
    else if (target == 'teacher') { targetIcon = Icons.person; targetColor = Colors.purpleAccent; }
    else if (target == 'class') { targetIcon = Icons.class_; targetColor = Colors.tealAccent; }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.adminPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.campaign, color: AppTheme.adminPrimary, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        act['title'] ?? 'No Title',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(targetIcon, size: 14, color: targetColor),
                          const SizedBox(width: 4),
                          Text(
                            target.toUpperCase(),
                            style: TextStyle(color: targetColor, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          Text('• $timeStr', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.white70, size: 20),
                  onPressed: () => _openCreateOrEdit(act),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                  onPressed: () => _deleteAnnouncement(act['id']),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              act['content'] ?? 'No Content',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
