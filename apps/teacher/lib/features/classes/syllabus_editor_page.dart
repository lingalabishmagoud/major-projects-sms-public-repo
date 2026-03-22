import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// -----------------------------------------------------------------------
// Data models
// -----------------------------------------------------------------------
class SyllabusSubTopic {
  String name;
  bool completed;

  SyllabusSubTopic({required this.name, this.completed = false});

  Map<String, dynamic> toJson() => {'name': name, 'completed': completed};

  factory SyllabusSubTopic.fromJson(dynamic raw) {
    if (raw is String) return SyllabusSubTopic(name: raw); // legacy support
    final j = raw as Map<String, dynamic>;
    return SyllabusSubTopic(
      name: j['name'] as String? ?? '',
      completed: j['completed'] as bool? ?? false,
    );
  }
}

class SyllabusTopic {
  String name;
  bool completed;
  List<SyllabusSubTopic> subTopics;

  SyllabusTopic({
    required this.name,
    this.completed = false,
    List<SyllabusSubTopic>? subTopics,
  }) : subTopics = subTopics ?? [];

  Map<String, dynamic> toJson() => {
        'name': name,
        'completed': completed,
        'subTopics': subTopics.map((s) => s.toJson()).toList(),
      };

  factory SyllabusTopic.fromJson(Map<String, dynamic> j) => SyllabusTopic(
        name: j['name'] as String? ?? '',
        completed: j['completed'] as bool? ?? false,
        subTopics: ((j['subTopics'] as List?) ?? [])
            .map((s) => SyllabusSubTopic.fromJson(s))
            .toList(),
      );
}

class SyllabusUnit {
  String unitNumber;
  String unitName;
  List<SyllabusTopic> topics;

  SyllabusUnit({
    required this.unitNumber,
    required this.unitName,
    List<SyllabusTopic>? topics,
  }) : topics = topics ?? [];

  Map<String, dynamic> toJson() => {
        'unitNumber': unitNumber,
        'unitName': unitName,
        'topics': topics.map((t) => t.toJson()).toList(),
      };

