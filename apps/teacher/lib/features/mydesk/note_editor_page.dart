import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'dart:ui';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

enum NoteMode { draw, type }
enum NotePaperType { blank, ruled, grid }

class NoteEditorPage extends StatefulWidget {
  final NoteMode mode;
  final NotePaperType paperType;
  final String? title;
  final File? existingNoteFile; // Added to support editing

  const NoteEditorPage({
    super.key, 
    this.mode = NoteMode.draw, 
    this.paperType = NotePaperType.blank, 
    this.title,
    this.existingNoteFile,
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  // Drawing State
  List<Stroke> _strokes = [];
  List<Stroke> _redoStack = []; 
  Stroke? _currentStroke;
  
  // Transformation
  final TransformationController _transformController = TransformationController();
  
  // Typing State
  final TextEditingController _textController = TextEditingController();

  // Tools
  DrawingTool _selectedTool = DrawingTool.pen;
  Color _selectedColor = Colors.white;
  double _strokeWidth = 3.0;
  
  late TextEditingController _titleController;
  
  bool _hasUnsavedChanges = false; // Track changes

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.title ?? 'Untitled Note');
    _loadExistingNote();
    
    // Monitor Text Changes
    _textController.addListener(_markUnsaved);
    _titleController.addListener(_markUnsaved);
    
    // Auto-focus if typing mode
    if (widget.mode == NoteMode.type) {
       Future.delayed(const Duration(milliseconds: 500), () {
         // FocusScope.of(context).requestFocus(_focusNode); 
       });
    }
  }
  
  void _markUnsaved() {
    if (!_hasUnsavedChanges) {
       setState(() => _hasUnsavedChanges = true);
    }
  }

