import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Formula collection (mathematics, physics, chemistry, mathematical literacy, informatics):
/// search, filter by subject, favourites.
class FormulasScreen extends StatefulWidget {
  const FormulasScreen({super.key});

  @override
  State<FormulasScreen> createState() => _FormulasScreenState();
}

class _FormulasScreenState extends State<FormulasScreen> {
  String _query = '';
  String? _subject;
  bool _favOnly = false;
  Future<List<Map<String, dynamic>>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.read(context).content.formulas();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final favs = state.study?.favorites ?? const <String>{};
    return AppPage(
      title: t('formulas'),
      actions: [
        IconButton(
          tooltip: t('favorites'),
          onPressed: () => setState(() => _favOnly = !_favOnly),
          icon: Icon(_favOnly ? Icons.star : Icons.star_border, color: _favOnly ? AppColors.gold : null),
        ),
      ],
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final q = _query.trim().toLowerCase();
          final usedSubjects = {for (final f in snap.data!) f['subject_id']};
          final items = snap.data!
              .where((f) => _subject == null || f['subject_id'] == _subject)
              .where((f) => !_favOnly || favs.contains('formula:${f['id']}'))
              .where(
                (f) =>
                    q.isEmpty ||
                    pickLang(f['title'] as Map<String, dynamic>, state.lang).toLowerCase().contains(q) ||
                    (f['formula'] as String).toLowerCase().contains(q),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search'), isDense: true),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(t('all')),
                    selected: _subject == null,
                    onSelected: (_) => setState(() => _subject = null),
                  ),
                  for (final s in state.content.subjects.where((s) => usedSubjects.contains(s.id)))
                    ChoiceChip(
                      label: Text(s.title(state.lang)),
                      selected: _subject == s.id,
                      onSelected: (_) => setState(() => _subject = s.id),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (items.isEmpty) EmptyView(message: t('nothing_found')),
              for (final f in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                pickLang(f['title'] as Map<String, dynamic>, state.lang),
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                await state.study?.toggleFavorite('formula:${f['id']}');
                                setState(() {});
                              },
                              icon: Icon(
                                favs.contains('formula:${f['id']}') ? Icons.star : Icons.star_border,
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          f['formula'] as String,
                          style: const TextStyle(
                            fontSize: 17,
                            color: AppColors.cyan,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                        if (f['where'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            pickLang(f['where'] as Map<String, dynamic>, state.lang),
                            style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          state.content.subject(f['subject_id'] as String)?.title(state.lang) ?? '',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
