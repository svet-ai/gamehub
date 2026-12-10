import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Horizontally scrollable data table in a glass card.
class AdminTable extends StatelessWidget {
  const AdminTable({super.key, required this.columns, required this.rows, this.onTap});
  final List<String> columns;
  final List<List<String>> rows;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: false,
          headingTextStyle: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w700),
          dataRowMinHeight: 44,
          dataRowMaxHeight: 60,
          columns: [for (final c in columns) DataColumn(label: Text(c))],
          rows: [
            for (var i = 0; i < rows.length; i++)
              DataRow(
                onSelectChanged: onTap == null ? null : (_) => onTap!(i),
                cells: [
                  for (final cell in rows[i])
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: Text(cell, overflow: TextOverflow.ellipsis, maxLines: 2),
                    )),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Search box + date range filter used by admin tables.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.search,
    required this.onSearch,
    required this.range,
    required this.onRange,
    this.extra = const [],
  });
  final TextEditingController search;
  final VoidCallback onSearch;
  final DateTimeRange? range;
  final ValueChanged<DateTimeRange?> onRange;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
        width: 260,
        child: TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(Icons.search),
            hintText: t('search'),
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: onSearch),
          ),
        ),
      ),
      ActionChip(
        avatar: const Icon(Icons.date_range, size: 18),
        label: Text(range == null ? t('all_dates') : '${t.date(range!.start)} – ${t.date(range!.end)}'),
        onPressed: () async {
          final now = DateTime.now();
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2024),
            lastDate: now.add(const Duration(days: 1)),
            initialDateRange: range,
          );
          if (picked != null) onRange(picked);
        },
      ),
      if (range != null) IconButton(onPressed: () => onRange(null), icon: const Icon(Icons.clear), tooltip: t('clear')),
      ...extra,
    ]);
  }
}

/// Adds one day to an inclusive end date so it can be used as an exclusive upper bound.
DateTime? endExclusive(DateTimeRange? r) => r == null ? null : DateTime(r.end.year, r.end.month, r.end.day + 1);

String fmtTs(Tr t, Object? v) {
  if (v == null) return '—';
  final d = DateTime.tryParse(v.toString());
  return d == null ? '—' : t.dateTime(d.toLocal());
}

String fmtSecs(Object? v) => v == null ? '—' : formatDuration((v as num).toInt());
