import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// A node of a mind map.
class MindNode {
  MindNode(this.id, this.text, {this.mine = false});
  final String id;
  final String text;
  final bool mine;
  final List<MindNode> children = [];
}

/// Builds a subject's mind map: subject → topics → key facts from the bundled lessons, plus the
/// student's own nodes attached anywhere in the tree.
MindNode buildMindMap(Subject subject, List<Lesson> lessons, List<Map<String, dynamic>> mine, String lang) {
  final root = MindNode('root', subject.title(lang));
  final byId = <String, MindNode>{'root': root};
  for (final topic in subject.topics) {
    final tn = MindNode('topic:${topic.id}', topic.title(lang));
    root.children.add(tn);
    byId[tn.id] = tn;
  }
  for (final l in lessons) {
    final parent = byId['topic:${l.topicId}'] ?? root;
    final ln = MindNode('lesson:${l.id}', l.title);
    parent.children.add(ln);
    byId[ln.id] = ln;
    var i = 0;
    for (final line in l.body.split('\n')) {
      final text = line.replaceFirst(RegExp(r'^\s*[•\-–*]\s*'), '').trim();
      if (text.isEmpty) continue;
      final fact = MindNode('fact:${l.id}:${i++}', text);
      ln.children.add(fact);
      byId[fact.id] = fact;
    }
  }
  // Own nodes may point at other own nodes, so attach until nothing changes.
  final pending = [...mine];
  var progress = true;
  while (pending.isNotEmpty && progress) {
    progress = false;
    for (final n in [...pending]) {
      final parent = byId[n['parent']];
      if (parent == null) continue;
      final node = MindNode(n['id'] as String, n['text'] as String, mine: true);
      parent.children.add(node);
      byId[node.id] = node;
      pending.remove(n);
      progress = true;
    }
  }
  return root;
}

class MindMapsScreen extends StatelessWidget {
  const MindMapsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: t('mind_maps'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(t('mind_maps_hint'), style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 12),
          for (final s in state.content.subjects)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  leading: SubjectBadge(icon: s.icon, color: s.color, size: 34),
                  title: Text(s.title(state.lang)),
                  subtitle: Text(
                    t('mind_map_topics', {'n': s.topics.length}),
                    style: const TextStyle(color: AppColors.textDim),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MindMapScreen(subject: s))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MindMapScreen extends StatefulWidget {
  const MindMapScreen({super.key, required this.subject});
  final Subject subject;

  @override
  State<MindMapScreen> createState() => _MindMapScreenState();
}

class _MindMapScreenState extends State<MindMapScreen> {
  final Set<String> _open = {'root'};

  Future<void> _add(String parentId) async {
    final t = context.tr;
    final state = AppScope.read(context);
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('mind_add_node')),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 200,
          decoration: InputDecoration(labelText: t('mind_node_text')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
        ],
      ),
    );
    final text = c.text.trim();
    c.dispose();
    if (ok != true || text.isEmpty) return;
    await state.study?.addMindNode(widget.subject.id, parentId, text);
    setState(() => _open.add(parentId));
  }

  Widget _node(MindNode n, int depth, Color color) {
    final open = _open.contains(n.id);
    final hasChildren = n.children.isNotEmpty;
    final state = AppScope.read(context);
    final palette = [color, AppColors.cyan, AppColors.violet, AppColors.gold, AppColors.success];
    final c = n.mine ? AppColors.warning : palette[depth % palette.length];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: hasChildren ? () => setState(() => open ? _open.remove(n.id) : _open.add(n.id)) : null,
          onLongPress: () => _add(n.id),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: depth == 0 ? 12 : 8),
            decoration: BoxDecoration(
              color: c.withValues(alpha: depth == 0 ? 0.3 : 0.12),
              borderRadius: BorderRadius.circular(depth == 0 ? 18 : 12),
              border: Border.all(color: c.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                if (hasChildren)
                  Icon(open ? Icons.remove_circle_outline : Icons.add_circle_outline, size: 18, color: c),
                if (hasChildren) const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    n.text,
                    style: TextStyle(
                      fontWeight: depth <= 1 ? FontWeight.w800 : FontWeight.w500,
                      fontSize: depth == 0 ? 17 : 14,
                    ),
                  ),
                ),
                if (n.mine)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () async {
                      await state.study?.deleteMindNode(n.id);
                      setState(() {});
                    },
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: context.tr('mind_add_node'),
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => _add(n.id),
                ),
              ],
            ),
          ),
        ),
        if (open && hasChildren)
          Container(
            margin: const EdgeInsets.only(left: 14),
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.withValues(alpha: 0.5), width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final ch in n.children) _node(ch, depth + 1, color)],
            ),
          ),
      ],
    );
  }

  void _expandAll(MindNode n) {
    _open.add(n.id);
    for (final c in n.children) {
      _expandAll(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final s = widget.subject;
    final root = buildMindMap(
      s,
      state.content.lessons(s.id, state.lang),
      state.study?.mindNodes(s.id) ?? const [],
      state.lang,
    );
    return AppPage(
      title: s.title(state.lang),
      actions: [
        IconButton(
          tooltip: t('expand_all'),
          onPressed: () => setState(() => _expandAll(root)),
          icon: const Icon(Icons.unfold_more),
        ),
        IconButton(
          tooltip: t('collapse_all'),
          onPressed: () => setState(
            () => _open
              ..clear()
              ..add('root'),
          ),
          icon: const Icon(Icons.unfold_less),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _node(root, 0, Color(s.color)),
          const SizedBox(height: 10),
          Text(t('mind_map_legend'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        ],
      ),
    );
  }
}
