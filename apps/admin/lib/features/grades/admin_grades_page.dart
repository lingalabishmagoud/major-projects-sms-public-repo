import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/admin_repository_grades.dart';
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
  List<GradeEntry> _pendingGrades = [];
  List<SubjectSubmissionSummary> _dashboard = [];
  List<AdminNotification> _notifications = [];
  List<Regulation> _regulations = [];
  bool _isPublishing = false;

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
      repo.getPendingGrades(),
      repo.getUnreadNotifications(),
      repo.getRegulations(),
      repo.getSubmissionDashboard(),
    ]);
    if (!mounted) return;
    setState(() {
      _templates = results[0] as List<GradingTemplate>;
      _pendingGrades = results[1] as List<GradeEntry>;
      _notifications = results[2] as List<AdminNotification>;
      _regulations = results[3] as List<Regulation>;
      _dashboard = results[4] as List<SubjectSubmissionSummary>;
      _isLoading = false;
    });
  }

  Future<void> _publishAll() async {
    if (_pendingGrades.isEmpty) return;
    setState(() => _isPublishing = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      final ids = _pendingGrades
          .map((g) => g.id)
          .whereType<String>()
          .toList();
      await repo.publishGrades(ids);
      // Mark all notifications read
      await repo.markAllNotificationsRead();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✅ All grades published to students!'),
          backgroundColor: Colors.green,
        ));
        _loadAll();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  void _showCreateTemplateDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? selectedRegulationId;
    Regulation? selectedRegulation =
        _regulations.isNotEmpty ? _regulations.first : null;
    String selectedExamTypeKey = 'mid';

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
              const Text('Create Exam Template',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            ]),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Regulation picker
                    const Text('Regulation',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    if (_regulations.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: Colors.orange.withOpacity(0.3))),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber,
                                color: Colors.orange, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No regulations found. Go to Regulations tab to create R22 or R18 first.',
                                style: TextStyle(
                                    color: Colors.orange.shade100,
                                    fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      DropdownButtonFormField<Regulation>(
                        value: selectedRegulation,
                        dropdownColor: const Color(0xFF1A1A2E),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppTheme.adminPrimary)),
                        ),
                        items: _regulations.map((r) {
                          return DropdownMenuItem(
                            value: r,
                            child: Text(r.name,
                                style: const TextStyle(color: Colors.white)),
                          );
                        }).toList(),
                        onChanged: (r) =>
                            setDlg(() => selectedRegulation = r),
                      ),
                    const SizedBox(height: 16),
                    // Exam type
                    const Text('Exam Type',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...JNTUGradingSchema.examTypeLabels.entries.map((e) {
                      final sel = selectedExamTypeKey == e.key;
                      final s = regulation?.getExamSchema(e.key) ??
                          JNTUGradingSchema.getSchema('R22', e.key);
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
                                ? _examTypeColor(e.key).withOpacity(0.12)
                                : Colors.white.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: sel
                                    ? _examTypeColor(e.key)
                                    : Colors.white12),
                          ),
                          child: Row(
                            children: [
                              Icon(_examTypeIcon(e.key),
                                  color: sel
                                      ? _examTypeColor(e.key)
                                      : Colors.white38,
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
                                                  ? _examTypeColor(e.key)
                                                  : Colors.white30,
                                              fontSize: 11)),
                                  ],
                                ),
                              ),
                              if (sel)
                                Icon(Icons.check_circle,
                                    color: _examTypeColor(e.key), size: 18),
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
                                    color: _examTypeColor(selectedExamTypeKey),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                            const SizedBox(height: 6),
                            ...schema.components.map((c) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    children: [
                                      const Text('•',
                                          style: TextStyle(
                                              color: AppTheme.adminPrimary)),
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
                    TextField(
                      controller: nameCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Template Name (e.g. Mid-1, Lab Final)',
                        labelStyle:
                            const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: AppTheme.adminPrimary)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Description (optional)',
                        labelStyle:
                            const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: AppTheme.adminPrimary)),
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
                      style: TextStyle(color: Colors.white54))),
              GradientButton(
                text: 'Create',
                onPressed: () async {
                  if (nameCtrl.text.isEmpty || selectedRegulation == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                        content:
                            Text('Enter name and select a regulation')));
                    return;
                  }
                  final s = selectedRegulation!.getExamSchema(selectedExamTypeKey) ??
                      JNTUGradingSchema.getSchema('R22', selectedExamTypeKey);
                  try {
                    await ref.read(adminRepositoryProvider).createGradingTemplate(
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          regulation: selectedRegulation!.name,
                          examTypeKey: selectedExamTypeKey,
                          regulationId: selectedRegulation!.id,
                          maxMarks: s?.totalMarks ?? 100,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    _loadAll();
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Failed: $e')));
                    }
                  }
                },
                gradient: AppTheme.adminGradient,
              ),
            ],
          );
        },
      ),
    );
  }

  Color _examTypeColor(String key) {
    switch (key) {
      case 'mid': return Colors.blue;
      case 'internal_lab': return Colors.green;
      case 'external_lab': return Colors.orange;
      case 'semester': return Colors.purple;
      default: return Colors.grey;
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

  Color _gradeColor(String g) {
    switch (g) {
      case 'O': return Colors.amber;
      case 'A+': return const Color(0xFF00E676);
      case 'A': return Colors.greenAccent;
      case 'B+': return Colors.lightBlueAccent;
      case 'B': return Colors.blue;
      case 'C': return Colors.orange;
      case 'P': return Colors.deepOrange;
      default: return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Grading System',
            style:
                TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Notification bell
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white70),
                onPressed: () => _showNotificationsSheet(),
              ),
              if (_notifications.isNotEmpty)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    child: Center(
                      child: Text('${_notifications.length}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppTheme.adminPrimary),
            tooltip: 'Create Template',
            onPressed: _showCreateTemplateDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.adminPrimary,
          labelColor: AppTheme.adminPrimary,
          unselectedLabelColor: Colors.white38,
          labelStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          tabs: [
            const Tab(text: 'Templates'),
            Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Pending'),
                if (_pendingGrades.isNotEmpty) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('${_pendingGrades.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold)),
                  ),
                ]
              ]),
            ),
            Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Regulations'),
                if (_regulations.isNotEmpty) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppTheme.adminPrimary,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('${_regulations.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold)),
                  ),
                ]
              ]),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(color: AppTheme.adminPrimary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTemplatesTab(),
                _buildPendingTab(),
                _buildRegulationsTab(),
              ],
            ),
    );
  }

  // ─────────────────── NOTIFICATIONS BOTTOM SHEET ───────────────────
  void _showNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Notifications (${_notifications.length} unread)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                if (_notifications.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(adminRepositoryProvider)
                          .markAllNotificationsRead();
                      Navigator.pop(ctx);
                      _loadAll();
                    },
                    child: const Text('Mark all read',
                        style: TextStyle(
                            color: AppTheme.adminPrimary, fontSize: 12)),
                  ),
              ],
            ),
            const Divider(color: Colors.white12),
            if (_notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                    child: Text('All caught up! 🎉',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 14))),
              )
            else
              ...(_notifications.take(5).map((n) => _notificationTile(n))),
          ],
        ),
      ),
    );
  }

  Widget _notificationTile(AdminNotification n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.adminPrimary.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: AppTheme.adminPrimary.withOpacity(0.15),
                shape: BoxShape.circle),
            child: const Icon(Icons.assignment_turned_in,
                color: AppTheme.adminPrimary, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12)),
                const SizedBox(height: 3),
                Text(n.message,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────── TEMPLATES TAB ───────────────────
  Widget _buildTemplatesTab() {
    if (_templates.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined,
                size: 72, color: Colors.white.withOpacity(0.2)),
            const SizedBox(height: 16),
            const Text('No templates yet',
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text(
                'First create a Regulation (tab 3), then tap + to create an exam template.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppTheme.adminPrimary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _templates.length,
        itemBuilder: (_, i) {
          final t = _templates[i];
          final color = _examTypeColor(t.examTypeKey);
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            child: GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(_examTypeIcon(t.examTypeKey),
                        color: color, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        const SizedBox(height: 4),
                        Wrap(spacing: 5, children: [
                          _chip(t.regulation, AppTheme.adminPrimary),
                          _chip(
                              JNTUGradingSchema.examTypeLabels[
                                      t.examTypeKey] ??
                                  t.examTypeKey,
                              color),
                        ]),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${t.maxMarks.toInt()}',
                          style: TextStyle(
                              color: color,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      const Text('marks',
                          style: TextStyle(
                              color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────── PENDING TAB (Dashboard + Publish) ───────────────────
  Widget _buildPendingTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppTheme.adminPrimary,
      child: CustomScrollView(
        slivers: [
          // Submission Dashboard
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.dashboard, color: Colors.white54, size: 16),
                    const SizedBox(width: 6),
                    const Text('Submission Dashboard',
                        style: TextStyle(
                            color: Colors.white54,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ]),
                  const SizedBox(height: 10),
                  if (_dashboard.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.03),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Center(
                        child: Text('No pending submissions',
                            style:
                                TextStyle(color: Colors.white24, fontSize: 13)),
                      ),
                    )
                  else
                    ..._dashboard.map((summary) =>
                        _buildDashboardCard(summary)),
                  const SizedBox(height: 16),
                  // Publish button
                  if (_pendingGrades.isNotEmpty)
                    Opacity(
                      opacity: _isPublishing ? 0.6 : 1.0,
                      child: GradientButton(
                        text: _isPublishing
                            ? 'Publishing...'
                            : '🚀 Publish All to Students (${_pendingGrades.length} grades)',
                        onPressed: () {
                          if (!_isPublishing) _publishAll();
                        },
                        gradient: AppTheme.adminGradient,
                        isLoading: _isPublishing,
                      ),
                    ),
                  if (_pendingGrades.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.green.withOpacity(0.2)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green, size: 20),
                          SizedBox(width: 10),
                          Text('All grades published — no pending submissions.',
                              style: TextStyle(
                                  color: Colors.green, fontSize: 13)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (_pendingGrades.isNotEmpty) ...[
                    const Text('Grade Details',
                        style: TextStyle(
                            color: Colors.white54,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          // Individual grade cards
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildGradeCard(_pendingGrades[i]),
              ),
              childCount: _pendingGrades.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  Widget _buildDashboardCard(SubjectSubmissionSummary summary) {
    final color = _examTypeColor(summary.examTypeKey);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_examTypeIcon(summary.examTypeKey),
                  color: color, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    '${summary.templateName} · ${summary.regulation}',
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(
                    '${summary.submittedSubjects.length} subject${summary.submittedSubjects.length > 1 ? 's' : ''} submitted',
                    style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...summary.submittedSubjects.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(s.subjectName,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ),
                    Text('${s.studentCount} students',
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildGradeCard(GradeEntry grade) {
    final color = _examTypeColor(grade.examTypeKey ?? '');
    final pct = grade.maxScore > 0
        ? (grade.score / grade.maxScore) * 100
        : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassContainer(
        padding: const EdgeInsets.all(14),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.15),
              child: Icon(_examTypeIcon(grade.examTypeKey ?? ''),
                  color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(grade.studentName ?? 'Student',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  Text(grade.subjectName,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11)),
                  Text(grade.examType,
                      style: TextStyle(
                          color: color.withOpacity(0.7), fontSize: 10)),
                ],
              ),
            ),
            Text(grade.grade,
                style: TextStyle(
                    color: _gradeColor(grade.grade),
                    fontWeight: FontWeight.bold,
                    fontSize: 22)),
            const SizedBox(width: 8),
            Text('${grade.score.toInt()}/${grade.maxScore.toInt()}',
                style: const TextStyle(
                    color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // ─────────────────── REGULATIONS TAB ───────────────────
  Widget _buildRegulationsTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GradientButton(
            text: '+ Manage Regulations',
            onPressed: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const RegulationEditorPage()));
              _loadAll();
            },
            gradient: AppTheme.adminGradient,
          ),
          const SizedBox(height: 16),
          if (_regulations.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance,
                        size: 72,
                        color: Colors.white.withOpacity(0.15)),
                    const SizedBox(height: 16),
                    const Text('No regulations created yet',
                        style: TextStyle(
                            color: Colors.white38, fontSize: 16)),
                    const SizedBox(height: 6),
                    const Text(
                        'Tap "Manage Regulations" above to create R22, R18, or any custom regulation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white24, fontSize: 12)),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: _regulations.length,
                itemBuilder: (_, i) {
                  final reg = _regulations[i];
                  final schemas = reg.allSchemas;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: AppTheme.adminGradient,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(reg.name,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  reg.description.isEmpty
                                      ? '${schemas.length} exam types configured'
                                      : reg.description,
                                  style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 12)),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: schemas.entries.map((e) {
                              final color = _examTypeColor(e.key);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                    color: color.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: color.withOpacity(0.2))),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(_examTypeIcon(e.key),
                                        color: color, size: 12),
                                    const SizedBox(width: 4),
                                    Text(
                                        '${JNTUGradingSchema.examTypeLabels[e.key]?.split(' ').first}: ${e.value.totalMarks.toInt()}m',
                                        style: TextStyle(
                                            color: color,
                                            fontSize: 10,
                                            fontWeight:
                                                FontWeight.w600)),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}
