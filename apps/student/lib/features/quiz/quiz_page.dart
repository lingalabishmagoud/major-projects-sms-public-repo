import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  STUDENT QUIZ LIST PAGE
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
  List<String> _attemptedIds = [];
  bool _isLoading = true;
  String? _myProfileId;
  String? _myName;
  String? _myClassId;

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
      try {
        final pRes = await _db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('user_id', user.$id), Query.limit(1)],
        );
        if (pRes.documents.isNotEmpty) {
          _myProfileId = pRes.documents.first.$id;
          _myName = pRes.documents.first.data['full_name'] ?? 'Student';
          _myClassId = pRes.documents.first.data['class_id'];
        }
      } catch (_) {}
      if (_myClassId == null) {
        try {
          final sRes = await _db.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.studentsCollection,
            queries: [Query.equal('user_id', user.$id), Query.limit(1)],
          );
          if (sRes.documents.isNotEmpty) _myClassId = sRes.documents.first.data['class_id'];
        } catch (_) {}
      }
    } catch (_) {}
    await _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    if (_myClassId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizzesCollection,
        queries: [
          Query.equal('class_id', _myClassId!),
          Query.equal('is_published', true),
          Query.orderDesc(r'$createdAt'),
          Query.limit(100),
        ],
      );
      final quizzes = res.documents.map((d) => {
        'id': d.$id,
        'title': d.data['title'] ?? '',
        'subject_name': d.data['subject_name'] ?? '',
        'teacher_name': d.data['teacher_name'] ?? '',
        'time_limit_minutes': d.data['time_limit_minutes'] ?? 10,
        'total_marks': d.data['total_marks'] ?? 0,
      }).toList();

      if (_myProfileId != null) {
        final attRes = await _db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.quizAttemptsCollection,
          queries: [Query.equal('student_id', _myProfileId!), Query.limit(200)],
        );
        _attemptedIds = attRes.documents.map((d) => d.data['quiz_id']?.toString() ?? '').toList();
      }

      if (mounted) setState(() { _quizzes = quizzes; _isLoading = false; });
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
                          color: Colors.pink.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.quiz_outlined, color: Colors.pinkAccent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ASSESSMENTS', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 2)),
                          Text('MY QUIZZES', style: AppTheme.titleLarge.copyWith(fontSize: 18)),
                        ],
                      ),
                      const Spacer(),
                      SpringButton(onTap: _loadQuizzes, child: const Icon(Icons.refresh, color: Colors.white54)),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                      : _quizzes.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.quiz_outlined, color: Colors.white24, size: 64),
                              const SizedBox(height: 16),
                              Text('No quizzes available', style: AppTheme.bodyMedium.copyWith(color: Colors.white38)),
                              const SizedBox(height: 8),
                              Text('Your teacher hasn\'t published any quizzes yet', style: AppTheme.labelSmall.copyWith(color: Colors.white24)),
                            ]))
                          : RefreshIndicator(
                              onRefresh: _loadQuizzes,
                              color: AppTheme.neonCyan,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            itemCount: _quizzes.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 14),
                            itemBuilder: (context, i) {
                              final q = _quizzes[i];
                              final attempted = _attemptedIds.contains(q['id']);
                              return SpringButton(
                                onTap: attempted
                                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => QuizLeaderboardPage(quizId: q['id'], quizTitle: q['title'], myProfileId: _myProfileId ?? '')))
                                    : () {
                                        Navigator.push(context, MaterialPageRoute(builder: (_) => QuizAttemptPage(
                                          quizId: q['id'],
                                          quizTitle: q['title'],
                                          timeLimitMinutes: q['time_limit_minutes'],
                                          myProfileId: _myProfileId ?? '',
                                          myName: _myName ?? 'Student',
                                        ))).then((_) => _loadQuizzes());
                                      },
                                child: GlassContainer(
                                  padding: const EdgeInsets.all(18),
                                  borderRadius: BorderRadius.circular(24),
                                  child: Row(children: [
                                    Container(
                                      width: 56, height: 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: attempted
                                            ? const LinearGradient(colors: [Colors.grey, Colors.blueGrey])
                                            : const LinearGradient(colors: [Color(0xFF00F5D4), Color(0xFF7B2FBE)]),
                                      ),
                                      child: Center(child: Icon(attempted ? Icons.check_circle : Icons.play_arrow, color: Colors.white, size: 28)),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text(q['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                        const SizedBox(height: 4),
                                        if ((q['subject_name'] as String).isNotEmpty)
                                          Text(q['subject_name'], style: TextStyle(color: AppTheme.neonCyan.withOpacity(0.8), fontSize: 12)),
                                        const SizedBox(height: 4),
                                        Row(children: [
                                          const Icon(Icons.timer, color: Colors.white38, size: 13),
                                          const SizedBox(width: 3),
                                          Text('${q['time_limit_minutes']} min', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                          const SizedBox(width: 12),
                                          const Icon(Icons.star, color: Colors.orangeAccent, size: 13),
                                          const SizedBox(width: 3),
                                          Text('${q['total_marks']} marks', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                        ]),
                                      ]),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: attempted ? Colors.green.withOpacity(0.2) : AppTheme.neonCyan.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: attempted ? Colors.greenAccent.withOpacity(0.5) : AppTheme.neonCyan.withOpacity(0.4)),
                                      ),
                                      child: Text(
                                        attempted ? 'Done ✓' : 'Start',
                                        style: TextStyle(color: attempted ? Colors.greenAccent : AppTheme.neonCyan, fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ]),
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
//  QUIZ ATTEMPT PAGE
// ─────────────────────────────────────────────────────────────────────────────
class QuizAttemptPage extends StatefulWidget {
  final String quizId;
  final String quizTitle;
  final int timeLimitMinutes;
  final String myProfileId;
  final String myName;
  const QuizAttemptPage({super.key, required this.quizId, required this.quizTitle, required this.timeLimitMinutes, required this.myProfileId, required this.myName});
  @override
  State<QuizAttemptPage> createState() => _QuizAttemptPageState();
}

class _QuizAttemptPageState extends State<QuizAttemptPage> {
  late Databases _db;
  List<Map<String, dynamic>> _questions = [];
  final Map<String, String> _answers = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  late int _secondsLeft;
  Timer? _timer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _secondsLeft = widget.timeLimitMinutes * 60;
    _loadQuestions();
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        _submitQuiz(autoSubmit: true);
      }
    });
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
      }).toList();
      if (mounted) { setState(() { _questions = qs; _isLoading = false; }); _startTimer(); }
    } catch (_) { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _submitQuiz({bool autoSubmit = false}) async {
    if (_isSubmitting) return;
    if (!autoSubmit) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          title: const Text('Submit Quiz?', style: TextStyle(color: Colors.white)),
          content: Text('Answered ${_answers.length}/${_questions.length}. Submit?', style: const TextStyle(color: Colors.white70)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan, foregroundColor: Colors.black), onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _isSubmitting = true);
    _timer?.cancel();
    int score = 0, total = 0;
    for (final q in _questions) {
      final marks = q['marks'] as int;
      total += marks;
      if (_answers[q['id']] == q['correct_option']) score += marks;
    }
    try {
      await _db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizAttemptsCollection,
        documentId: ID.unique(),
        data: {
          'quiz_id': widget.quizId,
          'student_id': widget.myProfileId,
          'student_name': widget.myName,
          'score': score,
          'total_marks': total,
          'answers_json': jsonEncode(_answers),
          'completed_at': DateTime.now().toUtc().toIso8601String(),
        },
      );
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => QuizResultPage(
        questions: _questions, answers: _answers, score: score, total: total,
        quizId: widget.quizId, quizTitle: widget.quizTitle, myProfileId: widget.myProfileId,
      )));
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  String get _timerText {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return Scaffold(backgroundColor: AppTheme.backgroundDark, body: const Stack(children: [GradientBackground(child: SizedBox.expand()), Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))]));
    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: Stack(children: [
          const GradientBackground(child: SizedBox.expand()),
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('No questions found', style: TextStyle(color: Colors.white38)),
            const SizedBox(height: 16),
            SpringButton(
              onTap: () => Navigator.pop(context),
              child: GlassContainer(
                padding: const EdgeInsets.all(14),
                borderRadius: BorderRadius.circular(14),
                child: const Text('Go Back', style: TextStyle(color: AppTheme.neonCyan)),
              ),
            ),
          ])),
        ]),
      );
    }

    final q = _questions[_currentIndex];
    final timeIsLow = _secondsLeft <= 60;
    final options = <MapEntry<String, String>>[];
    if ((q['option_a'] as String).isNotEmpty) options.add(MapEntry('a', q['option_a']));
    if ((q['option_b'] as String).isNotEmpty) options.add(MapEntry('b', q['option_b']));
    if (q['option_c'] != null && (q['option_c'] as String).isNotEmpty) options.add(MapEntry('c', q['option_c']));
    if (q['option_d'] != null && (q['option_d'] as String).isNotEmpty) options.add(MapEntry('d', q['option_d']));

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            GlassContainer(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), borderRadius: BorderRadius.circular(12), child: Text('${_currentIndex+1}/${_questions.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            const Spacer(),
            Flexible(child: Text(widget.quizTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: timeIsLow ? Colors.red.withOpacity(0.2) : AppTheme.neonCyan.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: timeIsLow ? Colors.redAccent : AppTheme.neonCyan, width: 1.5)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.timer, color: timeIsLow ? Colors.redAccent : AppTheme.neonCyan, size: 14),
                const SizedBox(width: 4),
                Text(_timerText, style: TextStyle(color: timeIsLow ? Colors.redAccent : AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 15)),
              ]),
            ),
          ])),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: LinearProgressIndicator(value: (_currentIndex+1)/_questions.length, backgroundColor: Colors.white10, valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.neonCyan))),
          const SizedBox(height: 16),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GlassContainer(padding: const EdgeInsets.all(20), borderRadius: BorderRadius.circular(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Question ${_currentIndex+1}', style: TextStyle(color: AppTheme.neonCyan.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text(q['question_text'], style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600, height: 1.4)),
            ])),
            const SizedBox(height: 16),
            ...options.map((opt) {
              final selected = _answers[q['id']] == opt.key;
              return GestureDetector(
                onTap: () => setState(() => _answers[q['id']] = opt.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: selected ? AppTheme.neonCyan.withOpacity(0.15) : Colors.white10, borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? AppTheme.neonCyan : Colors.white12, width: selected ? 2 : 1)),
                  child: Row(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 28, height: 28,
                      decoration: BoxDecoration(color: selected ? AppTheme.neonCyan : Colors.transparent, shape: BoxShape.circle, border: Border.all(color: selected ? AppTheme.neonCyan : Colors.white38, width: 2)),
                      child: selected ? const Icon(Icons.check, color: Colors.black, size: 16) : Center(child: Text(opt.key.toUpperCase(), style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(opt.value, style: TextStyle(color: selected ? Colors.white : Colors.white70, fontSize: 15))),
                  ]),
                ),
              );
            }),
          ]))),
          Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            if (_currentIndex > 0) ...[
              Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => _currentIndex--), style: OutlinedButton.styleFrom(foregroundColor: Colors.white54, side: const BorderSide(color: Colors.white24), padding: const EdgeInsets.symmetric(vertical: 14)), icon: const Icon(Icons.arrow_back_ios, size: 14), label: const Text('Prev'))),
              const SizedBox(width: 12),
            ],
            Expanded(child: _currentIndex < _questions.length - 1
                ? ElevatedButton.icon(onPressed: () => setState(() => _currentIndex++), style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)), icon: const Text('Next'), label: const Icon(Icons.arrow_forward_ios, size: 14))
                : ElevatedButton(onPressed: _isSubmitting ? null : () => _submitQuiz(), style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)), child: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Submit Quiz ✓', style: TextStyle(fontWeight: FontWeight.bold)))),
          ])),
        ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  QUIZ RESULT PAGE
