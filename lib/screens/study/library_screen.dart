import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../lessons_screen.dart';
import 'formulas_screen.dart';
import 'mind_maps_screen.dart';
import 'notes_screen.dart';

/// Offline e-library: every lesson bundled with the app, searchable, with favourites and
/// "read" marks, plus links to the formula collection and mind maps.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  String? _subject;
  bool _favOnly = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final study = state.study;
    final favs = study?.favorites ?? const <String>{};
    final read = study?.readItems ?? const <String>{};
    final q = _query.trim().toLowerCase();
    final all = state.content.allLessons(state.lang);
    final lessons = all
        .where((l) => _subject == null || l.subjectId == _subject)
        .where((l) => !_favOnly || favs.contains('lesson:${l.id}'))
        .where((l) => q.isEmpty || l.title.toLowerCase().contains(q) || l.body.toLowerCase().contains(q))
        .toList();
    final readCount = all.where((l) => read.contains('lesson:${l.id}')).length;
    return AppPage(
      title: t('e_library'),
      actions: [
        IconButton(
          tooltip: t('favorites'),
          onPressed: () => setState(() => _favOnly = !_favOnly),
          icon: Icon(_favOnly ? Icons.star : Icons.star_border, color: _favOnly ? AppColors.gold : null),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FormulasScreen())),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.functions, color: AppColors.blue),
                      const SizedBox(width: 8),
                      Expanded(child: Text(t('formulas'))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MindMapsScreen())),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.account_tree_outlined, color: AppColors.violet),
                      const SizedBox(width: 8),
                      Expanded(child: Text(t('mind_maps'))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            t('library_read', {'n': readCount, 'total': all.length}),
            style: const TextStyle(color: AppColors.textDim),
          ),
          const SizedBox(height: 6),
          GlowProgress(value: all.isEmpty ? 0 : readCount / all.length, height: 6),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search'), isDense: true),
          ),
          const SizedBox(height: 10),
          SubjectFilter(value: _subject, onChanged: (v) => setState(() => _subject = v)),
          const SizedBox(height: 10),
          if (lessons.isEmpty) EmptyView(message: t('nothing_found')),
          for (final l in lessons)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  leading: Icon(
                    read.contains('lesson:${l.id}') ? Icons.check_circle : Icons.menu_book_outlined,
                    color: read.contains('lesson:${l.id}') ? AppColors.success : AppColors.cyan,
                  ),
                  title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    state.content.subject(l.subjectId)?.title(state.lang) ?? '',
                    style: const TextStyle(color: AppColors.textDim),
                  ),
                  trailing: IconButton(
                    onPressed: () async {
                      await study?.toggleFavorite('lesson:${l.id}');
                      setState(() {});
                    },
                    icon: Icon(favs.contains('lesson:${l.id}') ? Icons.star : Icons.star_border, color: AppColors.gold),
                  ),
                  onTap: () async {
                    await study?.markRead('lesson:${l.id}');
                    if (!context.mounted) return;
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonDetailScreen(lesson: l)));
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
