import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authServiceProvider).currentUser?.id;
    if (userId == null) return const Center(child: Text('Not logged in'));

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('My Classes', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: FutureBuilder<List<AssignedSubject>>(
        future: ref.read(teacherRepositoryProvider).getAssignedSubjects(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final subjects = snapshot.data ?? [];

          return ListView.separated(
            padding: const EdgeInsets.all(16),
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
    return StyledCard(
      onTap: () {
        // Navigate
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Chip(
                label: Text(subject.code, style: const TextStyle(color: Colors.white)),
                backgroundColor: AppTheme.teacherPrimary,
              ),
              Text('${subject.studentCount} Students', style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
          const SizedBox(height: 12),
          Text(subject.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          
          Divider(color: Colors.grey.shade200),
          const SizedBox(height: 8),
          
          Row(
            children: [
              Icon(Icons.schedule, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(subject.timeSlot, style: AppTheme.bodyMedium),
              const Spacer(),
              Icon(Icons.meeting_room, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(subject.roomNumber, style: AppTheme.bodyMedium),
            ],
          ),
        ],
      ),
    );
  }
}
