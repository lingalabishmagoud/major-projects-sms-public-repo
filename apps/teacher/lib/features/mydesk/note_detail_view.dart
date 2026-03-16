import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'dart:io';
import 'note_editor_page.dart';

class NoteDetailView extends StatelessWidget {
  final Map<String, dynamic> noteData;
  final File noteFile;
  final VoidCallback onDelete;

  const NoteDetailView({
    super.key,
    required this.noteData,
    required this.noteFile,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = noteData['title'] ?? 'Untitled';
    final content = noteData['content'] ?? '';
    final date = noteData['timestamp'] != null 
        ? DateTime.parse(noteData['timestamp']).toLocal().toString().split('.')[0] 
        : 'Unknown Date';
    final color = Colors.purpleAccent; // Dynamic color logic could be added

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
                          SpringButton(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(Icons.arrow_back, color: Colors.white),
                          ),
                          const SizedBox(width: 16),
                          Text('VIEW NOTE', style: AppTheme.titleLarge),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              Navigator.push(
                                context, 
                                MaterialPageRoute(
                                  builder: (_) => NoteEditorPage(
                                    mode: noteData['mode'] == 'NoteMode.draw' ? NoteMode.draw : NoteMode.type,
                                    title: title,
                                    existingNoteFile: noteFile,
                                  )
                                )
                              ).then((_) => Navigator.pop(context)); // Pop back to list to refresh
                            },
                            icon: const Icon(Icons.edit, color: Colors.blueAccent),
                          ),
                          IconButton(
                            onPressed: () {
                               noteFile.deleteSync();
                               onDelete();
                               Navigator.pop(context);
                               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Note Deleted')));
                            },
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(24),
                      borderRadius: BorderRadius.circular(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text(date, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          const SizedBox(height: 24),
                          Divider(color: color.withOpacity(0.3)),
                          const SizedBox(height: 24),
                          if (noteData['mode'] == 'NoteMode.type')
                            Text(content, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5))
                          else
                             const Center(
                               child: Column(
                                 children: [
                                   Icon(Icons.brush, size: 48, color: Colors.white24),
                                   SizedBox(height: 16),
                                   Text("Canvas Drawing", style: TextStyle(color: Colors.white54)),
                                   Text("(Tap Edit to view/modify drawing)", style: TextStyle(color: Colors.white24, fontSize: 12)),
                                 ],
                               ),
                             )
                        ],
                      ),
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
}
