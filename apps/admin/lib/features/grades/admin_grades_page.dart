import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/admin_repository_grades.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'regulation_editor_page.dart';

class AdminGradesPage extends ConsumerStatefulWidget {
  const AdminGradesPage({super.key});

  @override
  ConsumerState<AdminGradesPage> createState() => _AdminGradesPageState();
}

class _AdminGradesPageState extends ConsumerState<AdminGradesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<GradingTemplate> _templates = [];
  List<AdminNotification> _notifications = [];
  List<Regulation> _regulations = [];
  List<GradeSubmission> _submissions = [];
  Map<String, Map<String, int>> _expectations = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    final repo = ref.read(adminRepositoryProvider);
    final results = await Future.wait([
      repo.getGradingTemplates(),
      repo.getUnreadNotifications(),
      repo.getRegulations(),
      repo.getGradeSubmissions(),
    ]);
    if (!mounted) return;
    setState(() {
      _templates = results[0] as List<GradingTemplate>;
      _notifications = results[1] as List<AdminNotification>;
      _regulations = results[2] as List<Regulation>;
      _submissions = results[3] as List<GradeSubmission>;
      
      // Load expectations asynchronously after retrieving templates
      repo.getTemplateExpectations(_templates).then((expectations) {
        if (mounted) {
          setState(() {
            _expectations = expectations;
          });
        }
      });

      _isLoading = false;
    });
  }

  // ─────────────────── HELPERS ───────────────────

  Color _examTypeColor(String key) {
    switch (key) {
      case 'mid': return Colors.blue;
      case 'internal_lab': return Colors.green;
      case 'external_lab': return Colors.orange;
      case 'semester': return Colors.purple;
      default: return AppTheme.adminPrimary;
    }
  }

  IconData _examTypeIcon(String key) {
    switch (key) {
      case 'mid': return Icons.assignment;
      case 'internal_lab': return Icons.science;
      case 'external_lab': return Icons.biotech;
      case 'semester': return Icons.menu_book;
      default: return Icons.grading;
    }
  }

  Widget _miniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      margin: const EdgeInsets.only(top: 3, right: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  // ─────────────────── BUILD ───────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Grades & Results',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white54),
            onPressed: _loadAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.adminPrimary,
          labelColor: AppTheme.adminPrimary,
          unselectedLabelColor: Colors.white38,
          tabs: [
            Tab(
              icon: Badge(
                isLabelVisible: _notifications.isNotEmpty,
                label: Text('${_notifications.length}'),
                child: const Icon(Icons.notifications_outlined),
              ),
              text: 'Inbox',
            ),
            const Tab(icon: Icon(Icons.pending_actions), text: 'Submissions'),
            const Tab(icon: Icon(Icons.rule_folder), text: 'Setup'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNotificationsTab(),
                _buildPendingTab(),
                _buildSetupTab(),
              ],
            ),
    );
  }

  // ─────────────────── NOTIFICATIONS TAB ───────────────────

  Widget _buildNotificationsTab() {
    if (_notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 12),
            const Text('No new notifications',
                style: TextStyle(color: Colors.white38, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _notifications.length,
      itemBuilder: (_, i) {
        final n = _notifications[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.adminPrimary.withOpacity(0.2)),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.adminPrimary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.notifications_active,
                  color: AppTheme.adminPrimary, size: 22),
            ),
            title: Text(n.title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            subtitle: Text(n.message,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: IconButton(
              icon: const Icon(Icons.check, color: Colors.white38),
              onPressed: () async {
                await ref.read(adminRepositoryProvider).markNotificationRead(n.id);
                _loadAll();
              },
            ),
          ),
        );
      },
    );
  }

  // ─────────────────── PENDING / SUBMISSIONS TAB ───────────────────

  Widget _buildPendingTab() {
    if (_templates.isEmpty) {
      return const Center(
        child: Text('No templates created yet.',
            style: TextStyle(color: Colors.white38, fontSize: 16)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: _templates.map((t) => _buildTemplateSection(t)).toList(),
    );
  }

  Widget _buildTemplateSection(GradingTemplate template) {
    final templateSubmissions =
        _submissions.where((s) => s.templateId == template.id).toList();

    // Group submissions by classId
    final Map<String, List<GradeSubmission>> byClass = {};
    for (final s in templateSubmissions) {
      byClass.putIfAbsent(s.classId, () => []).add(s);
    }

    final color = _examTypeColor(template.examTypeKey);
    final expectedClasses = _expectations[template.id] ?? {};

    // All classes verified?
    bool allVerified = false;
    bool anyPublished = false;

    if (expectedClasses.isNotEmpty && byClass.isNotEmpty) {
      allVerified = true;
      for (final clazz in expectedClasses.entries) {
        final classId = clazz.key;
        final expectedSubjectsCount = clazz.value;
        if (expectedSubjectsCount == 0) continue; 

        final subsForClass = byClass[classId] ?? [];
        final verifiedCount = subsForClass.where((s) => s.isVerified || s.isPublished).length;

        if (verifiedCount < expectedSubjectsCount) {
          allVerified = false;
          break;
        }
      }
      anyPublished = _submissions.any((s) => s.templateId == template.id && s.isPublished);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Template header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(_examTypeIcon(template.examTypeKey),
                      color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(template.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Wrap(
                        children: [
                          _miniChip(template.regulation, AppTheme.adminPrimary),
                          if (template.year != null)
                            _miniChip(
                                'Y${template.year} · S${template.semester}',
                                color),
                          _miniChip(
                              '${byClass.length} classes', Colors.white38),
                        ],
                      ),
                    ],
                  ),
                ),
                // Publish button (only active when all verified)
                if (!anyPublished)
                  AnimatedOpacity(
                    opacity: allVerified ? 1.0 : 0.35,
                    duration: const Duration(milliseconds: 300),
                    child: ElevatedButton.icon(
                      onPressed: allVerified && byClass.isNotEmpty
                          ? () => _publishTemplate(template)
                          : null,
                      icon: const Icon(Icons.rocket_launch, size: 16),
                      label: const Text('Publish All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => _unpublishTemplate(template),
                    icon: const Icon(Icons.undo, size: 16),
                    label: const Text('Unpublish'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),

          if (byClass.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'No submissions yet for this template.',
                style:
                    TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13),
              ),
            )
          else ...[
            const Divider(height: 1, color: Colors.white10),
            // Class cards
            ...byClass.entries.map((e) {
                final expectedCount = expectedClasses[e.key] ?? e.value.length;
                return _buildClassCard(e.key, e.value, template, color, expectedCount);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildClassCard(
    String classId,
    List<GradeSubmission> subs,
    GradingTemplate template,
    Color color,
    int expectedSubs,
  ) {
    final className = subs.first.className ?? classId;
    final branch = subs.first.branch ?? '';
    final year = subs.first.year;
    final semester = subs.first.semester;
    final totalSubs = expectedSubs;
    final submittedSubs = subs.length;
    final verifiedSubs = subs.where((s) => s.isVerified || s.isPublished).length;
    final editRequests = subs.where((s) => s.editRequested).length;

    final allVerified = verifiedSubs == totalSubs;
    final isPublished = subs.every((s) => s.isPublished);

    Color statusColor = Colors.orange;
    String statusText = '$verifiedSubs/$totalSubs verified ($submittedSubs submitted)';
    if (isPublished && allVerified) {
      statusColor = Colors.teal;
      statusText = 'Published';
    } else if (allVerified) {
      statusColor = Colors.green;
      statusText = 'All $totalSubs verified ✓';
    } else if (submittedSubs < totalSubs) {
      statusColor = Colors.redAccent;
      statusText = 'Missing subjects ($submittedSubs/$totalSubs)';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: allVerified ? Colors.green.withOpacity(0.3) : Colors.white10),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.class_, color: color, size: 18),
          ),
          title: Text(className,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (branch.isNotEmpty || year != null)
                Text(
                  [
                    if (branch.isNotEmpty) branch,
                    if (year != null) 'Year $year',
                    if (semester != null) 'Sem $semester',
                  ].join(' · '),
                  style:
                      const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(statusText,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                  if (editRequests > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('$editRequests edit request(s)',
                          style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Verify all button for this class
              if (!isPublished && !allVerified)
                TextButton.icon(
                  onPressed: () => _verifyClass(template.id, classId),
                  icon: const Icon(Icons.verified, size: 14, color: Colors.green),
                  label: const Text('Verify',
                      style: TextStyle(color: Colors.green, fontSize: 12)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              const Icon(Icons.expand_more, color: Colors.white38),
            ],
          ),
          children: [
            const Divider(height: 1, color: Colors.white10),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: subs.map((s) => _buildSubjectRow(s, template, color)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectRow(
      GradeSubmission sub, GradingTemplate template, Color color) {
    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    if (sub.isPublished) {
      statusColor = Colors.teal;
      statusIcon = Icons.check_circle;
      statusLabel = 'Published';
    } else if (sub.editRequested) {
      statusColor = Colors.orange;
      statusIcon = Icons.edit_note;
      statusLabel = 'Edit Requested';
    } else if (sub.isVerified) {
      statusColor = Colors.green;
      statusIcon = Icons.verified;
      statusLabel = 'Verified';
    } else {
      statusColor = Colors.blue;
      statusIcon = Icons.hourglass_top;
      statusLabel = 'Pending';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.book_outlined, color: color, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(sub.subjectName ?? sub.subjectId,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 12, color: statusColor),
                    const SizedBox(width: 4),
                    Text(statusLabel,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${sub.studentCount ?? 0} students',
              style: const TextStyle(color: Colors.white38, fontSize: 11)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // View student marks button
              TextButton.icon(
                onPressed: () => _viewSubjectGrades(sub, template),
                icon: const Icon(Icons.visibility, size: 14),
                label: const Text('View Marks', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white54,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
              ),
              // Allow edit button (when edit requested)
              if (sub.editRequested)
                TextButton.icon(
                  onPressed: () => _allowEdit(sub),
                  icon: const Icon(Icons.edit, size: 14, color: Colors.orange),
                  label: const Text('Allow Edit',
                      style: TextStyle(color: Colors.orange, fontSize: 12)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _verifyClass(String templateId, String classId) async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.verifyClassSubmissions(
          templateId: templateId, classId: classId);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✅ Class verified successfully!'),
        backgroundColor: Colors.green,
      ));
      _loadAll();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _publishTemplate(GradingTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Publish Results?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'This will publish all verified grades for "${template.name}" to students. This cannot be undone.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.publishTemplateGrades(template.id);
      await repo.markAllNotificationsRead();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '🚀 Results published for ${template.name}!'),
        backgroundColor: Colors.teal,
      ));
      _loadAll();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _unpublishTemplate(GradingTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Unpublish Results?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'This will revert all published grades for "${template.name}" back to verified status. Students will no longer see these grades.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Unpublish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.unpublishTemplateGrades(template.id);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('🔄 Results unpublished for ${template.name}!'),
        backgroundColor: Colors.orange,
      ));
      _loadAll();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _allowEdit(GradeSubmission sub) async {
    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.allowEditForSubmission(sub.id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✅ Teacher can now edit and resubmit.'),
        backgroundColor: Colors.orange,
      ));
      _loadAll();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _viewSubjectGrades(
      GradeSubmission sub, GradingTemplate template) async {
    final repo = ref.read(adminRepositoryProvider);
    final entries = await repo.getGradeEntriesForSubject(
      templateId: sub.templateId,
      classId: sub.classId,
      subjectId: sub.subjectId,
    );

    // Get schema for components
    JNTUExamSchema? schema;
    if (template.regulationId != null) {
      try {
        final regDoc = await repo.databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.regulationsCollection,
          documentId: template.regulationId!,
        );
        final reg = Regulation.fromJson({r'$id': regDoc.$id, ...regDoc.data});
        schema = reg.getExamSchema(template.examTypeKey);
      } catch (_) {}
    }
    schema ??= JNTUGradingSchema.getSchema(template.regulation, template.examTypeKey);

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, ctrl) => _buildGradeSheet(
            sub, entries, schema, ctrl),
      ),
    );
  }

  Widget _buildGradeSheet(
    GradeSubmission sub,
    List<GradeEntry> entries,
    JNTUExamSchema? schema,
    ScrollController ctrl,
  ) {
    final components = schema?.components ?? [];
    final color = _examTypeColor(sub.examTypeKey ?? 'mid');

    return Column(
      children: [
        // Handle
        Container(
          margin: const EdgeInsets.only(top: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2)),
        ),
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sub.subjectName ?? sub.subjectId,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18)),
                    Text(
                      '${sub.className ?? sub.classId} · ${entries.length} students',
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(schema?.totalMarks.toInt().toString() ?? '—',
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.white12, height: 24),
        // Column headers
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const SizedBox(
                  width: 150,
                  child: Text('Roll / Name',
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w600))),
              ...components.map((c) => Expanded(
                    child: Text(
                      c.label.split('(').first.trim().split(' ').take(2).join(' '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.w600),
                    ),
                  )),
              if (components.isEmpty)
                const Expanded(
                    child: Text('Score',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white38, fontSize: 11))),
              const SizedBox(
                  width: 48,
                  child: Text('Total',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w600))),
              const SizedBox(
                  width: 36,
                  child: Text('Grd',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38, fontSize: 11))),
            ],
          ),
        ),
        const Divider(color: Colors.white12),
        // Student rows
        Expanded(
          child: entries.isEmpty
              ? const Center(
                  child: Text('No grade data found.',
                      style: TextStyle(color: Colors.white38)))
              : ListView.separated(
                  controller: ctrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: Colors.white10, height: 1),
                  itemBuilder: (_, i) {
                    final g = entries[i];
                    final comps = g.components;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.rollNumber?.isNotEmpty == true
                                      ? g.rollNumber!
                                      : (g.studentId ?? '—'),
                                  style: TextStyle(
                                      color: color,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  g.isAbsent ? '${g.studentName ?? '—'} (Absent)' : (g.studentName ?? '—'),
                                  style: TextStyle(
                                      color: g.isAbsent ? Colors.white30 : Colors.white70,
                                      fontSize: 11),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          ...components.map((c) => Expanded(
                                child: Text(
                                  g.isAbsent ? 'Ab' : (comps[c.key]?.toStringAsFixed(1) ?? '—'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: g.isAbsent ? Colors.orange : Colors.white70,
                                      fontSize: 12),
                                ),
                              )),
                          if (components.isEmpty)
                            Expanded(
                              child: Text(
                                g.isAbsent ? 'Ab' : g.score.toStringAsFixed(1),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: g.isAbsent ? Colors.orange : Colors.white70,
                                    fontSize: 12),
                              ),
                            ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              g.isAbsent ? '0' : g.score.toStringAsFixed(1),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              g.grade,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ─────────────────── SETUP TAB (Templates + Regulations) ───────────────────

  Widget _buildSetupTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white38,
              indicator: BoxDecoration(
                color: AppTheme.adminPrimary,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              tabs: [
                Tab(text: 'Templates'),
                Tab(text: 'Regulations'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildTemplatesSetupList(),
                _buildRegulationsList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatesSetupList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _regulations.isEmpty
                  ? null
                  : () => _showCreateTemplateDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Create New Template'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.adminPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        if (_regulations.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.3))),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Create a Regulation first (go to Regulations tab), then create templates.',
                      style:
                          TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: _templates.isEmpty
              ? const Center(
                  child: Text('No templates yet.',
                      style: TextStyle(color: Colors.white38)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _templates.length,
                  itemBuilder: (_, i) {
                    final t = _templates[i];
                    final color = _examTypeColor(t.examTypeKey);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10)),
                            child: Icon(_examTypeIcon(t.examTypeKey),
                                color: color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.name,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600)),
                                Wrap(
                                  children: [
                                    _miniChip(t.regulation,
                                        AppTheme.adminPrimary),
                                    if (t.year != null)
                                      _miniChip(
                                          'Y${t.year}-S${t.semester}',
                                          color),
                                    _miniChip(
                                        '${t.maxMarks.toInt()} marks',
                                        Colors.white38),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: Colors.white38, size: 18),
                            onPressed: () =>
                                _showCreateTemplateDialog(existing: t),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 18),
                            onPressed: () => _deleteTemplate(t),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRegulationsList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RegulationEditorPage()),
              ).then((_) => _loadAll()),
              icon: const Icon(Icons.add),
              label: const Text('Create New Regulation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.adminPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        Expanded(
          child: _regulations.isEmpty
              ? const Center(
                  child: Text('No regulations yet.',
                      style: TextStyle(color: Colors.white38)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _regulations.length,
                  itemBuilder: (_, i) {
                    final r = _regulations[i];
                    final schemas = r.allSchemas;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: AppTheme.adminPrimary.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.rule_folder,
                                color: AppTheme.adminPrimary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.name,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                                if (r.description.isNotEmpty)
                                  Text(r.description,
                                      style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 12)),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 4,
                                  children: schemas.entries.map((e) {
                                    final c = _examTypeColor(e.key);
                                    return _miniChip(
                                        '${e.value.components.length} comp · ${e.value.totalMarks.toInt()}m',
                                        c);
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    color: Colors.white38, size: 18),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const RegulationEditorPage()),
                                ).then((_) => _loadAll()),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red, size: 18),
                                onPressed: () => _deleteRegulation(r),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ─────────────────── DIALOGS & ACTIONS ───────────────────

  void _showCreateTemplateDialog({GradingTemplate? existing}) {
    final nameCtrl =
        TextEditingController(text: existing?.name ?? '');
    final descCtrl =
        TextEditingController(text: existing?.description ?? '');
    Regulation? selectedRegulation = existing != null
        ? _regulations
                .where((r) =>
                    r.id == existing.regulationId ||
                    r.name == existing.regulation)
                .firstOrNull ??
            (_regulations.isNotEmpty ? _regulations.first : null)
        : (_regulations.isNotEmpty ? _regulations.first : null);
    String selectedExamTypeKey = existing?.examTypeKey ?? 'mid';
    int selectedYear = existing?.year ?? 1;
    int selectedSemester = existing?.semester ?? 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final regulation = selectedRegulation;
          final schema = regulation?.getExamSchema(selectedExamTypeKey) ??
              JNTUGradingSchema.getSchema('R22', selectedExamTypeKey);

          return AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                    color: AppTheme.adminPrimary.withOpacity(0.4))),
            title: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: AppTheme.adminPrimary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.school,
                    color: AppTheme.adminPrimary, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                  existing == null
                      ? 'Create Exam Template'
                      : 'Edit Exam Template',
                  style:
                      const TextStyle(color: Colors.white, fontSize: 16)),
            ]),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Regulation picker
                    _dlgLabel('Regulation'),
                    if (_regulations.isEmpty)
                      _warningBox(
                          'Create a Regulation first in the Regulations tab.')
                    else
                      DropdownButtonFormField<Regulation>(
                        value: selectedRegulation,
                        dropdownColor: const Color(0xFF1A1A2E),
                        style: const TextStyle(color: Colors.white),
                        decoration: _dlgInputDecor(),
                        items: _regulations
                            .map((r) => DropdownMenuItem(
                                value: r,
                                child: Text(r.name,
                                    style: const TextStyle(
                                        color: Colors.white))))
                            .toList(),
                        onChanged: (r) =>
                            setDlg(() => selectedRegulation = r),
                      ),
                    const SizedBox(height: 16),
                    // Year + Semester
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _dlgLabel('Year'),
                              DropdownButtonFormField<int>(
                                value: selectedYear,
                                dropdownColor: const Color(0xFF1A1A2E),
                                style: const TextStyle(color: Colors.white),
                                decoration: _dlgInputDecor(),
                                items: [1, 2, 3, 4]
                                    .map((y) => DropdownMenuItem(
                                        value: y,
                                        child: Text('Year $y',
                                            style: const TextStyle(
                                                color: Colors.white))))
                                    .toList(),
                                onChanged: (y) =>
                                    setDlg(() => selectedYear = y!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _dlgLabel('Semester'),
                              DropdownButtonFormField<int>(
                                value: selectedSemester,
                                dropdownColor: const Color(0xFF1A1A2E),
                                style: const TextStyle(color: Colors.white),
                                decoration: _dlgInputDecor(),
                                items: [1, 2]
                                    .map((s) => DropdownMenuItem(
                                        value: s,
                                        child: Text('Sem $s',
                                            style: const TextStyle(
                                                color: Colors.white))))
                                    .toList(),
                                onChanged: (s) =>
                                    setDlg(() => selectedSemester = s!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Exam type
                    _dlgLabel('Exam Type'),
                    ...JNTUGradingSchema.examTypeLabels.entries.map((e) {
                      final sel = selectedExamTypeKey == e.key;
                      final s = regulation?.getExamSchema(e.key) ??
                          JNTUGradingSchema.getSchema('R22', e.key);
                      final c = _examTypeColor(e.key);
                      return GestureDetector(
                        onTap: () =>
                            setDlg(() => selectedExamTypeKey = e.key),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: sel
                                ? c.withOpacity(0.12)
                                : Colors.white.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: sel ? c : Colors.white12),
                          ),
                          child: Row(
                            children: [
                              Icon(_examTypeIcon(e.key),
                                  color: sel ? c : Colors.white38,
                                  size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(e.value,
                                        style: TextStyle(
                                            color: sel
                                                ? Colors.white
                                                : Colors.white60,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13)),
                                    if (s != null)
                                      Text(
                                          '${s.components.length} components · ${s.totalMarks.toInt()} marks',
                                          style: TextStyle(
                                              color: sel
                                                  ? c
                                                  : Colors.white30,
                                              fontSize: 11)),
                                  ],
                                ),
                              ),
                              if (sel)
                                Icon(Icons.check_circle, color: c, size: 18),
                            ],
                          ),
                        ),
                      );
                    }),
                    // Schema preview
                    if (schema != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Total: ${schema.totalMarks.toInt()} marks',
                                style: TextStyle(
                                    color: _examTypeColor(
                                        selectedExamTypeKey),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                            const SizedBox(height: 6),
                            ...schema.components.map((c) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    children: [
                                      const Text('•',
                                          style: TextStyle(
                                              color:
                                                  AppTheme.adminPrimary)),
                                      const SizedBox(width: 5),
                                      Expanded(
                                          child: Text(c.label,
                                              style: const TextStyle(
                                                  color: Colors.white54,
                                                  fontSize: 11))),
                                      Text('${c.maxMarks.toInt()}',
                                          style: const TextStyle(
                                              color: AppTheme.adminPrimary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12)),
                                    ],
                                  ),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Name field
                    TextField(
                      controller: nameCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dlgInputDecor().copyWith(
                        labelText: 'Template Name (e.g. Mid-1, Lab Final)',
                        labelStyle:
                            const TextStyle(color: Colors.white54),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 2,
                      decoration: _dlgInputDecor().copyWith(
                        labelText: 'Description (optional)',
                        labelStyle:
                            const TextStyle(color: Colors.white54),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white38)),
              ),
              ElevatedButton(
                onPressed: selectedRegulation == null
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        final schema =
                            selectedRegulation!.getExamSchema(
                                    selectedExamTypeKey) ??
                                JNTUGradingSchema.getSchema(
                                    'R22', selectedExamTypeKey);
                        final maxMarks = schema?.totalMarks ?? 100.0;
                        final repo = ref.read(adminRepositoryProvider);
                        if (existing == null) {
                          await repo.createGradingTemplate(
                            name: nameCtrl.text.trim().isEmpty
                                ? '${selectedRegulation!.name} ${JNTUGradingSchema.examTypeLabels[selectedExamTypeKey]}'
                                : nameCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            regulation: selectedRegulation!.name,
                            examTypeKey: selectedExamTypeKey,
                            regulationId: selectedRegulation!.id,
                            maxMarks: maxMarks,
                            year: selectedYear,
                            semester: selectedSemester,
                          );
                        } else {
                          await repo.updateGradingTemplate(
                            templateId: existing.id,
                            name: nameCtrl.text.trim().isEmpty
                                ? existing.name
                                : nameCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            regulation: selectedRegulation!.name,
                            examTypeKey: selectedExamTypeKey,
                            regulationId: selectedRegulation!.id,
                            maxMarks: maxMarks,
                            year: selectedYear,
                            semester: selectedSemester,
                          );
                        }
                        _loadAll();
                      },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.adminPrimary),
                child: Text(existing == null ? 'Create' : 'Update'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteTemplate(GradingTemplate t) async {
    final ok = await _confirmDelete('Delete template "${t.name}"?');
    if (!ok) return;
    await ref.read(adminRepositoryProvider).deleteGradingTemplate(t.id);
    _loadAll();
  }

  Future<void> _deleteRegulation(Regulation r) async {
    final ok = await _confirmDelete('Delete regulation "${r.name}"?');
    if (!ok) return;
    await ref.read(adminRepositoryProvider).deleteRegulation(r.id);
    _loadAll();
  }

  Future<bool> _confirmDelete(String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Delete',
            style: TextStyle(color: Colors.white)),
        content:
            Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white38))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete')),
        ],
      ),
    );
    return result ?? false;
  }

  // Dialog helpers
  Widget _dlgLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      );

  Widget _warningBox(String msg) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.orange.withOpacity(0.3))),
        child: Row(
          children: [
            const Icon(Icons.warning_amber, color: Colors.orange, size: 16),
            const SizedBox(width: 8),
            Expanded(
                child: Text(msg,
                    style:
                        TextStyle(color: Colors.orange.shade100, fontSize: 12))),
          ],
        ),
      );

  InputDecoration _dlgInputDecor() => InputDecoration(
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.adminPrimary)),
      );
}
