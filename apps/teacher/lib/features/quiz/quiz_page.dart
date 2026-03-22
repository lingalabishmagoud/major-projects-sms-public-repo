import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TEACHER QUIZ LIST PAGE
// ─────────────────────────────────────────────────────────────────────────────
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late Databases _db;
  late Account _account;
  List<Map<String, dynamic>> _quizzes = [];
  bool _isLoading = true;
  String? _myProfileId;
  String? _myName;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _account = Account(client);
    _init();
  }

  Future<void> _init() async {
    try {
      final user = await _account.get();
      final pRes = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', user.$id), Query.limit(1)],
      );
      if (pRes.documents.isNotEmpty) {
        _myProfileId = pRes.documents.first.$id;
        _myName = pRes.documents.first.data['full_name'] ?? 'Teacher';
      }
    } catch (_) {}
    await _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    if (_myProfileId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizzesCollection,
        queries: [
          Query.equal('teacher_id', _myProfileId!),
          Query.orderDesc(r'$createdAt'),
          Query.limit(100),
        ],
      );
      final quizzes = res.documents.map((d) => {
        'id': d.$id,
        'title': d.data['title'] ?? '',
        'class_id': d.data['class_id'],
        'subject_name': d.data['subject_name'] ?? '',
        'time_limit_minutes': d.data['time_limit_minutes'] ?? 10,
        'is_published': d.data['is_published'] ?? false,
        'total_marks': d.data['total_marks'] ?? 0,
        'teacher_id': d.data['teacher_id'],
      }).toList();
      if (mounted) setState(() { _quizzes = quizzes; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _togglePublish(Map<String, dynamic> quiz) async {
    final newVal = !(quiz['is_published'] as bool);
    try {
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizzesCollection,
        documentId: quiz['id'],
        data: {'is_published': newVal},
      );
      _loadQuizzes();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(newVal ? '✅ Quiz published!' : '📁 Quiz unpublished'), backgroundColor: newVal ? Colors.green : Colors.orange),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteQuiz(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text('Delete Quiz?', style: TextStyle(color: Colors.white)),
        content: const Text('This will delete the quiz and all its questions.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _db.deleteDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.quizzesCollection,
          documentId: id,
        );
        _loadQuizzes();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => CreateQuizPage(
            teacherId: _myProfileId ?? '',
            teacherName: _myName ?? 'Teacher',
          ))).then((_) => _loadQuizzes());
        },
        backgroundColor: AppTheme.teacherSecondary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Quiz', style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 24, 16),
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
                      Text('MY QUIZZES', style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 2)),
                      const Spacer(),
                      SpringButton(onTap: _loadQuizzes, child: const Icon(Icons.refresh, color: Colors.white54)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 20),
                  child: Align(alignment: Alignment.centerLeft, child: Text('QUIZ MANAGER', style: AppTheme.displayLarge.copyWith(fontSize: 28))),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
                      : _quizzes.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.quiz_outlined, color: Colors.white24, size: 64),
                              const SizedBox(height: 16),
                              Text('No quizzes yet', style: AppTheme.bodyMedium.copyWith(color: Colors.white38)),
                              const SizedBox(height: 8),
                              Text('Tap + to create your first quiz!', style: AppTheme.labelSmall.copyWith(color: Colors.white24)),
                            ]))
                          : RefreshIndicator(
                              onRefresh: _loadQuizzes,
                              color: AppTheme.teacherSecondary,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                                itemCount: _quizzes.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final q = _quizzes[index];
                                  final isPublished = q['is_published'] as bool;
                                  return GlassContainer(
                                    padding: const EdgeInsets.all(16),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          Expanded(child: Text(q['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isPublished ? Colors.green.withOpacity(0.2) : Colors.white10,
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: isPublished ? Colors.green.withOpacity(0.5) : Colors.white24),
                                            ),
                                            child: Text(isPublished ? '● LIVE' : '○ DRAFT', style: TextStyle(color: isPublished ? Colors.greenAccent : Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        ]),
                                        const SizedBox(height: 8),
                                        Row(children: [
                                          if (q['subject_name'].isNotEmpty) ...[
                                            const Icon(Icons.book, color: Colors.white38, size: 14),
                                            const SizedBox(width: 4),
                                            Text(q['subject_name'], style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                            const SizedBox(width: 14),
                                          ],
                                          const Icon(Icons.timer, color: Colors.white38, size: 14),
                                          const SizedBox(width: 4),
                                          Text('${q['time_limit_minutes']} min', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                          const SizedBox(width: 14),
                                          const Icon(Icons.star, color: Colors.orangeAccent, size: 14),
                                          const SizedBox(width: 4),
                                          Text('${q['total_marks']} marks', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                        ]),
                                        const SizedBox(height: 12),
                                        Row(children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () {
                                                Navigator.push(context, MaterialPageRoute(builder: (_) => QuizQuestionsPage(quizId: q['id'], quizTitle: q['title']))).then((_) => _loadQuizzes());
                                              },
                                              style: OutlinedButton.styleFrom(foregroundColor: AppTheme.teacherSecondary, side: BorderSide(color: AppTheme.teacherSecondary.withOpacity(0.5))),
                                              icon: const Icon(Icons.edit, size: 16),
                                              label: const Text('Questions'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () => _togglePublish(q),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: isPublished ? Colors.orange.withOpacity(0.8) : Colors.green.withOpacity(0.8),
                                                foregroundColor: Colors.white,
                                              ),
                                              icon: Icon(isPublished ? Icons.unpublished : Icons.publish, size: 16),
                                              label: Text(isPublished ? 'Unpublish' : 'Publish'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            onPressed: () => _deleteQuiz(q['id']),
                                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                          ),
                                        ]),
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

// ─────────────────────────────────────────────────────────────────────────────
//  CREATE QUIZ PAGE
// ─────────────────────────────────────────────────────────────────────────────
class CreateQuizPage extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  const CreateQuizPage({super.key, required this.teacherId, required this.teacherName});

  @override
  State<CreateQuizPage> createState() => _CreateQuizPageState();
}

class _CreateQuizPageState extends State<CreateQuizPage> {
  late Databases _db;
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  int _timeLimit = 10;
  String? _selectedClassId;
  String? _selectedClassSubjectId;
  String _selectedSubjectName = '';
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(100)],
      );
      setState(() => _classes = res.documents.map((d) => {'id': d.$id, 'name': d.data['name'] ?? ''}).toList());
    } catch (_) {}
  }

  Future<void> _loadSubjects(String classId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('class_id', classId), Query.equal('teacher_id', widget.teacherId), Query.limit(50)],
      );
      setState(() {
        _subjects = res.documents.map((d) => {
          'id': d.$id,
          'subject_id': d.data['subject_id'],
          'subject_name': d.data['subject_name'] ?? '',
        }).toList();
        _selectedSubjectName = '';
        _selectedClassSubjectId = null;
      });
    } catch (_) {}
  }

  Future<void> _createQuiz() async {
    if (!_formKey.currentState!.validate() || _selectedClassId == null) return;
    setState(() => _isSaving = true);
    try {
      final doc = await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizzesCollection,
        documentId: ID.unique(),
        data: {
          'title': _titleCtrl.text.trim(),
          'class_id': _selectedClassId!,
          'subject_name': _selectedSubjectName,
          'teacher_id': widget.teacherId,
          'teacher_name': widget.teacherName,
          'time_limit_minutes': _timeLimit,
          'is_published': false,
          'total_marks': 0,
        },
      );
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => QuizQuestionsPage(quizId: doc.$id, quizTitle: _titleCtrl.text.trim())));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                    const SizedBox(width: 16),
                    Text('CREATE QUIZ', style: AppTheme.titleLarge),
                  ]),
                  const SizedBox(height: 32),
                  // Title
                  GlassContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    borderRadius: BorderRadius.circular(16),
                    child: TextFormField(
                      controller: _titleCtrl,
                      style: const TextStyle(color: Colors.white),
                      validator: (v) => v?.trim().isEmpty == true ? 'Title required' : null,
                      decoration: const InputDecoration(
                        labelText: 'Quiz Title *',
                        labelStyle: TextStyle(color: Colors.white54),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.title, color: AppTheme.teacherSecondary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Class
                  GlassContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    borderRadius: BorderRadius.circular(16),
                    child: DropdownButtonFormField<String>(
                      value: _selectedClassId,
                      dropdownColor: AppTheme.backgroundDark,
                      style: const TextStyle(color: Colors.white),
                      hint: const Text('Select Class *', style: TextStyle(color: Colors.white38)),
                      validator: (v) => v == null ? 'Please select a class' : null,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.class_, color: AppTheme.teacherSecondary),
                      ),
                      items: _classes.map((c) => DropdownMenuItem<String>(value: c['id'], child: Text(c['name']))).toList(),
                      onChanged: (v) {
                        setState(() { _selectedClassId = v; _subjects = []; });
                        if (v != null) _loadSubjects(v);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Subject (optional)
                  if (_subjects.isNotEmpty)
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      borderRadius: BorderRadius.circular(16),
                      child: DropdownButtonFormField<String>(
                        value: _selectedSubjectName.isEmpty ? null : _selectedSubjectName,
                        dropdownColor: AppTheme.backgroundDark,
                        style: const TextStyle(color: Colors.white),
                        hint: const Text('Select Subject (optional)', style: TextStyle(color: Colors.white38)),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          prefixIcon: Icon(Icons.book, color: AppTheme.teacherSecondary),
                        ),
                        items: _subjects.map((s) => DropdownMenuItem<String>(value: s['subject_name'], child: Text(s['subject_name']))).toList(),
                        onChanged: (v) => setState(() => _selectedSubjectName = v ?? ''),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Time Limit
                  GlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.timer, color: AppTheme.teacherSecondary, size: 20),
                        const SizedBox(width: 10),
                        Text('Time Limit: $_timeLimit minutes', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ]),
                      Slider(
                        value: _timeLimit.toDouble(),
                        min: 5, max: 120, divisions: 23,
                        activeColor: AppTheme.teacherSecondary,
                        inactiveColor: Colors.white24,
                        label: '$_timeLimit min',
                        onChanged: (v) => setState(() => _timeLimit = v.round()),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _createQuiz,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.teacherSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.arrow_forward, color: Colors.white),
                      label: const Text('Next: Add Questions', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  QUIZ QUESTIONS PAGE
// ─────────────────────────────────────────────────────────────────────────────
class QuizQuestionsPage extends StatefulWidget {
  final String quizId;
  final String quizTitle;
  const QuizQuestionsPage({super.key, required this.quizId, required this.quizTitle});

  @override
  State<QuizQuestionsPage> createState() => _QuizQuestionsPageState();
}

class _QuizQuestionsPageState extends State<QuizQuestionsPage> {
  late Databases _db;
  List<Map<String, dynamic>> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizQuestionsCollection,
        queries: [Query.equal('quiz_id', widget.quizId), Query.orderAsc('order_index'), Query.limit(100)],
      );
      final qs = res.documents.map((d) => {
        'id': d.$id,
        'question_text': d.data['question_text'] ?? '',
        'option_a': d.data['option_a'] ?? '',
        'option_b': d.data['option_b'] ?? '',
        'option_c': d.data['option_c'],
        'option_d': d.data['option_d'],
        'correct_option': d.data['correct_option'] ?? 'a',
        'marks': d.data['marks'] ?? 1,
        'order_index': d.data['order_index'] ?? 1,
      }).toList();

      // Update total_marks
      final total = qs.fold<int>(0, (sum, q) => sum + (q['marks'] as int));
      await _db.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizzesCollection,
        documentId: widget.quizId,
        data: {'total_marks': total},
      );

      if (mounted) setState(() { _questions = qs; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddEditQuestionDialog({Map<String, dynamic>? existing}) async {
    final qCtrl = TextEditingController(text: existing?['question_text'] ?? '');
    final aCtrl = TextEditingController(text: existing?['option_a'] ?? '');
    final bCtrl = TextEditingController(text: existing?['option_b'] ?? '');
    final cCtrl = TextEditingController(text: existing?['option_c'] ?? '');
    final dCtrl = TextEditingController(text: existing?['option_d'] ?? '');
    String correct = existing?['correct_option'] ?? 'a';
    int marks = existing?['marks'] ?? 1;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(existing == null ? 'Add Question' : 'Edit Question', style: const TextStyle(color: Colors.white)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _buildField(qCtrl, 'Question Text *', Icons.help_outline, ctx),
                const SizedBox(height: 10),
                _buildOptionField(aCtrl, 'A', correct == 'a', () => setS(() => correct = 'a'), ctx),
                _buildOptionField(bCtrl, 'B', correct == 'b', () => setS(() => correct = 'b'), ctx),
                _buildOptionField(cCtrl, 'C (optional)', correct == 'c', () => setS(() => correct = 'c'), ctx),
                _buildOptionField(dCtrl, 'D (optional)', correct == 'd', () => setS(() => correct = 'd'), ctx),
                const SizedBox(height: 10),
                Row(children: [
                  const Text('Marks:', style: TextStyle(color: Colors.white70)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Slider(
                      value: marks.toDouble(), min: 1, max: 10, divisions: 9,
                      activeColor: AppTheme.teacherSecondary,
                      inactiveColor: Colors.white24,
                      label: '$marks',
                      onChanged: (v) => setS(() => marks = v.round()),
                    ),
                  ),
                  Text('$marks', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ]),
              ]),
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(onPressed: () => Navigator.pop(ctx, 'delete'), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teacherSecondary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (qCtrl.text.trim().isEmpty || aCtrl.text.trim().isEmpty || bCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, 'save');
              },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    if (result == 'delete' && existing != null) {
      try {
        await _db.deleteDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.quizQuestionsCollection, documentId: existing['id']);
        _loadQuestions();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
      return;
    }

    if (result == 'save') {
      try {
        final data = {
          'quiz_id': widget.quizId,
          'question_text': qCtrl.text.trim(),
          'option_a': aCtrl.text.trim(),
          'option_b': bCtrl.text.trim(),
          'correct_option': correct,
          'marks': marks,
          'order_index': existing?['order_index'] ?? (_questions.length + 1),
          if (cCtrl.text.trim().isNotEmpty) 'option_c': cCtrl.text.trim(),
          if (dCtrl.text.trim().isNotEmpty) 'option_d': dCtrl.text.trim(),
        };
        if (existing == null) {
          await _db.createDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.quizQuestionsCollection, documentId: ID.unique(), data: data);
        } else {
          await _db.updateDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.quizQuestionsCollection, documentId: existing['id'], data: data);
        }
        _loadQuestions();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white),
        maxLines: label.contains('Question') ? 3 : 1,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54),
          prefixIcon: Icon(icon, color: AppTheme.teacherSecondary, size: 18),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.teacherSecondary)),
        ),
      ),
    );
  }

  Widget _buildOptionField(TextEditingController ctrl, String label, bool isCorrect, VoidCallback onSelect, BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        GestureDetector(
          onTap: onSelect,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: isCorrect ? Colors.green.withOpacity(0.3) : Colors.transparent,
              border: Border.all(color: isCorrect ? Colors.greenAccent : Colors.white24, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: isCorrect ? const Icon(Icons.check, color: Colors.greenAccent, size: 16) : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Option $label',
              labelStyle: const TextStyle(color: Colors.white54),
              enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.teacherSecondary)),
              suffixText: isCorrect ? '✓ Correct' : '',
              suffixStyle: const TextStyle(color: Colors.greenAccent, fontSize: 11),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditQuestionDialog(),
        backgroundColor: AppTheme.teacherSecondary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Question', style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('QUESTIONS', style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 1)),
                      Text(widget.quizTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ])),
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      borderRadius: BorderRadius.circular(12),
                      child: Text('${_questions.length} Q', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary))
                      : _questions.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.help_outline, color: Colors.white24, size: 64),
                              const SizedBox(height: 16),
                              const Text('No questions yet', style: TextStyle(color: Colors.white38)),
                              const SizedBox(height: 8),
                              const Text('Tap + to add your first question', style: TextStyle(color: Colors.white24, fontSize: 13)),
                            ]))
                          : ReorderableListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                              itemCount: _questions.length,
                              onReorder: (oldIndex, newIndex) {
                                if (newIndex > oldIndex) newIndex--;
                                setState(() {
                                  final item = _questions.removeAt(oldIndex);
                                  _questions.insert(newIndex, item);
                                });
                                // Update order_index in backend
                                for (int i = 0; i < _questions.length; i++) {
                                  _db.updateDocument(
                                    databaseId: AppwriteConstants.databaseId,
                                    collectionId: AppwriteConstants.quizQuestionsCollection,
                                    documentId: _questions[i]['id'],
                                    data: {'order_index': i + 1},
                                  );
                                }
                              },
                              itemBuilder: (context, i) {
                                final q = _questions[i];
                                final options = ['a', 'b', 'c', 'd'];
                                final optLabels = ['A', 'B', 'C', 'D'];
                                final optValues = [q['option_a'], q['option_b'], q['option_c'], q['option_d']];
                                return GestureDetector(
                                  key: ValueKey(q['id']),
                                  onTap: () => _showAddEditQuestionDialog(existing: q),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: GlassContainer(
                                      padding: const EdgeInsets.all(16),
                                      borderRadius: BorderRadius.circular(20),
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Row(children: [
                                          Container(
                                            width: 28, height: 28,
                                            decoration: BoxDecoration(color: AppTheme.teacherSecondary.withOpacity(0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.teacherSecondary.withOpacity(0.5))),
                                            child: Center(child: Text('${i+1}', style: const TextStyle(color: AppTheme.teacherSecondary, fontWeight: FontWeight.bold, fontSize: 12))),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(child: Text(q['question_text'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                                          Text('${q['marks']} mk', style: const TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                        ]),
                                        const SizedBox(height: 10),
                                        ...List.generate(4, (idx) {
                                          final val = optValues[idx];
                                          if (val == null || val.toString().isEmpty) return const SizedBox.shrink();
                                          final isCorrect = options[idx] == q['correct_option'];
                                          return Container(
                                            margin: const EdgeInsets.only(bottom: 6),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: isCorrect ? Colors.green.withOpacity(0.15) : Colors.white10,
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: isCorrect ? Colors.greenAccent.withOpacity(0.5) : Colors.white10),
                                            ),
                                            child: Row(children: [
                                              Text('${optLabels[idx]}. ', style: TextStyle(color: isCorrect ? Colors.greenAccent : Colors.white54, fontWeight: FontWeight.bold, fontSize: 12)),
                                              Expanded(child: Text(val.toString(), style: TextStyle(color: isCorrect ? Colors.greenAccent : Colors.white70, fontSize: 13))),
                                              if (isCorrect) const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                                            ]),
                                          );
                                        }),
                                      ]),
                                    ),
                                  ),
                                );
                              },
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
