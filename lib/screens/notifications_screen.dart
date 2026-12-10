import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = AppScope.read(context);
      await state.loadNotifications();
      await state.markNotificationsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final items = state.notifications;
    return AppPage(
      title: t('notifications'),
      body: RefreshIndicator(
        onRefresh: state.loadNotifications,
        child: items.isEmpty
            ? ListView(children: [const SizedBox(height: 120), EmptyView(message: t('no_notifications'), icon: Icons.notifications_none)])
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final n = items[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      borderColor: n.read ? null : AppColors.cyan,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(n.personal ? Icons.person_pin : Icons.campaign_outlined, color: AppColors.violet),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(pickLang(n.title, state.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(pickLang(n.body, state.lang), style: const TextStyle(height: 1.35)),
                            const SizedBox(height: 6),
                            Text(t.dateTime(n.createdAt), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
