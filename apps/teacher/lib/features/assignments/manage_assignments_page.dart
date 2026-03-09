import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ManageAssignmentsPage extends StatelessWidget {
  const ManageAssignmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Assignments'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.assignment, size: 80, color: AppTheme.teacherSecondary),
            const SizedBox(height: 16),
            Text('No Pending Assignments', style: AppTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Click + to create a new assignment for your class.', style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.teacherSecondary,
        onPressed: () {},
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
