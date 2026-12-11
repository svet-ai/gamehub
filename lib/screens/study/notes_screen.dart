import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Personal notes: free notes, optionally linked to a subject or a question. Saved on the device.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _query = '';
  String? _subject;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final q = _query.trim().toLowerCase();
    final notes = (state.study?.notes ?? const <Map<String, dynamic>>[])
        .where((n) => _subject == null || n['subject_id'] == _subject)
        .where((n) => q.isEmpty || '${n['title']} ${n['body']}'.toLowerCase().contains(q))
        .toList();
    return AppPage(
      title: t('notes'),
      floating: FloatingActionButton.extended(
        backgroundColor: AppColors.purple,
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => NoteEditorScreen(subjectId: _subject))),
        icon: const Icon(Icons.add),
        label: Text(t('note_new')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search'), isDense: true),
          ),
          const SizedBox(height: 10),
          SubjectFilter(value: _subject, onChanged: (v) => setState(() => _subject = v)),
          const SizedBox(height: 10),
          if (notes.isEmpty) EmptyView(message: t('notes_empty'), icon: Icons.sticky_note_2_outlined),
          for (final n in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NoteEditorScreen(note: n))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (n['title'] as String).isEmpty ? t('note_untitled') : n['title'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n['body'] as String,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textDim),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (n['subject_id'] != null)
                          Text(
                            state.content.subject(n['subject_id'] as String)?.title(state.lang) ?? '',
                            style: const TextStyle(color: AppColors.cyan, fontSize: 12),
                          ),
                        if (n['question_id'] != null) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.quiz_outlined, size: 14, color: AppColors.textDim),
                        ],
                        const Spacer(),
                        Text(
                          t.dateTime(DateTime.parse(n['updated_at'] as String).toLocal()),
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note, this.subjectId, this.questionId, this.initialTitle});
  final Map<String, dynamic>? note;
  final String? subjectId;
  final String? questionId;
  final String? initialTitle;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late Map<String, dynamic>? _note = widget.note;
  late final TextEditingController _title;
  late final TextEditingController _body;
  String? _subject;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    if (_note == null && widget.questionId != null) _note = state.study?.noteForQuestion(widget.questionId!);
    _title = TextEditingController(text: _note?['title'] as String? ?? widget.initialTitle ?? '');
    _body = TextEditingController(text: _note?['body'] as String? ?? '');
    _subject = _note?['subject_id'] as String? ?? widget.subjectId;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = AppScope.read(context);
    if (_title.text.trim().isEmpty && _body.text.trim().isEmpty) return;
    await state.study?.saveNote(
      id: _note?['id'] as String?,
      title: _title.text,
      body: _body.text,
      subjectId: _subject,
      questionId: _note?['question_id'] as String? ?? widget.questionId,
    );
    state.refresh();
    if (mounted) {
      showSnack(context, context.tr('saved'));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: _note == null ? t('note_new') : t('note_edit'),
      actions: [
        if (_note != null)
          IconButton(
            tooltip: t('delete'),
            onPressed: () async {
              if (!await confirm(context, t('note_delete_confirm'), confirmLabel: t('delete'), danger: true)) return;
              await state.study?.deleteNote(_note!['id'] as String);
              state.refresh();
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
          ),
        IconButton(tooltip: t('save'), onPressed: _save, icon: const Icon(Icons.check)),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: t('note_title')),
            maxLines: 2,
            minLines: 1,
          ),
          const SizedBox(height: 12),
          SubjectFilter(
            value: _subject,
            onChanged: (v) => setState(() => _subject = v),
            allLabel: t('note_no_subject'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            decoration: InputDecoration(labelText: t('note_body'), alignLabelWithHint: true),
            minLines: 10,
            maxLines: 30,
          ),
          const SizedBox(height: 16),
          GradientButton(label: t('save'), icon: Icons.save_outlined, onPressed: _save),
        ],
      ),
    );
  }
}

/// Horizontal subject chips with an "all" chip (null).
class SubjectFilter extends StatelessWidget {
  const SubjectFilter({super.key, required this.value, required this.onChanged, this.allLabel});
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? allLabel;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(allLabel ?? context.tr('all')),
              selected: value == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final s in state.content.subjects)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                avatar: Icon(iconByName(s.icon), size: 16, color: Color(s.color)),
                label: Text(s.title(state.lang)),
                selected: value == s.id,
                onSelected: (_) => onChanged(s.id),
              ),
            ),
        ],
      ),
    );
  }
}
