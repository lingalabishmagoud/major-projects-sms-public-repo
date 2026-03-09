import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ClassAnalyticsPage extends StatelessWidget {
  const ClassAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Class Analytics & Insights'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
             GlassContainer(
               width: double.infinity,
               padding: const EdgeInsets.all(24),
               borderRadius: BorderRadius.circular(20),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   const Text('Overall Attendance', style: TextStyle(color: Colors.white54, fontSize: 14)),
                   const SizedBox(height: 8),
                   Text('78%', style: AppTheme.displayLarge.copyWith(color: AppTheme.teacherSecondary)),
                   const SizedBox(height: 16),
                   LinearProgressIndicator(
                     value: 0.78,
                     backgroundColor: Colors.white10,
                     color: AppTheme.teacherSecondary,
                     minHeight: 12,
                     borderRadius: BorderRadius.circular(10),
                   ),
                 ],
               ),
             ),
             const SizedBox(height: 20),
             Row(
               children: [
                 Expanded(
                   child: GlassContainer(
                     padding: const EdgeInsets.all(20),
                     borderRadius: BorderRadius.circular(20),
                     child: Column(
                       children: [
                         const Icon(Icons.show_chart, size: 40, color: Colors.blueAccent),
                         const SizedBox(height: 12),
                         Text('CS101 Average', style: AppTheme.labelSmall),
                         const Text('68.5%', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                       ],
                     ),
                   ),
                 ),
                 const SizedBox(width: 16),
                 Expanded(
                   child: GlassContainer(
                     padding: const EdgeInsets.all(20),
                     borderRadius: BorderRadius.circular(20),
                     child: Column(
                       children: [
                         const Icon(Icons.warning_amber, size: 40, color: Colors.redAccent),
                         const SizedBox(height: 12),
                         Text('De-faulting', style: AppTheme.labelSmall),
                         const Text('12 Kids', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                       ],
                     ),
                   ),
                 ),
               ],
             ),
             const SizedBox(height: 24),
             Row(
               children: [
                 Text('Top Performers', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                 const Spacer(),
                 const Icon(Icons.workspace_premium, color: Colors.amber),
               ],
             ),
             const SizedBox(height: 16),
             ListView.builder(
               shrinkWrap: true,
               physics: const NeverScrollableScrollPhysics(),
               itemCount: 3,
               itemBuilder: (context, index) {
                 return ListTile(
                   contentPadding: EdgeInsets.zero,
                   leading: CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                   ),
                   title: Text('Student ID: 2026CS${index + 10}'),
                   trailing: Text('${95 - index * 4}% SGPA', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
                 );
               },
             ),
          ],
        ),
      ),
    );
  }
}
