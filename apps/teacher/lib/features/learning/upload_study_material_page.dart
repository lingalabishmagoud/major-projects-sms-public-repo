import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class UploadStudyMaterialPage extends StatelessWidget {
  const UploadStudyMaterialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> materials = [
      {'title': 'Chapter 1 Notes.pdf', 'subject': 'CS101', 'size': '2.4 MB', 'date': 'Today'},
      {'title': 'Lab 3 Instructions.docx', 'subject': 'CS101', 'size': '500 KB', 'date': 'Yesterday'},
      {'title': 'Graph Algorithms Slide.pptx', 'subject': 'CS102', 'size': '12 MB', 'date': '2 Days Ago'},
      {'title': 'Turing Machine Demo.mp4', 'subject': 'CS301', 'size': '45 MB', 'date': 'Last Week'},
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Study Material'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SpringButton(
              onTap: () {},
              child: GlassContainer(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                borderRadius: BorderRadius.circular(24),
                opacity: 0.05,
                border: Border.all(color: AppTheme.teacherSecondary.withOpacity(0.3), width: 2, style: BorderStyle.solid),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppTheme.teacherPrimary.withOpacity(0.2), shape: BoxShape.circle),
                      child: const Icon(Icons.cloud_upload_outlined, size: 40, color: AppTheme.teacherSecondary),
                    ),
                    const SizedBox(height: 16),
                    Text('Upload New Material', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                    const SizedBox(height: 8),
                    const Text('Supported: PDF, DOCX, PPTX, MP4', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Uploads', style: AppTheme.titleLarge.copyWith(fontSize: 16)),
                const Icon(Icons.filter_list, color: Colors.white54),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: materials.length,
                separatorBuilder: (c, i) => const Divider(color: Colors.white10),
                itemBuilder: (context, index) {
                  final mat = materials[index];
                  IconData fileIcon;
                  if (mat['title'].contains('.pdf')) fileIcon = Icons.picture_as_pdf;
                  else if (mat['title'].contains('.mp4')) fileIcon = Icons.video_file;
                  else if (mat['title'].contains('.ppt')) fileIcon = Icons.co_present;
                  else fileIcon = Icons.description;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                      child: Icon(fileIcon, color: AppTheme.teacherSecondary),
                    ),
                    title: Text(mat['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text('${mat['subject']} • ${mat['size']} • ${mat['date']}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert, color: Colors.white54),
                      onPressed: () {},
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
