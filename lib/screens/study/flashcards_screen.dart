import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/exam_engine.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'notes_screen.dart';

/// One flashcard: from the question bank (question → correct answer and explanation) or made by
/// the student.
class Flashcard {
  const Flashcard(this.id, this.subjectId, this.front, this.back, {this.custom = false});
  final String id;
  final String subjectId;
  final String front;
  final String back;
  final bool custom;
}

List<Flashcard> flashcardsFrom(List<Question> questions, List<Map<String, dynamic>> custom, String subjectId) => [
  for (final q in questions)
    if (q.kind == QuestionKind.single)
      Flashcard(
        'q:${ExamEngine.rotationKey(q)}',
        q.subjectId,
        q.text,
        '${q.correct.map((c) => q.options[c]).join('; ')}\n\n${q.explanation}',
      ),
  for (final c in custom)
    if (c['subject_id'] == subjectId)
      Flashcard(c['id'] as String, subjectId, c['front'] as String, c['back'] as String, custom: true),
];

/// Flashcards with spaced repetition (Leitner boxes 1–5): known cards come back after 1, 2, 4,
/// 8 and 16 days; unknown cards return to box 1.
class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  String? _subjectId;
  Future<List<Flashcard>>? _cards;

  void _select(String? id) {
    final state = AppScope.read(context);
    setState(() {
      _subjectId = id;
      _cards = id == null
          ? null
          : state.content
                .questions(id, state.lang)
                .then((qs) => flashcardsFrom(qs, state.study?.customCards ?? const [], id));
    });
  }

  Future<void> _addCustom() async {
    final t = context.tr;
    final state = AppScope.read(context);
    final front = TextEditingController();
    final back = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('card_new')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: front,
              decoration: InputDecoration(labelText: t('card_front')),
              maxLines: 3,
              minLines: 1,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: back,
              decoration: InputDecoration(labelText: t('card_back')),
              maxLines: 5,
              minLines: 1,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
        ],
      ),
    );
    final f = front.text.trim(), b = back.text.trim();
    front.dispose();
    back.dispose();
    if (ok != true || f.isEmpty || b.isEmpty || _subjectId == null) return;
    await state.study?.addCustomCard(_subjectId!, f, b);
    _select(_subjectId);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final study = state.study;
    return AppPage(
      title: t('flashcards'),
      floating: _subjectId == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.purple,
              onPressed: _addCustom,
              icon: const Icon(Icons.add),
              label: Text(t('card_new')),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          Text(t('flashcards_hint'), style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 10),
          SubjectFilter(value: _subjectId, onChanged: _select, allLabel: '—'),
          const SizedBox(height: 12),
          if (_cards != null)
            FutureBuilder<List<Flashcard>>(
              future: _cards,
              builder: (context, snap) {
                if (!snap.hasData) return const LoadingView();
                final cards = snap.data!;
                final now = DateTime.now();
                final due = cards.where((c) => study?.isDue(c.id, now) ?? true).toList();
                final boxes = List.filled(6, 0);
                for (final c in cards) {
                  boxes[study?.boxOf(c.id) ?? 0]++;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (var b = 0; b <= 5; b++)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        '${boxes[b]}',
                                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                      ),
                                      Text(
                                        b == 0 ? t('card_new_short') : t('box_n', {'n': b}),
                                        style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(t('cards_due', {'n': due.length}), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: t('cards_review'),
                      icon: Icons.style,
                      onPressed: due.isEmpty
                          ? null
                          : () async {
                              final session = [...due]..shuffle(Random());
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => FlashcardSessionScreen(cards: session.take(20).toList()),
                                ),
                              );
                              if (mounted) setState(() {});
                            },
                    ),
                    if (cards.any((c) => c.custom)) ...[
                      SectionHeader(t('cards_mine')),
                      for (final c in cards.where((c) => c.custom))
                        GlassCard(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: ListTile(
                            title: Text(c.front),
                            subtitle: Text(c.back, maxLines: 2, overflow: TextOverflow.ellipsis),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await study?.deleteCustomCard(c.id);
                                _select(_subjectId);
                              },
                            ),
                          ),
                        ),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class FlashcardSessionScreen extends StatefulWidget {
  const FlashcardSessionScreen({super.key, required this.cards});
  final List<Flashcard> cards;

  @override
  State<FlashcardSessionScreen> createState() => _FlashcardSessionScreenState();
}

class _FlashcardSessionScreenState extends State<FlashcardSessionScreen> {
  int _i = 0;
  bool _flipped = false;
  int _known = 0;

  Future<void> _answer(bool known) async {
    await AppScope.read(context).study?.reviewCard(widget.cards[_i].id, known);
    setState(() {
      if (known) _known++;
      _i++;
      _flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    if (_i >= widget.cards.length) {
      return AppPage(
        title: t('flashcards'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.celebration_outlined, size: 64, color: AppColors.gold),
              const SizedBox(height: 10),
              Text(
                t('cards_done', {'k': _known, 'n': widget.cards.length}),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: t('done'),
                icon: Icons.check,
                expand: false,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      );
    }
    final c = widget.cards[_i];
    return AppPage(
      title: '${t('flashcards')} · ${_i + 1}/${widget.cards.length}',
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _flipped = !_flipped),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                  child: GlassCard(
                    key: ValueKey(_flipped),
                    borderColor: _flipped ? AppColors.success : AppColors.violet,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Text(
                          _flipped ? c.back : c.front,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: _flipped ? 16 : 19, fontWeight: FontWeight.w600, height: 1.4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (!_flipped)
              GradientButton(
                label: t('card_show_answer'),
                icon: Icons.flip,
                onPressed: () => setState(() => _flipped = true),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      onPressed: () => _answer(false),
                      icon: const Icon(Icons.replay),
                      label: Text(t('card_again')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                      onPressed: () => _answer(true),
                      icon: const Icon(Icons.check),
                      label: Text(t('card_known')),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
