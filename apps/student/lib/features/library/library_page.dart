import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock Book Data
    final books = [
      {'title': 'Introduction to Algorithms', 'author': 'Cormen, Leiserson', 'status': 'Available', 'cover': Colors.blueAccent},
      {'title': 'Clean Code', 'author': 'Robert C. Martin', 'status': 'Issued', 'due': 'Due in 2 days', 'cover': Colors.green},
      {'title': 'Artificial Intelligence', 'author': 'Russell & Norvig', 'status': 'Available', 'cover': Colors.purple},
      {'title': 'Design Patterns', 'author': 'Gang of Four', 'status': 'Reserved', 'cover': Colors.orange},
    ];

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                _buildSearchBar(),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: books.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return _buildBookCard(book);
                    },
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
          Text('DIGITAL LIBRARY', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        borderRadius: BorderRadius.circular(16),
        child: const TextField(
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search books, authors, ISBN...',
            hintStyle: TextStyle(color: Colors.white38),
            border: InputBorder.none,
            icon: Icon(Icons.search, color: Colors.white54),
          ),
        ),
      ),
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book) {
    final isAvailable = book['status'] == 'Available';
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 80,
            decoration: BoxDecoration(
              color: book['cover'] as Color,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(color: (book['cover'] as Color).withOpacity(0.5), blurRadius: 10, offset: const Offset(2, 4)),
              ],
            ),
            child: const Icon(Icons.book, color: Colors.white54), // Placeholder for cover image
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book['title'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(book['author'] as String, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isAvailable ? AppTheme.neonGreen.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        book['status'] as String,
                        style: TextStyle(color: isAvailable ? AppTheme.neonGreen : Colors.orange, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (book.containsKey('due')) ...[
                      const SizedBox(width: 8),
                      Text(book['due'] as String, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
                    ]
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
        ],
      ),
    );
  }
}
