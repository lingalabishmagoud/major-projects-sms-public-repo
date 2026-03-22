import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class SyllabusViewPage extends StatefulWidget {
  final String classSubjectId;
  final String subjectName;
  final String subjectCode;
  final String subjectType;
  final String facultyName;
  final Color accentColor;

  const SyllabusViewPage({
    super.key,
    required this.classSubjectId,
    required this.subjectName,
    required this.subjectCode,
    required this.subjectType,
    required this.facultyName,
    this.accentColor = AppTheme.neonCyan,
  });

  @override
  State<SyllabusViewPage> createState() => _SyllabusViewPageState();
}

class _SyllabusViewPageState extends State<SyllabusViewPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _units = [];

  @override
  void initState() {
    super.initState();
    _loadSyllabus();
  }

  Future<void> _loadSyllabus() async {
    try {
      final db = Databases(
        Client()
            .setEndpoint(AppwriteConstants.endpoint)
            .setProject(AppwriteConstants.projectId),
      );
      final res = await db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.syllabiCollection,
        queries: [
          Query.equal('class_subject_id', widget.classSubjectId),
          Query.limit(1),
        ],
      );
      if (res.documents.isNotEmpty) {
        final raw =
            res.documents.first.data['units_json'] as String? ?? '[]';
        _units = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('Load syllabus error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  // ── Stats helpers ────────────────────────────────────────────────────────
  int _countTopics(Map<String, dynamic> unit) =>
      ((unit['topics'] as List?) ?? []).length;

  int _countDoneTopics(Map<String, dynamic> unit) =>
      ((unit['topics'] as List?) ?? [])
          .where((t) => (t as Map)['completed'] == true)
          .length;

  int _countSubTopics(Map<String, dynamic> topic) =>
      ((topic['subTopics'] as List?) ?? []).length;

  int _countDoneSubTopics(Map<String, dynamic> topic) =>
      ((topic['subTopics'] as List?) ?? [])
          .where((s) {
            if (s is Map) return s['completed'] == true;
            return false;
          })
          .length;

  int get _totalTopicsAll => _units.fold(0, (s, u) => s + _countTopics(u));
  int get _doneTopicsAll => _units.fold(0, (s, u) => s + _countDoneTopics(u));

  @override
  Widget build(BuildContext context) {
    final isLab = widget.subjectType.toLowerCase() == 'lab';
    final accent = widget.accentColor;

    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(isLab, accent),
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.neonCyan),
                  ),
                )
              else if (_units.isEmpty)
                _buildEmpty()
              else ...[
                if (_totalTopicsAll > 0) _buildProgressBar(accent),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) =>
                          _buildUnitCard(_units[i], accent, i),
                      childCount: _units.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────── App bar
  SliverAppBar _buildAppBar(bool isLab, Color accent) {
    return SliverAppBar(
      expandedHeight: 210,
      backgroundColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent.withOpacity(0.55), accent.withOpacity(0.18)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 88, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    _pill(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(isLab ? Icons.science : Icons.menu_book,
                              color: accent, size: 12),
                          const SizedBox(width: 5),
                          Text(widget.subjectType,
                              style: TextStyle(
                                  color: accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      color: accent.withOpacity(0.22),
                      border: accent.withOpacity(0.6),
                    ),
                    const SizedBox(width: 8),
                    _pill(
                      child: Text(widget.subjectCode,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                      color: Colors.white.withOpacity(0.1),
                      border: Colors.white24,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(widget.subjectName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Faculty: ${widget.facultyName}',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(
      {required Widget child,
      required Color color,
      required Color border}) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  // ───────────────────────────────────────────── Overall progress bar
  Widget _buildProgressBar(Color accent) {
    final done = _doneTopicsAll;
    final total = _totalTopicsAll;
    final pct = total > 0 ? (done / total * 100).round() : 0;

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.track_changes_rounded,
                        color: accent, size: 16),
                    const SizedBox(width: 8),
                    const Text('Course Progress',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                Text('$done / $total topics ($pct%)',
                    style: TextStyle(
                        color: done == total
                            ? Colors.greenAccent
                            : Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: total > 0 ? done / total : 0,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation(
                    done == total ? Colors.greenAccent : accent),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────── Empty state
  Widget _buildEmpty() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined,
                size: 70, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 16),
            const Text('Syllabus not uploaded yet',
                style:
                    TextStyle(color: Colors.white54, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Your teacher will upload it soon.',
                style:
                    TextStyle(color: Colors.white30, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────── Unit card
  Widget _buildUnitCard(
      Map<String, dynamic> unit, Color accent, int index) {
    final topics = (unit['topics'] as List?) ?? [];
    final done = _countDoneTopics(unit);
    final total = _countTopics(unit);
    final allDone = total > 0 && done == total;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: allDone
            ? Colors.green.withOpacity(0.06)
            : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: allDone
                ? Colors.greenAccent.withOpacity(0.3)
                : accent.withOpacity(0.22)),
      ),
      child: ExpansionTile(
        initiallyExpanded: index == 0,
        tilePadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        childrenPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        leading: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: allDone
                ? Colors.greenAccent.withOpacity(0.15)
                : accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: allDone
                    ? Colors.greenAccent.withOpacity(0.5)
                    : accent.withOpacity(0.35)),
          ),
          child: allDone
              ? const Icon(Icons.check_circle_rounded,
                  color: Colors.greenAccent, size: 22)
              : Text('${index + 1}',
                  style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
        ),
        title: Text(
          unit['unitNumber'] ?? 'Unit ${index + 1}',
          style: TextStyle(
              color: allDone ? Colors.greenAccent : accent,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              unit['unitName'] ?? '',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600),
            ),
            if (total > 0) ...[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: done / total,
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation(
                      allDone ? Colors.greenAccent : accent),
                  minHeight: 3,
                ),
              ),
            ],
          ],
        ),
        trailing: total > 0
            ? Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: allDone
                      ? Colors.greenAccent.withOpacity(0.12)
                      : accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$done/$total',
                    style: TextStyle(
                        color: allDone ? Colors.greenAccent : accent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              )
            : null,
        children: topics.isEmpty
            ? [
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No topics yet.',
                      style: TextStyle(
                          color: Colors.white30, fontSize: 13)),
                )
              ]
            : topics
                .map<Widget>((t) =>
                    _buildTopicRow(t as Map<String, dynamic>, accent))
                .toList(),
      ),
    );
  }

  // ──────────────────────────────────────────────────── Topic row
  Widget _buildTopicRow(Map<String, dynamic> topic, Color accent) {
    final isCompleted = topic['completed'] == true;
    final subTopics = (topic['subTopics'] as List?) ?? [];
    final doneSub = _countDoneSubTopics(topic);
    final totalSub = _countSubTopics(topic);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Completion icon
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isCompleted ? Colors.greenAccent : Colors.white30,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic['name'] ?? '',
                      style: TextStyle(
                        color: isCompleted
                            ? Colors.greenAccent.shade200
                            : Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor:
                            Colors.greenAccent.withOpacity(0.6),
                      ),
                    ),
                    if (totalSub > 0)
                      Text('$doneSub/$totalSub sub-topics done',
                          style: TextStyle(
                              color: doneSub == totalSub
                                  ? Colors.tealAccent
                                  : Colors.white38,
                              fontSize: 10)),
                  ],
                ),
              ),
              if (isCompleted)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Done',
                      style: TextStyle(
                          color: Colors.greenAccent, fontSize: 9)),
                ),
            ],
          ),

          // Sub-topics
          if (subTopics.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: subTopics.map<Widget>((s) {
                  final subName = s is Map
                      ? (s['name'] as String? ?? '')
                      : s.toString();
                  final subDone =
                      s is Map ? s['completed'] == true : false;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          subDone
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          color:
                              subDone ? Colors.tealAccent : Colors.white24,
                          size: 14,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            subName,
                            style: TextStyle(
                              color: subDone
                                  ? Colors.tealAccent.shade100
                                  : Colors.white54,
                              fontSize: 12,
                              decoration: subDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              decorationColor:
                                  Colors.tealAccent.withOpacity(0.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 4),
          Divider(color: Colors.white.withOpacity(0.05), height: 1),
        ],
      ),
    );
  }
}
