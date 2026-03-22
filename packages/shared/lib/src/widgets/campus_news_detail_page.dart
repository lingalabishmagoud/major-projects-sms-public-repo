import 'package:flutter/material.dart';
import '../../shared.dart';

class CampusNewsDetailPage extends StatelessWidget {
  final Map<String, dynamic> newsItem;

  const CampusNewsDetailPage({super.key, required this.newsItem});

  @override
  Widget build(BuildContext context) {
    final title = newsItem['title'] ?? 'Notice';
    final description = newsItem['description'] ?? '';
    final imageUrl = ImageUtils.formatImageUrl(newsItem['image_url'] ?? '');

    // Poster details
    final pName = newsItem['poster_name'] ?? 'Unknown';
    final pRole = newsItem['poster_role'] ?? 'student';
    final rNo = newsItem['roll_number'] ?? '';
    final branch = newsItem['branch'] ?? '';
    final year = newsItem['year'] ?? '';
    final sem = newsItem['semester'] ?? '';
    final dept = newsItem['department'] ?? '';
    final yearSem = year.isNotEmpty && sem.isNotEmpty ? '$year / $sem' : (year.isNotEmpty ? year : sem);

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: imageUrl.isNotEmpty ? 300 : 150,
                pinned: true,
                backgroundColor: Colors.transparent,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    title,
                    style: const TextStyle(shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                  ),
                  background: imageUrl.isNotEmpty
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: Colors.white10,
                                child: const Center(
                                  child: Icon(Icons.broken_image_rounded, size: 60, color: Colors.white24),
                                ),
                              ),
                            ),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.transparent, Colors.black87],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Container(
                          color: AppTheme.neonPurple.withValues(alpha: 0.3),
                          child: const Icon(Icons.newspaper, size: 80, color: Colors.white24),
                        ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassContainer(
                        padding: const EdgeInsets.all(20),
                        borderRadius: BorderRadius.circular(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.person, color: AppTheme.neonCyan, size: 20),
                                SizedBox(width: 8),
                                Text('Posted By', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(pName, style: AppTheme.displayLarge.copyWith(fontSize: 20)),
                            const SizedBox(height: 8),
                            if (pRole == 'student') ...[
                              _buildDetailRow(Icons.badge, 'Roll No', rNo),
                              _buildDetailRow(Icons.school, 'Branch', branch),
                              _buildDetailRow(Icons.calendar_today, 'Year / Sem', yearSem),
                            ] else if (pRole == 'teacher') ...[
                              _buildDetailRow(Icons.business, 'Department', dept),
                              _buildDetailRow(Icons.workspace_premium, 'Role', 'Faculty Member'),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Article Content', style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      const SizedBox(height: 12),
                      Text(
                        description,
                        style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.6),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String val) {
    if (val.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 16),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Expanded(child: Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
        ],
      ),
    );
  }
}
