import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'note_editor_page.dart';
import 'note_detail_view.dart';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  List<FileSystemEntity> _noteFiles = [];
  bool _isSelectionMode = false;
  final Set<int> _selectedIndices = {};

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    // Permission check
    if (Platform.isAndroid) {
      if (await ph.Permission.storage.request().isDenied) {
        // Fallback or show error
      }
    }

    try {
       Directory? baseDir;
       if (Platform.isAndroid) {
         baseDir = Directory('/storage/emulated/0/Documents');
         if (!await baseDir.exists()) {
           baseDir = await getExternalStorageDirectory(); 
         }
       } else {
         baseDir = await getApplicationDocumentsDirectory();
       }

       final notesDir = Directory('${baseDir!.path}/Student App/Notes');
       if (await notesDir.exists()) {
         final files = notesDir.listSync().where((f) => f.path.endsWith('.json')).toList();
         // Sort by modification time desc
         files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
         
         if (mounted) {
           setState(() {
             _noteFiles = files;
             _selectedIndices.clear(); // Clear selections on reload
           });
         }
       }
    } catch (e) {
      debugPrint("Error loading notes: $e");
    }
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedIndices.clear();
    });
  }

  void _toggleSelection(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
      
      if (_selectedIndices.isEmpty && _isSelectionMode) {
          // Optional: Auto-exit selection mode if nothing is selected? 
          // No, usually users want to uncheck all and then maybe check others.
      }
    });
  }
  
  Future<void> _deleteSelectedNotes() async {
    if (_selectedIndices.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Delete Notes?', style: TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to delete ${_selectedIndices.length} note(s)? This action cannot be undone.', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        for (int index in _selectedIndices) {
           final file = _noteFiles[index] as File;
           if (await file.exists()) {
             await file.delete();
           }
        }
        
        // Refresh
        await _loadNotes();
        setState(() {
          _isSelectionMode = false; // Exit selection mode
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes deleted')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error deleting: $e')));
        }
      }
    }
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
                 Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                         children: [
                           if (_isSelectionMode)
                              IconButton(onPressed: _toggleSelectionMode, icon: const Icon(Icons.close, color: Colors.white))
                           else
                              SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                           
                           const SizedBox(width: 16),
                           Text(_isSelectionMode ? '${_selectedIndices.length} Selected' : 'NOTES', style: AppTheme.titleLarge),
                         ],
                      ),
                      
                      if (_isSelectionMode)
                        IconButton(
                          onPressed: _deleteSelectedNotes,
                          icon: const Icon(Icons.delete, color: Colors.redAccent)
                        )
                      else
                        Row(
                          children: [
                            IconButton(
                              onPressed: _toggleSelectionMode,
                              icon: const Icon(Icons.checklist, color: Colors.white)
                            ),
                            IconButton(
                              onPressed: _loadNotes, // Refresh
                              icon: const Icon(Icons.refresh, color: Colors.white)
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _noteFiles.isEmpty 
                    ? const Center(child: Text('No notes found.\nTap + to create one.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)))
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: _noteFiles.length,
                        itemBuilder: (context, index) => _buildNoteCard(context, index),
                      ),
                ),
              ],
            ),
          ),
          if (!_isSelectionMode)
            Positioned(
              bottom: 24, right: 24,
              child: FloatingActionButton(
                backgroundColor: Colors.orangeAccent,
                child: const Icon(Icons.add, color: Colors.white),
                onPressed: () {
                  _showCreateOptions(context);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(BuildContext context, int index) {
    final file = _noteFiles[index] as File;
    final isSelected = _selectedIndices.contains(index);
    
    Map<String, dynamic> noteData = {};
    try {
      final content = file.readAsStringSync();
      noteData = jsonDecode(content);
    } catch (e) {
      noteData = {'title': 'Corrupted Note', 'content': ''};
    }

    final colors = [Colors.purpleAccent, Colors.tealAccent, Colors.pinkAccent, Colors.amberAccent];
    final color = colors[index % colors.length];
    
    return SpringButton(
      onTap: () async {
         if (_isSelectionMode) {
            _toggleSelection(index);
         } else {
           await Navigator.push(context, MaterialPageRoute(builder: (_) => NoteDetailView(
             noteData: noteData,
             noteFile: file,
             onDelete: () {
               setState(() {
                 _noteFiles.removeAt(index);
               });
             },
           )));
           _loadNotes(); // Refresh on return
         }
      },
      child: Stack(
        children: [
          GlassContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(20),
            // Highlight borders if selected
            border: _isSelectionMode && isSelected 
                ? Border.all(color: AppTheme.neonGreen, width: 3) 
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(noteData['title'] ?? 'Untitled', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                  noteData['mode'] == 'NoteMode.draw' 
                      ? Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.hardEdge,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                List<Stroke> strokes = [];
                                if (noteData['strokes'] != null) {
                                  strokes = (noteData['strokes'] as List).map((s) => Stroke.fromJson(s)).toList();
                                }
                                return SizedBox(
                                  width: constraints.maxWidth,
                                  height: constraints.maxHeight,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: SizedBox(
                                      width: 300, // Arbitrary canvas size for preview
                                      height: 500,
                                      child: CustomPaint(
                                        painter: DrawingPainter(strokes, null),
                                        size: Size.infinite,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            ),
                          ),
                        )
                      : Text(
                          noteData['content'] ?? '', 
                          style: const TextStyle(color: Colors.white70, fontSize: 12), 
                          maxLines: 5, 
                          overflow: TextOverflow.ellipsis
                        ),
                const Spacer(),
                Text(
                  noteData['timestamp'] != null 
                      ? DateTime.parse(noteData['timestamp']).toLocal().toString().split(' ')[0] 
                      : '', 
                  style: const TextStyle(color: Colors.white38, fontSize: 10)
                ),
              ],
            ),
          ),
          
          if (_isSelectionMode)
            Positioned(
              top: 8, right: 8,
              child: Container(
                decoration: const BoxDecoration(
                   shape: BoxShape.circle,
                   color: Colors.black54
                ),
                child: Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  color: isSelected ? AppTheme.neonGreen : Colors.white54,
                  size: 28,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showCreateOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildOptionItem(context, Icons.edit, 'Write Notes', 'Type with keyboard', () {
               Navigator.pop(context); // Close sheet
               _showPaperOptions(context); 
            }),
            const SizedBox(height: 16),
            _buildOptionItem(context, Icons.brush, 'Draw Canvas', 'Freehand drawing', () {
               Navigator.pop(context);
               Navigator.push(context, MaterialPageRoute(builder: (_) => const NoteEditorPage(mode: NoteMode.draw))).then((_) => _loadNotes());
            }),
          ],
        ),
      ),
    );
  }
  
  void _showPaperOptions(BuildContext context) {
     showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             Text('SELECT PAPER STYLE', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
             const SizedBox(height: 24),
             Row(
               mainAxisAlignment: MainAxisAlignment.spaceAround,
               children: [
                 _buildPaperType(context, 'Blank', Icons.check_box_outline_blank, NotePaperType.blank),
                 _buildPaperType(context, 'Ruled', Icons.format_list_bulleted, NotePaperType.ruled),
                 _buildPaperType(context, 'Grid', Icons.grid_on, NotePaperType.grid),
               ],
             ),
           ],
        ),
      ),
     );
  }

  Widget _buildPaperType(BuildContext context, String label, IconData icon, NotePaperType type) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditorPage(mode: NoteMode.type, paperType: type))).then((_) => _loadNotes());
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildOptionItem(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
             CircleAvatar(backgroundColor: AppTheme.neonPurple, child: Icon(icon, color: Colors.white)),
             const SizedBox(width: 16),
             Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                 Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
               ],
             )
          ],
        ),
      ),
    );
  }
}
