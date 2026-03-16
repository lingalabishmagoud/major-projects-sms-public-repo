import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:appwrite/appwrite.dart';

class ManageLibraryPage extends StatefulWidget {
  const ManageLibraryPage({super.key});

  @override
  State<ManageLibraryPage> createState() => _ManageLibraryPageState();
}

class _ManageLibraryPageState extends State<ManageLibraryPage> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;
  bool _loadingRequests = true;
  late final Databases _databases;
  late final TabController _tabController;

  static const List<String> _colorOptions = [
    '0xFF1E40AF', '0xFF7C3AED', '0xFF059669', '0xFFB45309',
    '0xFF0E7490', '0xFF065F46', '0xFFB91C1C', '0xFF1D4ED8',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadBooks();
    _loadRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBooks() async {
    setState(() => _loading = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.libraryCollection,
        queries: [Query.orderDesc(r'checkout_count'), Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _books = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadRequests() async {
    setState(() => _loadingRequests = true);
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        queries: [Query.limit(100)],
      );
      if (mounted) {
        setState(() {
          _requests = response.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _requests.sort((a,b) {
             final timeA = a['requested_at'] ?? a[r'$createdAt'] ?? '';
             final timeB = b['requested_at'] ?? b[r'$createdAt'] ?? '';
             return timeA.compareTo(timeB); // Ascending order (oldest first)
          });
          _loadingRequests = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingRequests = false);
    }
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return 'Unknown Time';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  Future<void> _deleteBook(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Remove Book', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to remove this book from the library?', style: TextStyle(color: Colors.white54)),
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
        await _databases.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.libraryCollection,
          documentId: id,
        );
        _loadBooks();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book removed')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _updateRequestStatus(String requestId, String newStatus, String bookId) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.bookRequestsCollection,
        documentId: requestId,
        data: {'status': newStatus},
      );
      // If approved, decrement available_copies
      if (newStatus == 'Approved' && bookId.isNotEmpty) {
        try {
          final bookDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.libraryCollection,
            documentId: bookId,
          );
          final currentAvail = (bookDoc.data['available_copies'] ?? 1) as int;
          if (currentAvail > 0) {
            await _databases.updateDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.libraryCollection,
              documentId: bookId,
              data: {
                'available_copies': currentAvail - 1,
                'checkout_count': ((bookDoc.data['checkout_count'] ?? 0) as int) + 1,
              },
            );
          }
        } catch (_) {}
      }
      _loadRequests();
      _loadBooks();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request $newStatus!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _showAddUpdateDialog({Map<String, dynamic>? book}) async {
    final titleController = TextEditingController(text: book?['book_title'] ?? '');
    final authorController = TextEditingController(text: book?['author'] ?? '');
    final isbnController = TextEditingController(text: book?['isbn'] ?? '');
    final categoryController = TextEditingController(text: book?['category'] ?? '');
    final descController = TextEditingController(text: book?['description'] ?? '');
    final totalController = TextEditingController(text: book?['total_copies']?.toString() ?? '5');
    final availableController = TextEditingController(text: book?['available_copies']?.toString() ?? '5');
    String selectedColor = book?['cover_color'] ?? _colorOptions[0];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: Text(book == null ? 'Add Library Book' : 'Update Book', style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildField(titleController, 'Book Title'),
                const SizedBox(height: 12),
                _buildField(authorController, 'Author'),
                const SizedBox(height: 12),
                _buildField(categoryController, 'Category (e.g. Data Structures & Algorithms)'),
                const SizedBox(height: 12),
                _buildField(isbnController, 'ISBN (Optional)'),
                const SizedBox(height: 12),
                _buildField(descController, 'Description (Optional)', maxLines: 2),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildField(totalController, 'Total Copies', isNumber: true)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildField(availableController, 'Available', isNumber: true)),
                  ],
                ),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('Cover Color', style: TextStyle(color: Colors.white70, fontSize: 13))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _colorOptions.map((c) {
                    Color cl;
                    try { cl = Color(int.parse(c)); } catch (_) { cl = Colors.blue; }
                    return GestureDetector(
                      onTap: () => setDs(() => selectedColor = c),
                      child: Container(
                        width: 32, height: 32,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: cl,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: selectedColor == c ? Colors.white : Colors.transparent, width: 2),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.adminPrimary),
              onPressed: () async {
                try {
                  final data = {
                    'book_title': titleController.text.trim(),
                    'author': authorController.text.trim(),
                    'isbn': isbnController.text.trim(),
                    'category': categoryController.text.trim(),
                    'description': descController.text.trim(),
                    'total_copies': int.tryParse(totalController.text) ?? 1,
                    'available_copies': int.tryParse(availableController.text) ?? 1,
                    'cover_color': selectedColor,
                  };
                  if (book == null) {
                    await _databases.createDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.libraryCollection,
                      documentId: ID.unique(),
                      data: data,
                    );
                  } else {
                    await _databases.updateDocument(
                      databaseId: AppwriteConstants.databaseId,
                      collectionId: AppwriteConstants.libraryCollection,
                      documentId: book['id'],
                      data: data,
                    );
                  }
                  Navigator.pop(ctx);
                  _loadBooks();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book saved successfully!')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String hint, {bool isNumber = false, int maxLines = 1}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Library Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.orangeAccent,
          labelColor: Colors.orangeAccent,
          unselectedLabelColor: Colors.white54,
          tabs: [
            Tab(text: 'Books (${_books.length})'),
            Tab(text: 'Requests (${_requests.where((r) => r['status'] == 'Pending').length})'),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: () { _loadBooks(); _loadRequests(); }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orangeAccent,
        onPressed: () => _showAddUpdateDialog(),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBooksTab(),
          _buildRequestsTab(),
        ],
      ),
    );
  }

  Widget _buildBooksTab() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: Colors.orangeAccent));
    if (_books.isEmpty) return const Center(child: Text('No books found. Add some!', style: TextStyle(color: Colors.white54)));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      physics: const BouncingScrollPhysics(),
      itemCount: _books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final b = _books[index];
        final available = (b['available_copies'] ?? 0) as int;
        final total = (b['total_copies'] ?? 0) as int;
        final isAvailable = available > 0;
        final checkoutCount = (b['checkout_count'] ?? 0) as int;
        Color coverColor;
        try { coverColor = Color(int.parse(b['cover_color'] ?? '0xFF2563EB')); } catch (_) { coverColor = Colors.blue; }

        return GlassContainer(
          padding: const EdgeInsets.all(14),
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              Container(
                width: 50, height: 70,
                decoration: BoxDecoration(color: coverColor.withOpacity(0.3), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.book, color: coverColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b['book_title'] ?? 'Unknown Title',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text('By ${b['author'] ?? 'Unknown'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    if ((b['category'] ?? '').toString().isNotEmpty)
                      Text(b['category'], style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isAvailable ? Colors.greenAccent.withOpacity(0.15) : Colors.redAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(isAvailable ? '$available/$total Avail.' : 'Out of Stock',
                            style: TextStyle(color: isAvailable ? Colors.greenAccent : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 6),
                        if (checkoutCount > 0)
                          Text('🔥 $checkoutCount borrowed', style: const TextStyle(color: Colors.orange, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(icon: const Icon(Icons.edit, color: Colors.white54, size: 20), onPressed: () => _showAddUpdateDialog(book: b)),
                  IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20), onPressed: () => _deleteBook(b['id'])),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestsTab() {
    if (_loadingRequests) return const Center(child: CircularProgressIndicator(color: Colors.orangeAccent));
    if (_requests.isEmpty) return const Center(child: Text('No checkout requests.', style: TextStyle(color: Colors.white54)));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      physics: const BouncingScrollPhysics(),
      itemCount: _requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final r = _requests[index];
        final status = r['status'] ?? 'Pending';
        final isPending = status == 'Pending';
        return GlassContainer(
          padding: const EdgeInsets.all(14),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.orangeAccent.withOpacity(0.2),
                    child: Text((r['user_name'] ?? 'U')[0].toUpperCase(),
                      style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r['user_name'] ?? 'Unknown User', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        Text('${r['user_role'] ?? ''}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isPending ? Colors.orangeAccent.withOpacity(0.2) : status == 'Approved' ? Colors.greenAccent.withOpacity(0.2) : Colors.redAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(status, style: TextStyle(
                      color: isPending ? Colors.orangeAccent : status == 'Approved' ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 11, fontWeight: FontWeight.bold,
                    )),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.menu_book, size: 14, color: Colors.white54),
                  const SizedBox(width: 6),
                  Expanded(child: Text(r['book_title'] ?? 'Unknown Book', style: const TextStyle(color: Colors.white70, fontSize: 13))),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.access_time_filled, size: 14, color: Colors.white54),
                  const SizedBox(width: 6),
                  Text(_formatTime(r['requested_at'] ?? r[r'$createdAt']), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
              if (isPending) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                      onPressed: () => _updateRequestStatus(r['id'], 'Rejected', r['book_id'] ?? ''),
                      child: const Text('Reject'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent, foregroundColor: Colors.black),
                      onPressed: () => _updateRequestStatus(r['id'], 'Approved', r['book_id'] ?? ''),
                      child: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