  factory SyllabusUnit.fromJson(Map<String, dynamic> j) => SyllabusUnit(
        unitNumber: j['unitNumber'] as String? ?? '',
        unitName: j['unitName'] as String? ?? '',
        topics: ((j['topics'] as List?) ?? [])
            .map((t) => SyllabusTopic.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}

// -----------------------------------------------------------------------
// Page
// -----------------------------------------------------------------------
class SyllabusEditorPage extends StatefulWidget {
  final String classSubjectId;
  final String subjectId;
  final String subjectName;
  final String teacherId;

  const SyllabusEditorPage({
    super.key,
    required this.classSubjectId,
    required this.subjectId,
    required this.subjectName,
    required this.teacherId,
  });

  @override
  State<SyllabusEditorPage> createState() => _SyllabusEditorPageState();
}

class _SyllabusEditorPageState extends State<SyllabusEditorPage> {
  bool _isLoading = true;
  bool _isSaving = false;
  String? _syllabusDocId;
  List<SyllabusUnit> _units = [];
  late final Databases _db;

  @override
  void initState() {
    super.initState();
    _db = Databases(
      Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId),
    );
    _loadSyllabus();
  }

  Future<void> _loadSyllabus() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.syllabiCollection,
        queries: [
          Query.equal('class_subject_id', widget.classSubjectId),
          Query.limit(1),
        ],
      );
      if (res.documents.isNotEmpty) {
        final doc = res.documents.first;
        _syllabusDocId = doc.$id;
        final raw = doc.data['units_json'] as String? ?? '[]';
        final list = jsonDecode(raw) as List;
        _units = list
            .map((u) => SyllabusUnit.fromJson(u as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Load syllabus error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveSyllabus() async {
    setState(() => _isSaving = true);
    try {
      final jsonStr = jsonEncode(_units.map((u) => u.toJson()).toList());
      // teacher_id might be empty — use a placeholder so Appwrite required field passes
      final teacherId =
          widget.teacherId.isNotEmpty ? widget.teacherId : 'system';
      final data = {
        'subject_id': widget.subjectId.isNotEmpty ? widget.subjectId : 'unknown',
        'class_subject_id': widget.classSubjectId,
        'teacher_id': teacherId,
        'units_json': jsonStr,
      };
      if (_syllabusDocId != null) {
        await _db.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.syllabiCollection,
          documentId: _syllabusDocId!,
          data: data,
        );
      } else {
        final doc = await _db.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.syllabiCollection,
          documentId: ID.unique(),
          data: data,
        );
        _syllabusDocId = doc.$id;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✅ Syllabus saved successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
    if (mounted) setState(() => _isSaving = false);
  }

  // ---- Unit operations ----
  void _addUnit() {
    setState(() => _units.add(SyllabusUnit(
          unitNumber: 'Unit ${_units.length + 1}',
          unitName: '',
        )));
  }

  void _deleteUnit(int ui) => setState(() => _units.removeAt(ui));

  // ---- Topic operations ----
  void _addTopic(int ui) =>
      setState(() => _units[ui].topics.add(SyllabusTopic(name: '')));

  void _deleteTopic(int ui, int ti) =>
      setState(() => _units[ui].topics.removeAt(ti));

  void _toggleTopic(int ui, int ti) => setState(() {
        _units[ui].topics[ti].completed = !_units[ui].topics[ti].completed;
      });

  // ---- SubTopic operations ----
  void _addSubTopic(int ui, int ti) => setState(
        () => _units[ui].topics[ti].subTopics.add(SyllabusSubTopic(name: '')),
      );

  void _deleteSubTopic(int ui, int ti, int si) =>
      setState(() => _units[ui].topics[ti].subTopics.removeAt(si));

  void _toggleSubTopic(int ui, int ti, int si) => setState(() {
        final st = _units[ui].topics[ti].subTopics[si];
        st.completed = !st.completed;
      });

  // Completion counts
  int _completedTopics(SyllabusUnit u) =>
      u.topics.where((t) => t.completed).length;
  int _completedSubTopics(SyllabusTopic t) =>
      t.subTopics.where((s) => s.completed).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                if (_isLoading)
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.teacherPrimary),
                    ),
                  )
                else
                  Expanded(
                    child: _units.isEmpty ? _buildEmpty() : _buildUnitsList(),
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _isLoading
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton(
                  heroTag: 'fab_add_unit',
                  onPressed: _addUnit,
                  backgroundColor: AppTheme.teacherPrimary,
                  tooltip: 'Add Unit',
                  child: const Icon(Icons.add, color: Colors.white),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'fab_save',
                  onPressed: _isSaving ? null : _saveSyllabus,
                  backgroundColor:
                      _isSaving ? Colors.grey : Colors.green.shade600,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_rounded, color: Colors.white),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Syllabus',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
    );
  }

  // ------------------------------------------------------------------ Header
  Widget _buildHeader() {
    final totalTopics = _units.fold(0, (s, u) => s + u.topics.length);
    final doneTopics =
        _units.fold(0, (s, u) => s + _completedTopics(u));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppTheme.teacherPrimary.withOpacity(0.35),
          AppTheme.teacherSecondary.withOpacity(0.25),
        ]),
        border: Border(
            bottom:
                BorderSide(color: AppTheme.teacherPrimary.withOpacity(0.3))),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Edit Syllabus',
                    style: TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5)),
                Text(
                  widget.subjectName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (totalTopics > 0)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.greenAccent.withOpacity(0.4)),
              ),
              child: Text(
                '$doneTopics / $totalTopics done',
                style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.teacherPrimary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppTheme.teacherPrimary.withOpacity(0.5)),
            ),
            child: Text(
              '${_units.length} Unit${_units.length == 1 ? '' : 's'}',
              style: const TextStyle(
                  color: AppTheme.teacherPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ Empty
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_outlined,
              size: 80, color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 16),
          const Text('No syllabus yet',
              style: TextStyle(
                  color: Colors.white54,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Tap ＋ to add your first unit',
              style: TextStyle(color: Colors.white30, fontSize: 13)),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Units list
  Widget _buildUnitsList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      itemCount: _units.length,
      itemBuilder: (_, ui) => _buildUnitCard(ui),
    );
  }

  // ------------------------------------------------------------ Unit card
  Widget _buildUnitCard(int ui) {
    final unit = _units[ui];
    final done = _completedTopics(unit);
    final total = unit.topics.length;
    final progress = total > 0 ? done / total : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.teacherPrimary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Unit header bar ───
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                AppTheme.teacherPrimary.withOpacity(0.2),
                AppTheme.teacherSecondary.withOpacity(0.1),
              ]),
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.teacherPrimary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('UNIT',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('unit_num_$ui\_${unit.unitNumber}'),
                        initialValue: unit.unitNumber,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Unit 1',
                          hintStyle:
                              TextStyle(color: Colors.white38, fontSize: 13),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (v) => unit.unitNumber = v,
                      ),
                    ),
                    if (total > 0)
                      Text('$done/$total',
                          style: TextStyle(
                              color: done == total
                                  ? Colors.greenAccent
                                  : Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _deleteUnit(ui),
                      child: const Icon(Icons.delete_outline,
                          color: Colors.redAccent, size: 20),
                    ),
                  ],
                ),
                // Unit name field
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('unit_name_$ui\_${unit.unitName}'),
                  initialValue: unit.unitName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Unit Name...',
                    hintStyle: const TextStyle(color: Colors.white30),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.06),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  onChanged: (v) => unit.unitName = v,
                ),
                // Progress bar
                if (total > 0) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation(
                          done == total
                              ? Colors.greenAccent
                              : AppTheme.teacherPrimary),
                      minHeight: 4,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ─── Topics ───
          if (unit.topics.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Text('TOPICS',
                  style: TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2)),
            ),
            ...List.generate(unit.topics.length,
                (ti) => _buildTopicCard(ui, ti)),
          ],

          // ─── Add Topic btn ───
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: OutlinedButton.icon(
              onPressed: () => _addTopic(ui),
              icon: const Icon(Icons.add, size: 15,
                  color: AppTheme.teacherPrimary),
              label: const Text('Add Topic',
                  style: TextStyle(
                      color: AppTheme.teacherPrimary, fontSize: 12)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                    color: AppTheme.teacherPrimary.withOpacity(0.5)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- Topic card
  Widget _buildTopicCard(int ui, int ti) {
    final topic = _units[ui].topics[ti];
    final doneSubTopics = _completedSubTopics(topic);
    final totalSubTopics = topic.subTopics.length;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 3, 12, 3),
      decoration: BoxDecoration(
        color: topic.completed
            ? Colors.green.withOpacity(0.08)
            : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: topic.completed
                ? Colors.greenAccent.withOpacity(0.3)
                : Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Topic row
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Checkbox
                Transform.scale(
                  scale: 0.9,
                  child: Checkbox(
                    value: topic.completed,
                    onChanged: (_) => _toggleTopic(ui, ti),
                    activeColor: Colors.greenAccent.shade700,
                    checkColor: Colors.white,
                    side: BorderSide(
                        color: topic.completed
                            ? Colors.greenAccent
                            : Colors.white38,
                        width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('topic_${ui}_${ti}_${topic.name}'),
                    initialValue: topic.name,
                    style: TextStyle(
                      color: topic.completed
                          ? Colors.greenAccent.shade200
                          : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      decoration: topic.completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: Colors.greenAccent.shade400,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Topic name',
                      hintStyle:
                          TextStyle(color: Colors.white30, fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (v) => topic.name = v,
                  ),
                ),
                if (totalSubTopics > 0)
                  Text('$doneSubTopics/$totalSubTopics',
                      style: TextStyle(
                          color: doneSubTopics == totalSubTopics
                              ? Colors.greenAccent
                              : Colors.white38,
                          fontSize: 10)),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _deleteTopic(ui, ti),
                  child: const Icon(Icons.close,
                      color: Colors.white30, size: 16),
                ),
              ],
            ),
          ),

          // Sub-topics
          if (topic.subTopics.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Column(
                children: List.generate(topic.subTopics.length,
                    (si) => _buildSubTopicRow(ui, ti, si)),
              ),
            ),

          // Add sub-topic link
          Padding(
            padding: const EdgeInsets.fromLTRB(50, 2, 8, 8),
            child: GestureDetector(
              onTap: () => _addSubTopic(ui, ti),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 11, color: Colors.white30),
                  SizedBox(width: 4),
                  Text('Add sub-topic',
                      style:
                          TextStyle(color: Colors.white30, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------- SubTopic row
  Widget _buildSubTopicRow(int ui, int ti, int si) {
    final sub = _units[ui].topics[ti].subTopics[si];
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Transform.scale(
            scale: 0.8,
            child: Checkbox(
              value: sub.completed,
              onChanged: (_) => _toggleSubTopic(ui, ti, si),
              activeColor: Colors.teal.shade400,
              checkColor: Colors.white,
              side: BorderSide(
                  color: sub.completed ? Colors.tealAccent : Colors.white24,
                  width: 1.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3)),
            ),
          ),
          Expanded(
            child: TextFormField(
              key: ValueKey('sub_${ui}_${ti}_${si}_${sub.name}'),
              initialValue: sub.name,
              style: TextStyle(
                color: sub.completed ? Colors.tealAccent.shade100 : Colors.white70,
                fontSize: 12,
                decoration: sub.completed
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationColor: Colors.tealAccent,
              ),
              decoration: const InputDecoration(
                hintText: 'Sub-topic...',
                hintStyle:
                    TextStyle(color: Colors.white24, fontSize: 11),
                border: InputBorder.none,
                isDense: true,
              ),
              onChanged: (v) => sub.name = v,
            ),
          ),
          GestureDetector(
            onTap: () => _deleteSubTopic(ui, ti, si),
            child: const Icon(Icons.close, color: Colors.white24, size: 13),
          ),
        ],
      ),
    );
  }
}