// ─────────────────────────────────────────────────────────────────────────────
class QuizResultPage extends StatelessWidget {
  final List<Map<String, dynamic>> questions;
  final Map<String, String> answers;
  final int score;
  final int total;
  final String quizId;
  final String quizTitle;
  final String myProfileId;

  const QuizResultPage({super.key, required this.questions, required this.answers, required this.score, required this.total, required this.quizId, required this.quizTitle, required this.myProfileId});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (score / total);
    final grade = pct >= 0.9 ? 'A+' : pct >= 0.8 ? 'A' : pct >= 0.7 ? 'B' : pct >= 0.6 ? 'C' : pct >= 0.5 ? 'D' : 'F';
    final gradeColor = pct >= 0.7 ? Colors.greenAccent : pct >= 0.5 ? Colors.orangeAccent : Colors.redAccent;

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.all(20), child: GlassContainer(padding: const EdgeInsets.all(24), borderRadius: BorderRadius.circular(28), child: Column(children: [
            Text(quizTitle, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Column(children: [Text(grade, style: TextStyle(color: gradeColor, fontSize: 56, fontWeight: FontWeight.w900)), Text('GRADE', style: TextStyle(color: gradeColor.withOpacity(0.6), fontSize: 12, letterSpacing: 2))]),
              const SizedBox(width: 40),
              Column(children: [Text('$score/$total', style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)), const Text('SCORE', style: TextStyle(color: Colors.white38, fontSize: 12, letterSpacing: 2))]),
            ]),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: pct, backgroundColor: Colors.white10, valueColor: AlwaysStoppedAnimation<Color>(gradeColor), minHeight: 8, borderRadius: BorderRadius.circular(4)),
            const SizedBox(height: 8),
            Text('${(pct * 100).round()}% correct', style: TextStyle(color: gradeColor, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              SpringButton(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QuizLeaderboardPage(quizId: quizId, quizTitle: quizTitle, myProfileId: myProfileId))), child: GlassContainer(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), borderRadius: BorderRadius.circular(14), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.leaderboard, color: AppTheme.neonCyan, size: 18), SizedBox(width: 6), Text('Leaderboard', style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold))]))),
              SpringButton(onTap: () => Navigator.of(context).popUntil((r) => r.isFirst), child: GlassContainer(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), borderRadius: BorderRadius.circular(14), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.home, color: Colors.white54, size: 18), SizedBox(width: 6), Text('Home', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold))]))),
            ]),
          ]))),
          Padding(padding: const EdgeInsets.only(left: 24, bottom: 12), child: Align(alignment: Alignment.centerLeft, child: Text('REVIEW ANSWERS', style: AppTheme.labelSmall.copyWith(color: Colors.white54, letterSpacing: 1)))),
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: questions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final q = questions[i];
              final myAns = answers[q['id']];
              final correct = q['correct_option'];
              final isCorrect = myAns == correct;
              final optMap = {'a': q['option_a'], 'b': q['option_b']};
              if (q['option_c'] != null) optMap['c'] = q['option_c'];
              if (q['option_d'] != null) optMap['d'] = q['option_d'];
              return GlassContainer(padding: const EdgeInsets.all(14), borderRadius: BorderRadius.circular(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(isCorrect ? Icons.check_circle : Icons.cancel, color: isCorrect ? Colors.greenAccent : Colors.redAccent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Q${i+1}. ${q['question_text']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))),
                ]),
                const SizedBox(height: 8),
                if (!isCorrect) Row(children: [const Text('Your answer: ', style: TextStyle(color: Colors.white38, fontSize: 12)), Text(myAns == null ? 'Not answered' : '${myAns.toUpperCase()}. ${optMap[myAns] ?? '—'}', style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold))]),
                Row(children: [const Text('Correct: ', style: TextStyle(color: Colors.white38, fontSize: 12)), Text('${correct.toUpperCase()}. ${optMap[correct] ?? '—'}', style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold))]),
              ]));
            },
          )),
        ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  LEADERBOARD PAGE
