import 'package:flutter/material.dart';
import '../classes/mark_attendance_page.dart';
import '../classes/attendance_history_page.dart';
import 'package:shared/shared.dart';
import 'student_list_page.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserProvider).value?.$id;
    if (userId == null) return const Center(child: Text('Not logged in'));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('My Classes', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<List<AssignedSubject>>(
        future: ref.read(teacherRepositoryProvider).getAssignedSubjects(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }
          final subjects = snapshot.data ?? [];

          return ListView.separated(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
            itemCount: subjects.length,
            separatorBuilder: (c, i) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return _buildClassCard(context, subjects[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildClassCard(BuildContext context, AssignedSubject subject) {
    return SpringButton(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => StudentListPage(subject: subject)));
      },
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(subject.code, style: const TextStyle(color: Colors.white)),
                  backgroundColor: AppTheme.teacherPrimary,
                  side: BorderSide.none,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                  child: Text('${subject.studentCount} Students', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(subject.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 12),
            
            const Divider(color: Colors.white10),
            const SizedBox(height: 8),
            
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: Colors.white54),
                const SizedBox(width: 6),
                Text(subject.timeSlot, style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
                const Spacer(),
                const Icon(Icons.meeting_room, size: 16, color: Colors.white54),
                const SizedBox(width: 6),
                Text(subject.roomNumber, style: AppTheme.bodyMedium.copyWith(color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
