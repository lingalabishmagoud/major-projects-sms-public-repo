import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class AssignmentsPage extends ConsumerStatefulWidget {
  const AssignmentsPage({super.key});

  @override
  ConsumerState<AssignmentsPage> createState() => _AssignmentsPageState();
}

class _AssignmentsPageState extends ConsumerState<AssignmentsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _assignments = [];

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() => _isLoading = true);
    final repo = ref.read(studentRepositoryProvider);
    try {
      final auth = ref.read(authServiceProvider);
      final currentUser = await auth.getCurrentUser();
      
      if (currentUser != null) {
        final assignments = await repo.getAssignmentsForStudent(currentUser.$id);
        if (mounted) {
          setState(() {
            _assignments = assignments;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                // Header matching dashboard template
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.teal.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.assignment, color: Colors.teal, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TASKS',
                            style: AppTheme.labelSmall.copyWith(color: Colors.teal, letterSpacing: 2),
                          ),
                          Text(
                            'MY ASSIGNMENTS',
                            style: AppTheme.titleLarge.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                      const Spacer(),
                      SpringButton(
                        onTap: _loadAssignments,
                        child: const Icon(Icons.refresh, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                      : _assignments.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.teal.withOpacity(0.1),
                                    ),
                                    child: const Icon(Icons.assignment_turned_in, size: 64, color: Colors.teal),
                                  ),
                                  const SizedBox(height: 16),
                                  Text('No Assignments Pending!', style: AppTheme.titleLarge),
                                  const SizedBox(height: 8),
                                  const Text('You are all caught up.', style: TextStyle(color: Colors.white54)),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadAssignments,
                              color: AppTheme.neonCyan,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                itemCount: _assignments.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 14),
                                itemBuilder: (context, index) {
                                  final a = _assignments[index];
                                  return GlassContainer(
                                    padding: const EdgeInsets.all(20),
                                    borderRadius: BorderRadius.circular(24),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(child: Text(a['title'] ?? 'Assignment', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.neonCyan.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text('Max: ${a['max_score']}', style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text('${a['subject_name']} • Teacher: ${a['teacher_name']}', style: const TextStyle(color: AppTheme.neonPink, fontSize: 14)),
                                        const SizedBox(height: 8),
                                        Text(a['description'] ?? '', style: const TextStyle(color: Colors.white70)),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            const Icon(Icons.timer, color: Colors.orangeAccent, size: 16),
                                            const SizedBox(width: 6),
                                            Text('Due: ${a['due_date'].toString().split('T')[0]}', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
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