// ─────────────────────────────────────────────────────────────────────────────
class QuizLeaderboardPage extends StatefulWidget {
  final String quizId;
  final String quizTitle;
  final String myProfileId;
  const QuizLeaderboardPage({super.key, required this.quizId, required this.quizTitle, required this.myProfileId});
  @override
  State<QuizLeaderboardPage> createState() => _QuizLeaderboardPageState();
}

class _QuizLeaderboardPageState extends State<QuizLeaderboardPage> {
  late Databases _db;
  List<Map<String, dynamic>> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    _db = Databases(client);
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.quizAttemptsCollection,
        queries: [Query.equal('quiz_id', widget.quizId), Query.orderDesc('score'), Query.limit(100)],
      );
      final entries = res.documents.map((d) => {
        'student_name': d.data['student_name'] ?? 'Student',
        'student_id': d.data['student_id'],
        'score': d.data['score'] ?? 0,
        'total_marks': d.data['total_marks'] ?? 0,
      }).toList();
      if (mounted) setState(() { _entries = entries; _isLoading = false; });
    } catch (e) { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Stack(children: [
        const GradientBackground(child: SizedBox.expand()),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🏆 LEADERBOARD', style: AppTheme.labelSmall.copyWith(color: Colors.amber, letterSpacing: 2)),
              Text(widget.quizTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
          ])),
          Expanded(child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.amber))
              : _entries.isEmpty
                  ? const Center(child: Text('No attempts yet', style: TextStyle(color: Colors.white38)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final e = _entries[i];
                        final isMe = e['student_id'] == widget.myProfileId;
                        final rank = i + 1;
                        final pct = e['total_marks'] == 0 ? 0.0 : (e['score'] / e['total_marks']);
                        final medal = rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : '#$rank';
                        return GlassContainer(
                          padding: const EdgeInsets.all(14),
                          borderRadius: BorderRadius.circular(16),
                          child: Row(children: [
                            SizedBox(width: 40, child: Text(medal, style: TextStyle(fontSize: rank <= 3 ? 24 : 16, color: Colors.white54))),
                            const SizedBox(width: 10),
                            CircleAvatar(radius: 20, backgroundColor: isMe ? AppTheme.neonCyan.withOpacity(0.3) : Colors.white10, child: Text(e['student_name'].toString().isNotEmpty ? e['student_name'][0].toUpperCase() : '?', style: TextStyle(color: isMe ? AppTheme.neonCyan : Colors.white54, fontWeight: FontWeight.bold))),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Text(e['student_name'], style: TextStyle(color: isMe ? AppTheme.neonCyan : Colors.white, fontWeight: isMe ? FontWeight.bold : FontWeight.normal, fontSize: 14)),
                                if (isMe) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.2), borderRadius: BorderRadius.circular(6)), child: const Text('YOU', style: TextStyle(color: AppTheme.neonCyan, fontSize: 9, fontWeight: FontWeight.bold)))],
                              ]),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(value: pct, backgroundColor: Colors.white10, valueColor: AlwaysStoppedAnimation<Color>(rank == 1 ? Colors.amber : rank == 2 ? Colors.grey.shade300 : rank == 3 ? Colors.orange.shade300 : Colors.white38), minHeight: 4, borderRadius: BorderRadius.circular(2)),
                            ])),
                            const SizedBox(width: 10),
                            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text('${e['score']}/${e['total_marks']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                              Text('${(pct * 100).round()}%', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                            ]),
                          ]),
                        );
                      }),
          ),
        ])),
      ]),
    );
  }
}
