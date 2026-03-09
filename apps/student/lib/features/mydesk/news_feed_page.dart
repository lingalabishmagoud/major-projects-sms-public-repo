import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'create_news_page.dart';

class NewsFeedPage extends StatelessWidget {
  const NewsFeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: 3,
                    itemBuilder: (context, index) => _buildNewsCard(index),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            right: 24,
            child: FloatingActionButton(
              backgroundColor: AppTheme.neonPink,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubmitNewsPage())),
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
        ],
      ),
    );
  }

  Widget _buildNewsCard(int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 150,
              decoration: const BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                 image: DecorationImage(image: NetworkImage('https://picsum.photos/400/200'), fit: BoxFit.cover),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(radius: 12, backgroundImage: NetworkImage('https://i.pravatar.cc/150')),
                      const SizedBox(width: 8),
                      const Text('John Doe • 2h ago', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Tech Fest 2026 Announced!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 8),
                  const Text('The annual tech simpo is back with bigger prizes and more events...', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                       Icon(Icons.favorite_border, color: Colors.pinkAccent),
                       SizedBox(width: 6),
                       Text('24', style: TextStyle(color: Colors.pinkAccent)),
                       SizedBox(width: 16),
                       Icon(Icons.comment_outlined, color: Colors.white54),
                       SizedBox(width: 6),
                       Text('12', style: TextStyle(color: Colors.white54)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
