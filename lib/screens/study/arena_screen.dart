import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/exam_engine.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'notes_screen.dart';

/// Local exam arena: two students on one device answer the same questions in turns (the phone is
/// passed between them). Correct answers score 100 points plus up to 50 for speed.
class ArenaSetupScreen extends StatefulWidget {
  const ArenaSetupScreen({super.key});

  @override
  State<ArenaSetupScreen> createState() => _ArenaSetupScreenState();
}

class _ArenaSetupScreenState extends State<ArenaSetupScreen> {
  late final _p1 = TextEditingController(text: AppScope.read(context).profile?.displayName ?? '');
  final _p2 = TextEditingController();
  String? _subjectId;
  int _rounds = 5;

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final t = context.tr;
    final state = AppScope.read(context);
    final s = state.content.subject(_subjectId ?? '');
    if (s == null || _p1.text.trim().isEmpty || _p2.text.trim().isEmpty) {
      showSnack(context, t('arena_fill'), error: true);
      return;
    }
    final pool = await state.content.questions(s.id, state.lang);
    final qs = ExamEngine().pick(pool, count: _rounds, kind: QuestionKind.single);
    if (!mounted) return;
    if (qs.isEmpty) {
      showSnack(context, t('no_questions_filter'), error: true);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArenaMatchScreen(subject: s, questions: qs, players: [_p1.text.trim(), _p2.text.trim()]),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final history = (state.study?.arenaMatches ?? const []).reversed.take(10).toList();
    return AppPage(
      title: t('exam_arena'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(t('arena_hint'), style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _p1,
                  decoration: InputDecoration(labelText: t('arena_player', {'n': 1})),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              Expanded(
                child: TextField(
                  controller: _p2,
                  decoration: InputDecoration(labelText: t('arena_player', {'n': 2})),
                ),
              ),
            ],
          ),
          SectionHeader(t('choose_subject')),
          SubjectFilter(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v), allLabel: '—'),
          SectionHeader(t('arena_rounds')),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [5, 10, 15])
                ChoiceChip(label: Text('$n'), selected: _rounds == n, onSelected: (_) => setState(() => _rounds = n)),
            ],
          ),
          const SizedBox(height: 20),
          GradientButton(label: t('start'), icon: Icons.sports_esports, onPressed: _subjectId == null ? null : _start),
          if (history.isNotEmpty) ...[
            SectionHeader(t('arena_history')),
            for (final m in history)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${m['p1']}  ${m['s1']} : ${m['s2']}  ${m['p2']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        state.content.subject(m['subject_id'] as String? ?? '')?.title(state.lang) ?? '',
                        style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class ArenaMatchScreen extends StatefulWidget {
  const ArenaMatchScreen({super.key, required this.subject, required this.questions, required this.players});
  final Subject subject;
  final List<Question> questions;
  final List<String> players;

  @override
  State<ArenaMatchScreen> createState() => _ArenaMatchScreenState();
}

enum _Phase { handoff, answering, reveal, finished }

class _ArenaMatchScreenState extends State<ArenaMatchScreen> {
  int _q = 0;
  int _player = 0;
  _Phase _phase = _Phase.handoff;
  final _scores = [0, 0];
  final _picks = <int?>[null, null];
  final _gained = [0, 0];
  final _sw = Stopwatch();
  late List<int> _order = ExamEngine().shuffledOrder(widget.questions.first.options.length);

  Question get _question => widget.questions[_q];

  void _begin() {
    _sw
      ..reset()
      ..start();
    setState(() => _phase = _Phase.answering);
  }

  void _pick(int option) {
    _sw.stop();
    final correct = _question.correct.contains(option);
    final pts = StudyLogic.arenaPoints(correct, _sw.elapsedMilliseconds);
    _picks[_player] = option;
    _gained[_player] = pts;
    _scores[_player] += pts;
    setState(() {
      if (_player == 0) {
        _player = 1;
        _phase = _Phase.handoff;
      } else {
        _phase = _Phase.reveal;
      }
    });
  }

  Future<void> _nextQuestion() async {
    AppScope.read(context).markSeen(_question);
    if (_q + 1 >= widget.questions.length) {
      setState(() => _phase = _Phase.finished);
      final state = AppScope.read(context);
      await state.study?.saveArena({
        'p1': widget.players[0],
        'p2': widget.players[1],
        's1': _scores[0],
        's2': _scores[1],
        'subject_id': widget.subject.id,
        'rounds': widget.questions.length,
      });
      await state.flushHistory();
      return;
    }
    setState(() {
      _q++;
      _player = 0;
      _picks
        ..[0] = null
        ..[1] = null;
      _order = ExamEngine().shuffledOrder(_question.options.length);
      _phase = _Phase.handoff;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final names = widget.players;
    final scoreBar = GlassCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${names[0]}\n${_scores[0]}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Text('${_q + 1}/${widget.questions.length}', style: const TextStyle(color: AppColors.textDim)),
          Expanded(
            child: Text(
              '${names[1]}\n${_scores[1]}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    final Widget body = switch (_phase) {
      _Phase.handoff => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.phone_android, size: 64, color: AppColors.cyan),
          const SizedBox(height: 12),
          Text(
            t('arena_pass_to', {'p': names[_player]}),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(t('arena_other_look_away'), style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 20),
          GradientButton(label: t('arena_ready'), icon: Icons.play_arrow, expand: false, onPressed: _begin),
        ],
      ),
      _Phase.answering => ListView(
        children: [
          Text(
            names[_player],
            style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(_question.text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.4)),
          const SizedBox(height: 14),
          for (final o in _order)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                onTap: () => _pick(o),
                padding: const EdgeInsets.all(14),
                child: Text(_question.options[o]),
              ),
            ),
        ],
      ),
      _Phase.reveal => ListView(
        children: [
          Text(_question.text, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Text(
            '✓ ${_question.correct.map((c) => _question.options[c]).join(', ')}',
            style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (var p = 0; p < 2; p++)
            Text(
              '${names[p]}: ${_picks[p] == null ? '—' : _question.options[_picks[p]!]}  (+${_gained[p]})',
              style: TextStyle(color: _gained[p] > 0 ? AppColors.success : AppColors.danger),
            ),
          const SizedBox(height: 8),
          Text(_question.explanation, style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 16),
          GradientButton(label: t('next_question'), icon: Icons.arrow_forward, onPressed: _nextQuestion),
        ],
      ),
      _Phase.finished => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events, size: 72, color: AppColors.gold),
          const SizedBox(height: 10),
          Text(
            _scores[0] == _scores[1]
                ? t('arena_draw')
                : t('arena_winner', {'p': _scores[0] > _scores[1] ? names[0] : names[1]}),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: t('done'),
            icon: Icons.check,
            expand: false,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    };
    return AppPage(
      title: t('exam_arena'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          children: [
            scoreBar,
            const SizedBox(height: 14),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
