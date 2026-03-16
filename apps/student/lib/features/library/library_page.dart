import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _filtered = [];
  List<Map<String, dynamic>> _highDemand = [];
  List<Map<String, dynamic>> _myRequests = [];
  bool _loading = true;
  final TextEditingController _searchCtrl = TextEditingController();
  late final Databases _databases;
  late final TabController _tabController;
  String _selectedCategory = 'All';
  final List<String> _categories = ['All'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadBooks();
    _searchCtrl.addListener(_onSearch);
  }

  Future<void> _loadBooks() async {
    setState(() => _loading = true);
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.libraryCollection,
        queries: [Query.limit(100)],
      );
      if (mounted) {
        final books = res.documents.map((d) => {'id': d.$id, ...d.data}).toList();
        // Sort by checkout_count for high demand
        final demand = List<Map<String, dynamic>>.from(books)
          ..sort((a, b) => ((b['checkout_count'] ?? 0) as int).compareTo((a['checkout_count'] ?? 0) as int));
        
        // Build category list
        final cats = <String>{'All'};
        for (final b in books) {
          final cat = b['category'];
          if (cat != null && cat.toString().isNotEmpty) cats.add(cat.toString());
        }

        setState(() {
          _books = books;
          _filtered = books;
          _highDemand = demand.take(5).toList();
          _categories
            ..clear()
            ..addAll(cats);
        });
        await _loadMyRequests();
        setState(() {
          _loading = false;
        });
      }
    } catch (e) {
      print('Error loading books: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch() {
    _applyFilters();
  }

  void _applyFilters() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _books.where((b) {
        final title = (b['book_title'] ?? '').toString().toLowerCase();
        final author = (b['author'] ?? '').toString().toLowerCase();
        final category = (b['category'] ?? '').toString();
        final titleMatch = title.contains(q) || author.contains(q);
        final catMatch = _selectedCategory == 'All' || category == _selectedCategory;
        return titleMatch && catMatch;
      }).toList();
    });
  }

  Future<void> _requestBook(Map<String, dynamic> book) async {
    try {
      final account = Account(_databases.client);
      final user = await account.get();
      
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        documentId: ID.unique(),
        data: {
          'user_id': user.$id,
          'user_name': user.name,
          'user_role': 'Student',
          'book_id': book['id'],
          'book_title': book['book_title'],
          'status': 'Pending',
          'requested_at': DateTime.now().toIso8601String(),
        },
      );

      _loadMyRequests();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Checkout request sent for: ${book['book_title']}'),
          backgroundColor: AppTheme.neonGreen,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to request book: ${e.toString()}'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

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
                _buildSearchBar(),
                _buildCategoryChips(),
                _buildTabBar(),
                Expanded(
                  child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildAllBooks(),
                          _buildHighDemandBooks(),
                          _buildMyBooks(),
                        ],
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DIGITAL LIBRARY', style: AppTheme.titleLarge),
              Text('${_books.length} books available', style: AppTheme.labelSmall),
            ],
          ),
          const Spacer(),
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white54), onPressed: _loadBooks),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        borderRadius: BorderRadius.circular(16),
        child: TextField(
          controller: _searchCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search books, authors...',
            hintStyle: TextStyle(color: Colors.white38),
            border: InputBorder.none,
            icon: Icon(Icons.search, color: Colors.white54),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cat = _categories[i];
          final isSelected = _selectedCategory == cat;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = cat);
              _applyFilters();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.neonGreen : Colors.white10,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? AppTheme.neonGreen : Colors.white12),
              ),
              child: Text(cat, style: TextStyle(
                color: isSelected ? Colors.black : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              )),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      indicatorColor: AppTheme.neonGreen,
      labelColor: AppTheme.neonGreen,
      unselectedLabelColor: Colors.white54,
      tabs: const [
        Tab(text: 'All Books'),
        Tab(text: '🔥 High Demand'),
        Tab(text: 'My Books'),
      ],
    );
  }

  Widget _buildAllBooks() {
    if (_filtered.isEmpty) {
      return const Center(child: Text('No books found.', style: TextStyle(color: Colors.white54)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: _filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) => _buildBookCard(_filtered[index]),
    );
  }

  Widget _buildHighDemandBooks() {
    if (_highDemand.isEmpty) {
      return const Center(child: Text('No data yet.', style: TextStyle(color: Colors.white54)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: _highDemand.length,
      itemBuilder: (context, index) {
        final book = _highDemand[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Stack(
            children: [
              _buildBookCard(book),
              Positioned(
                top: 8, right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.orange.withOpacity(0.9), borderRadius: BorderRadius.circular(8)),
                  child: Text('#${index + 1} Most Borrowed', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _loadMyRequests() async {
    try {
      final account = Account(_databases.client);
      final user = await account.get();
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        queries: [
          Query.equal('user_id', user.$id),
          Query.limit(100),
        ],
      );
      if (mounted) {
        setState(() {
          _myRequests = res.documents.map((d) => {'id': d.$id, ...d.data}).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _revokeRequest(String id) async {
    try {
      await _databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        documentId: id,
      );
      _loadMyRequests();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request cancelled.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.orange));
    } catch (_) {}
  }

  Future<void> _returnBook(String id, String bookId) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        documentId: id,
        data: {'status': 'Returned'},
      );
      
      try {
        final bDoc = await _databases.getDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.libraryCollection, documentId: bookId);
        final currentAvail = (bDoc.data['available_copies'] ?? 0) as int;
        if (currentAvail < ((bDoc.data['total_copies'] ?? 1) as int)) {
          await _databases.updateDocument(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.libraryCollection, documentId: bookId,
            data: {'available_copies': currentAvail + 1},
          );
        }
      } catch (_) {}

      _loadMyRequests();
      _loadBooks();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book returned.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
    } catch (_) {}
  }

  Widget _buildMyBooks() {
    if (_myRequests.isEmpty) {
      return const Center(child: Text('You have no requested books.', style: TextStyle(color: Colors.white54)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: _myRequests.length,
      itemBuilder: (context, index) {
        final req = _myRequests[index];
        final status = req['status'] ?? 'Pending';
        
        Color statusColor = Colors.orange;
        if (status == 'Approved') statusColor = Colors.green;
        if (status == 'Rejected') statusColor = Colors.red;
        if (status == 'Returned') statusColor = Colors.blue;

        return GlassContainer(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(req['book_title'] ?? 'Unknown Book', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Status:', style: TextStyle(color: Colors.white54, fontSize: 13)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                    child: Text(status, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (status == 'Pending' || status == 'Approved') ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: status == 'Pending' ? Colors.redAccent : AppTheme.neonGreen,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (status == 'Pending') {
                        _revokeRequest(req['id']);
                      } else if (status == 'Approved') {
                        _returnBook(req['id'], req['book_id'] ?? '');
                      }
                    },
                    child: Text(status == 'Pending' ? 'Revoke Request' : 'Return Book', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book) {
    final avail = (book['available_copies'] ?? 0) as int;
    final total = (book['total_copies'] ?? 1) as int;
    final isAvailable = avail > 0;
    final checkoutCount = (book['checkout_count'] ?? 0) as int;
    final colorStr = book['cover_color'] ?? '0xFF2563EB';
    Color coverColor;
    try {
      coverColor = Color(int.parse(colorStr));
    } catch (_) {
      coverColor = const Color(0xFF2563EB);
    }

    return SpringButton(
      onTap: () => _showBookDetail(book),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              width: 60, height: 85,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [coverColor, coverColor.withOpacity(0.6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.menu_book, color: Colors.white70, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book['book_title'] ?? 'Unknown', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text(book['author'] ?? 'Unknown', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  if ((book['category'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(book['category'], style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isAvailable ? AppTheme.neonGreen.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isAvailable ? '$avail/$total Available' : 'Out of Stock',
                          style: TextStyle(color: isAvailable ? AppTheme.neonGreen : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (checkoutCount > 80)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(color: Colors.orange.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                          child: const Text('🔥 HIGH DEMAND', style: TextStyle(color: Colors.orange, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              isAvailable ? Icons.add_circle_outline : Icons.block_outlined,
              color: isAvailable ? AppTheme.neonGreen : Colors.white24,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }

  void _showBookDetail(Map<String, dynamic> book) {
    final isAvailable = (book['available_copies'] ?? 0) > 0;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(book['book_title'] ?? 'Book', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 4),
            Text('By ${book['author'] ?? 'Unknown Author'}', style: const TextStyle(color: Colors.white70)),
            if ((book['description'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: Colors.white12),
              const SizedBox(height: 8),
              Text(book['description'], style: const TextStyle(color: Colors.white54, fontSize: 13, height: 1.5)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                _buildInfoChip(Icons.book_outlined, '${book['total_copies'] ?? 0} Total'),
                const SizedBox(width: 8),
                _buildInfoChip(Icons.library_books, '${book['available_copies'] ?? 0} Available'),
                const SizedBox(width: 8),
                _buildInfoChip(Icons.trending_up, '${book['checkout_count'] ?? 0} Borrowed'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isAvailable ? AppTheme.neonGreen : Colors.grey,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: isAvailable ? () {
                  Navigator.pop(ctx);
                  _requestBook(book);
                } : null,
                child: Text(
                  isAvailable ? 'Request Checkout' : 'Currently Unavailable',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white54),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}
