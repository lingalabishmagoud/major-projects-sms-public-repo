import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class CampusVoiceStaffPage extends StatelessWidget {
  const CampusVoiceStaffPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Campus Voice - Faculty'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.mode_comment, color: AppTheme.teacherSecondary),
            onPressed: () {},
          )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
           GlassContainer(
             padding: const EdgeInsets.all(20),
             borderRadius: BorderRadius.circular(20),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Row(
                   children: [
                     const CircleAvatar(radius: 16, backgroundColor: Colors.white24, child: Icon(Icons.person, size: 16)),
                     const SizedBox(width: 12),
                     const Expanded(child: Text('Dr. Robert - Head of CS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                     Text('1 hr ago', style: AppTheme.labelSmall),
                   ],
                 ),
                 const SizedBox(height: 16),
                 Text('Hackathon registrations are open! We are looking for mentors. Faculty interested in evaluating final year projects please connect.', style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
                 const SizedBox(height: 16),
                 Row(
                   children: [
                     const Icon(Icons.thumb_up_alt_outlined, color: Colors.white54, size: 20),
                     const SizedBox(width: 4),
                     const Text('12', style: TextStyle(color: Colors.white54)),
                     const SizedBox(width: 16),
                     const Icon(Icons.comment_outlined, color: Colors.white54, size: 20),
                     const SizedBox(width: 4),
                     const Text('4 replies', style: TextStyle(color: Colors.white54)),
                   ],
                 ),
               ],
             ),
           ),
        ],
      ),
    );
  }
}
