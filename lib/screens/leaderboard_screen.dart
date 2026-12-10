import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Ranking by best full-simulation score (computed on the server).
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  Future<List<Map<String, dynamic>>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final state = AppScope.read(context);
    final c = state.client;
    if (c == null) return const [];
    final rows = await c.rpc('get_leaderboard', params: {'p_limit': 100}) as List;
    return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _future = _load());
          await _future;
        },
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            final header = Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('leaderboard'), style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(t('leaderboard_hint'), style: const TextStyle(color: AppColors.textDim)),
              ]),
            );
            if (snap.connectionState != ConnectionState.done) return ListView(children: [header, const SizedBox(height: 80), const LoadingView()]);
            if (snap.hasError) {
              return ListView(children: [header, ErrorView(error: snap.error!, onRetry: () => setState(() => _future = _load()))]);
            }
            final rows = snap.data ?? const [];
            if (rows.isEmpty) return ListView(children: [header, EmptyView(message: t('leaderboard_empty'), icon: Icons.emoji_events_outlined)]);
            return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              header,
              const SizedBox(height: 8),
              for (final r in rows) _RankTile(row: r),
            ]);
          },
        ),
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({required this.row});
  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final rank = (row['rank'] as num).toInt();
    final me = row['is_me'] == true;
    final medal = switch (rank) {
      1 => AppColors.gold,
      2 => const Color(0xFFC9D3E6),
      3 => const Color(0xFFE3A06B),
      _ => null,
    };
    final name = (row['full_name'] as String?)?.trim().isNotEmpty == true ? row['full_name'] as String : row['username'] as String;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: GlassCard(
        borderColor: me ? AppColors.cyan : null,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          SizedBox(
            width: 40,
            child: medal != null
                ? Icon(Icons.emoji_events, color: medal, size: 28)
                : Text('#$rank', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDim)),
          ),
          CircleAvatar(backgroundColor: AppColors.purple, child: Text(name.characters.first.toUpperCase())),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(me ? '$name (${t('you')})' : name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(t('n_simulations', {'n': row['tests']}), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
            ]),
          ),
          Text('${row['best_score']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.cyan)),
        ]),
      ),
    );
  }
}
