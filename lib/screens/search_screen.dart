import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

/// Search and filter the question bank available on the device.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  String? _subjectId;
  Difficulty? _difficulty;
  Future<List<Question>>? _results;
  Timer? _debounce;

  @override
  void dispose() {
    _query.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _run() {
    final state = AppScope.read(context);
    setState(() {
      _results = state.content.search(_query.text, state.lang, subjectId: _subjectId, difficulty: _difficulty);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: t('search'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _query,
            autofocus: true,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search_hint')),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350), _run);
            },
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            DropdownButton<String?>(
              value: _subjectId,
              hint: Text(t('all_subjects')),
              underline: const SizedBox.shrink(),
              dropdownColor: AppColors.navy2,
              items: [
                DropdownMenuItem(value: null, child: Text(t('all_subjects'))),
                for (final s in state.content.subjects) DropdownMenuItem(value: s.id, child: Text(s.title(state.lang))),
              ],
              onChanged: (v) {
                _subjectId = v;
                _run();
              },
            ),
            const SizedBox(width: 12),
            for (final d in Difficulty.values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(t.difficulty(d)),
                  selected: _difficulty == d,
                  onSelected: (v) {
                    _difficulty = v ? d : null;
                    _run();
                  },
                ),
              ),
          ]),
        ),
        Expanded(
          child: _results == null
              ? EmptyView(message: t('search_hint'), icon: Icons.manage_search)
              : FutureBuilder<List<Question>>(
                  future: _results,
                  builder: (context, snap) {
                    if (!snap.hasData) return const LoadingView();
                    final list = snap.data!;
                    if (list.isEmpty) return EmptyView(message: t('nothing_found'));
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: list.length + 1,
                      itemBuilder: (context, i) => i == 0
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(t('found_n', {'n': list.length}), style: const TextStyle(color: AppColors.textDim)),
                            )
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: QuestionReviewCard(question: list[i - 1]),
                            ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
