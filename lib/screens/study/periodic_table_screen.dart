import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Subtle colour per element category.
const Map<String, Color> elementCategoryColors = {
  'alkali': Color(0xFFFF8A80),
  'alkaline_earth': Color(0xFFFFB74D),
  'transition': Color(0xFF64B5F6),
  'post_transition': Color(0xFF81C784),
  'metalloid': Color(0xFF4DB6AC),
  'nonmetal': Color(0xFFFFF176),
  'halogen': Color(0xFFBA68C8),
  'noble_gas': Color(0xFF9FA8DA),
  'lanthanide': Color(0xFFF48FB1),
  'actinide': Color(0xFFCE93D8),
  'unknown': Color(0xFFB0BEC5),
};

/// Interactive periodic table of all 118 elements: tap an element for details, search by name,
/// symbol or atomic number, filter by category. Works offline from assets/study/elements.json.
class PeriodicTableScreen extends StatefulWidget {
  const PeriodicTableScreen({super.key});

  @override
  State<PeriodicTableScreen> createState() => _PeriodicTableScreenState();
}

class _PeriodicTableScreenState extends State<PeriodicTableScreen> {
  Future<List<ChemElement>>? _future;
  String _query = '';
  String? _category;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.read(context).content.elements();
  }

  bool _visible(ChemElement e) => (_category == null || e.category == _category) && e.matches(_query);

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: t('periodic_table'),
      body: FutureBuilder<List<ChemElement>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(error: snap.error!);
          if (!snap.hasData) return const LoadingView();
          final all = snap.data!;
          final filtering = _query.trim().isNotEmpty || _category != null;
          final matches = all.where(_visible).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              TextField(
                key: const ValueKey('element_search'),
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t('element_search_hint'),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(t('all')),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final c in elementCategoryColors.keys)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: ValueKey('cat_$c'),
                          avatar: CircleAvatar(radius: 6, backgroundColor: elementCategoryColors[c]),
                          label: Text(t('cat_$c')),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = _category == c ? null : c),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  // 18 columns: fit the width on tablets, scroll sideways on narrow phones.
                  final cell = (c.maxWidth / 18).clamp(42.0, 64.0);
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _Grid(
                      elements: all,
                      cell: cell,
                      visible: _visible,
                      onTap: (e) => showElementInfo(context, e),
                    ),
                  );
                },
              ),
              if (filtering) ...[
                SectionHeader(t('elements_found', {'n': matches.length})),
                if (matches.isEmpty) Text(t('nothing_found'), style: const TextStyle(color: AppColors.textDim)),
                for (final e in matches.take(40))
                  ListTile(
                    key: ValueKey('element_row_${e.z}'),
                    contentPadding: EdgeInsets.zero,
                    leading: _Tile(element: e, size: 44, dim: false),
                    title: Text(e.title(state.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${t('cat_${e.category}')} · ${e.mass}',
                      style: const TextStyle(color: AppColors.textDim),
                    ),
                    onTap: () => showElementInfo(context, e),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.elements, required this.cell, required this.visible, required this.onTap});
  final List<ChemElement> elements;
  final double cell;
  final bool Function(ChemElement) visible;
  final void Function(ChemElement) onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final byPos = <(int, int), ChemElement>{};
    final fRows = <int, List<ChemElement>>{6: [], 7: []};
    for (final e in elements) {
      if (e.isFBlock) {
        fRows[e.period]!.add(e);
      } else {
        byPos[(e.period, e.group!)] = e;
      }
    }
    Widget slot(Widget? child) => SizedBox(width: cell, height: cell * 1.15, child: child);
    Widget placeholder(String label) => Padding(
      padding: const EdgeInsets.all(1.5),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: cell * 0.2, color: AppColors.textDim),
        ),
      ),
    );
    Widget tile(ChemElement e) => _Tile(element: e, size: cell, dim: !visible(e), onTap: () => onTap(e));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(width: cell * 0.5),
            for (var g = 1; g <= 18; g++)
              SizedBox(
                width: cell,
                child: Text(
                  '$g',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: AppColors.textDim),
                ),
              ),
          ],
        ),
        for (var p = 1; p <= 7; p++)
          Row(
            children: [
              SizedBox(
                width: cell * 0.5,
                child: Text('$p', style: const TextStyle(fontSize: 10, color: AppColors.textDim)),
              ),
              for (var g = 1; g <= 18; g++)
                slot(
                  byPos[(p, g)] != null
                      ? tile(byPos[(p, g)]!)
                      : (g == 3 && p >= 6)
                      ? placeholder(p == 6 ? '57–71' : '89–103')
                      : null,
                ),
            ],
          ),
        const SizedBox(height: 8),
        for (final p in [6, 7])
          Row(
            children: [
              SizedBox(
                width: cell * 2.5,
                child: Text(
                  t(p == 6 ? 'cat_lanthanide' : 'cat_actinide'),
                  style: const TextStyle(fontSize: 10, color: AppColors.textDim),
                ),
              ),
              for (final e in fRows[p]!) slot(tile(e)),
            ],
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.element, required this.size, required this.dim, this.onTap});
  final ChemElement element;
  final double size;
  final bool dim;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = elementCategoryColors[element.category] ?? AppColors.violet;
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Opacity(
        opacity: dim ? 0.18 : 1,
        child: Material(
          color: color.withValues(alpha: 0.16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: color.withValues(alpha: 0.55)),
          ),
          child: InkWell(
            key: ValueKey('element_${element.z}'),
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size * 1.15,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${element.z}',
                    style: TextStyle(fontSize: size * 0.2, color: AppColors.textDim, height: 1),
                  ),
                  Text(
                    element.symbol,
                    style: TextStyle(fontSize: size * 0.38, fontWeight: FontWeight.w800, color: color, height: 1.15),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      element.title(AppScope.of(context).lang),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: TextStyle(fontSize: size * 0.15, color: AppColors.text, height: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact panel with everything about one element.
Future<void> showElementInfo(BuildContext context, ChemElement e) {
  final t = context.tr;
  final lang = AppScope.read(context).lang;
  final color = elementCategoryColors[e.category] ?? AppColors.violet;
  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(label, style: const TextStyle(color: AppColors.textDim)),
        ),
        Expanded(
          child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.navy2,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      maxChildSize: 0.92,
      builder: (ctx, controller) => ListView(
        key: const ValueKey('element_info'),
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Container(
                width: 72,
                height: 80,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${e.z}', style: const TextStyle(color: AppColors.textDim)),
                    Text(
                      e.symbol,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title(lang), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    Text(t('cat_${e.category}'), style: TextStyle(color: color)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                row(t('element_names'), 'ҚАЗ: ${e.name['kk']}\nРУС: ${e.name['ru']}\nENG: ${e.name['en']}'),
                row(t('element_symbol'), e.symbol),
                row(t('atomic_number'), '${e.z}'),
                row(t('atomic_mass'), e.massNumberOnly ? '[${e.mass}] ${t('mass_number_note')}' : e.mass),
                row(t('element_group'), e.group?.toString() ?? t('f_block')),
                row(t('element_period'), '${e.period}'),
                row(t('element_category'), t('cat_${e.category}')),
                row(t('electron_config'), e.configPredicted ? '${e.config} (${t('predicted')})' : e.config),
              ],
            ),
          ),
          SectionHeader(t('element_uses')),
          Text(pickLang(e.uses, lang), style: const TextStyle(height: 1.4)),
          SectionHeader(t('element_about')),
          Text(pickLang(e.description, lang), style: const TextStyle(height: 1.4)),
        ],
      ),
    ),
  );
}