  Future<void> _loadExistingNote() async {
    if (widget.existingNoteFile != null) {
      try {
        final content = await widget.existingNoteFile!.readAsString();
        final data = jsonDecode(content);
        
        setState(() {
          _titleController.text = data['title'] ?? 'Untitled';
          _textController.text = data['content'] ?? '';
          if (data['strokes'] != null) {
            _strokes = (data['strokes'] as List).map((s) => Stroke.fromJson(s)).toList();
          }
          _hasUnsavedChanges = false; // Reset after load
        });
      } catch (e) {
        debugPrint('Error loading note: $e');
      }
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;

    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
         backgroundColor: Colors.grey[900],
         title: const Text('Discard Changes?', style: TextStyle(color: Colors.white)),
         content: const Text('You have unsaved changes. Do you really want to discard them?', style: TextStyle(color: Colors.white70)),
         actions: [
           TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
           TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Discard', style: TextStyle(color: Colors.redAccent))),
           TextButton(
              onPressed: () async {
                 Navigator.of(context).pop(false);
                 await _saveNote();
                 if (mounted) Navigator.of(context).pop(); // Exit after save
              }, 
              child: const Text('Save', style: TextStyle(color: AppTheme.neonGreen))
           ),
         ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          
          // 1. Interactive Canvas
          Padding(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 60), // Push down below header
            child: InteractiveViewer(
              transformationController: _transformController,
              maxScale: 5.0,
              minScale: 0.5,
              boundaryMargin: const EdgeInsets.all(double.infinity),
              panEnabled: widget.mode == NoteMode.draw, 
              child: SizedBox(
                width: MediaQuery.of(context).size.width * 2,
                height: MediaQuery.of(context).size.height * 2, 
                child: Stack(
                  children: [
                     Positioned.fill(child: CustomPaint(painter: PaperPainter(widget.paperType))),
                     
                     if (widget.mode == NoteMode.type)
                       Positioned.fill(
                         child: Padding(
                           padding: const EdgeInsets.all(40),
                           child: TextField(
                             controller: _textController,
                             autofocus: true,
                             maxLines: null,
                             style: TextStyle(
                               fontSize: 18, 
                               color: Colors.white, 
                               height: widget.paperType == NotePaperType.ruled ? 2.0 : 1.5
                             ), 
                             decoration: const InputDecoration(
                               border: InputBorder.none,
                               hintText: 'Start typing here...',
                               hintStyle: TextStyle(color: Colors.white24)
                             ),
                           ),
                         ),
                       ),
                       
                     if (widget.mode == NoteMode.draw)
                       GestureDetector(
                         onPanStart: _onPanStart,
                         onPanUpdate: _onPanUpdate,
                         onPanEnd: _onPanEnd,
                         child: CustomPaint(
                           painter: DrawingPainter(_strokes, _currentStroke),
                           size: Size.infinite,
                         ),
                       ),
                  ],
                ),
              ),
            ),
          ),

          // 2. UI Overlays
          // Header is positioned at top
          // Toolbar is positioned at bottom
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const Spacer(),
                if (widget.mode == NoteMode.draw) _buildToolbar(),
              ],
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.black45,
      child: Row(
        children: [
          SpringButton(
            onTap: () async {
               if (await _onWillPop()) {
                 Navigator.pop(context);
               }
            },
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _titleController,
              style: AppTheme.titleLarge.copyWith(fontSize: 20),
              decoration: const InputDecoration(border: InputBorder.none, hintText: 'Title', hintStyle: TextStyle(color: Colors.white38)),
            ),
          ),
          if (widget.mode == NoteMode.draw) ...[
            SpringButton(onTap: _undo, child: const Icon(Icons.undo, color: Colors.white70)),
            const SizedBox(width: 16),
            SpringButton(onTap: _redo, child: const Icon(Icons.redo, color: Colors.white70)),
            const SizedBox(width: 16),
          ],
           SpringButton(
            onTap: () async {
               await _saveNote();
            },
             child: const Icon(Icons.save, color: AppTheme.neonGreen),
          ),
        ],
      ),
    );
  }
  
  Future<void> _saveNote() async {
     // 1. Request Permission
     if (Platform.isAndroid) {
       var status = await ph.Permission.storage.status;
       if (!status.isGranted) {
         status = await ph.Permission.storage.request();
       }
       // Note: manageExternalStorage is deprecated/removed in some environments. 
       // If running Android 11+, you might need Permission.manageExternalStorage.request() 
       // but here we just safely bypass it if it causes a build error.
     }

     try {
       // 2. Get Directory
       Directory? baseDir;
       if (Platform.isAndroid) {
         baseDir = Directory('/storage/emulated/0/Documents');
         if (!await baseDir.exists()) {
           baseDir = await getExternalStorageDirectory(); 
         }
       } else {
         baseDir = await getApplicationDocumentsDirectory();
       }

       final appDir = Directory('${baseDir!.path}/Student App/Notes');
       if (!await appDir.exists()) {
         await appDir.create(recursive: true);
       }

       // 3. Determine Final Filename (Collision Handling)
       String cleanTitle = _titleController.text.replaceAll(RegExp(r'[^\w\s\(\)]+'), '').trim();
       if (cleanTitle.isEmpty) cleanTitle = 'Untitled Note';
       
       String filename = '$cleanTitle.json';
       File file = File('${appDir.path}/$filename');

       // If the file exists AND it's not the one we are currently editing
       final isSameFile = widget.existingNoteFile != null && widget.existingNoteFile!.path == file.path;
       
       if (await file.exists() && !isSameFile) {
          // Case A: Default Name -> Auto-Increment
          if (cleanTitle.toLowerCase().startsWith('untitled note')) {
             int counter = 1;
             while (await file.exists()) {
                filename = '$cleanTitle ($counter).json';
                file = File('${appDir.path}/$filename');
                counter++;
             }
          } 
          // Case B: Custom Name -> Ask User
          else {
             final shouldOverwrite = await showDialog<bool>(
               context: context,
               builder: (context) => AlertDialog(
                 backgroundColor: Colors.grey[900],
                 title: const Text('Name Already Exists', style: TextStyle(color: Colors.white)),
                 content: Text('A note with the name "$cleanTitle" already exists.', style: const TextStyle(color: Colors.white70)),
                 actions: [
                   TextButton(
                     onPressed: () => Navigator.pop(context, false), 
                     child: const Text('Cancel')
                   ),
                    TextButton(
                     onPressed: () => Navigator.pop(context, null), // Return null for "Save Copy"
                     child: const Text('Save Copy', style: TextStyle(color: Colors.blueAccent))
                   ),
                 ],
               ),
             );

             // If Cancelled
             if (shouldOverwrite == false) return; 

             // If "Save Copy"
             int counter = 1;
             String baseName = cleanTitle;
             while (await file.exists()) {
                filename = '$baseName ($counter).json';
                file = File('${appDir.path}/$filename');
                counter++;
             }
          }
       }

       // 4. Update Title to match Final Filename
       // Remove .json extension to get the final title
       final finalTitle = filename.replaceAll(RegExp(r'\.json$'), '');
       
       // Update Controller to reflect change in UI
       if (_titleController.text != finalTitle) {
          _titleController.text = finalTitle;
       }

       // 5. Prepare Data (Now using finalTitle)
       final noteData = {
         'id': DateTime.now().millisecondsSinceEpoch.toString(),
         'title': finalTitle, // Use the resolved title!
         'content': _textController.text,
         'mode': widget.mode.toString(),
         'paperType': widget.paperType.toString(),
         'timestamp': DateTime.now().toIso8601String(),
         'strokes': _strokes.map((s) => s.toJson()).toList(),
       };
       
       final jsonString = jsonEncode(noteData);
       
       // 6. Write File
       await file.writeAsString(jsonString);

       setState(() => _hasUnsavedChanges = false); 

       if (!mounted) return;
       
       ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text('Saved to $filename')),
       );
       
     } catch (e) {
       if (!mounted) return;
       ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text('Failed to save: $e'), backgroundColor: Colors.red),
       );
     }
  }

  void _undo() {
    if (_strokes.isNotEmpty) {
      setState(() {
        _redoStack.add(_strokes.removeLast());
        _hasUnsavedChanges = true;
      });
    }
  }

  void _redo() {
    if (_redoStack.isNotEmpty) {
       setState(() {
         _strokes.add(_redoStack.removeLast());
         _hasUnsavedChanges = true;
       });
    }
  }

  Widget _buildToolbar() {
    return GlassContainer(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: BorderRadius.circular(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildToolButton(DrawingTool.pen, Icons.edit, 'Pen'),
              _buildToolButton(DrawingTool.highlighter, Icons.brush, 'Marker'),
              _buildToolButton(DrawingTool.eraser, Icons.auto_fix_normal, 'Eraser'), // Partial Eraser
            ],
          ),
          if (_selectedTool != DrawingTool.eraser) ...[
             const SizedBox(height: 12),
             SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildColorButton(Colors.white),
                  _buildColorButton(AppTheme.neonCyan),
                  _buildColorButton(AppTheme.neonPink),
                  _buildColorButton(AppTheme.neonGreen),
                  _buildColorButton(Colors.yellowAccent),
                ],
              ),
            ),
             const SizedBox(height: 8),
             Slider(
                value: _strokeWidth, min: 1.0, max: 20.0,
                activeColor: _selectedColor,
                onChanged: (val) => setState(() => _strokeWidth = val),
             ),
          ]
        ],
      ),
    );
  }

  Widget _buildToolButton(DrawingTool tool, IconData icon, String label) {
    final isSelected = _selectedTool == tool;
    return GestureDetector(
      onTap: () => setState(() => _selectedTool = tool),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _selectedColor.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? _selectedColor : Colors.transparent),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? _selectedColor : Colors.white54),
          ],
        ),
      ),
    );
  }

  Widget _buildColorButton(Color color) {
    final isSelected = _selectedColor == color;
    return GestureDetector(
      onTap: () => setState(() => _selectedColor = color),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        width: 24, height: 24,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: isSelected ? Border.all(color: Colors.white, width: 2) : null),
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    final point = details.localPosition;
    
    // Mark unsaved
    if (!_hasUnsavedChanges) setState(() => _hasUnsavedChanges = true);

    if (_selectedTool == DrawingTool.eraser) {
       _erasePoint(point);
    } else {
      setState(() {
        _redoStack.clear();
        _currentStroke = Stroke(
          points: [point],
          color: _selectedTool == DrawingTool.highlighter ? _selectedColor.withOpacity(0.4) : _selectedColor,
          width: _selectedTool == DrawingTool.highlighter ? _strokeWidth * 3 : _strokeWidth,
        );
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final point = details.localPosition;
    if (_selectedTool == DrawingTool.eraser) {
      _erasePoint(point);
    } else {
      setState(() {
        _currentStroke?.points.add(point);
      });
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentStroke != null) {
      setState(() {
        _strokes.add(_currentStroke!);
        _currentStroke = null;
      });
    }
  }
  
  void _erasePoint(Offset point) {
     const double radius = 15.0;
     setState(() {
       for (var stroke in _strokes) {
         stroke.points.removeWhere((p) => (p - point).distance < radius);
       }
       _strokes.removeWhere((s) => s.points.isEmpty);
       _hasUnsavedChanges = true;
     });
  }
}

// --- Data Models & Painters ---

enum DrawingTool { pen, highlighter, eraser }

class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;

  Stroke({required this.points, required this.color, required this.width});

  // Serialization
  Map<String, dynamic> toJson() => {
    'color': color.value,
    'width': width,
    'points': points.map((p) => {'dx': p.dx, 'dy': p.dy}).toList(),
  };

  factory Stroke.fromJson(Map<String, dynamic> json) {
    return Stroke(
      color: Color(json['color']),
      width: json['width'],
      points: (json['points'] as List).map((p) => Offset(p['dx'], p['dy'])).toList(),
    );
  }
}

class DrawingPainter extends CustomPainter {
  final List<Stroke> strokes;
  final Stroke? currentStroke;

  DrawingPainter(this.strokes, this.currentStroke);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) _drawStroke(canvas, stroke);
    if (currentStroke != null) _drawStroke(canvas, currentStroke!);
  }

  void _drawStroke(Canvas canvas, Stroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length < 2) {
       canvas.drawPoints(PointMode.points, stroke.points, paint);
       return;
    }

    final path = Path();
    path.moveTo(stroke.points[0].dx, stroke.points[0].dy);
    for (int i = 1; i < stroke.points.length; i++) {
        if ((stroke.points[i] - stroke.points[i-1]).distance > 20) {
           path.moveTo(stroke.points[i].dx, stroke.points[i].dy);
        } else {
           path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) => true;
}

class PaperPainter extends CustomPainter {
  final NotePaperType type;
  PaperPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white10..strokeWidth = 1;
    
    if (type == NotePaperType.ruled) {
       const double lineHeight = 40.0;
       for (double y = 80; y < size.height; y += lineHeight) {
         canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
       }
    } else if (type == NotePaperType.grid) {
       const double gridSize = 30.0;
       for (double x = 0; x < size.width; x += gridSize) {
         canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
       }
       for (double y = 0; y < size.height; y += gridSize) {
         canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
       }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
