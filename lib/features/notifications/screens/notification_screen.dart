import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Notifications de l'utilisateur ; chacune ouvre l'écran concerné.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<NotificationProvider>().loadNotifications();
  }

  static IconData _icone(String? type) => switch (type) {
        'note' => Icons.assignment_outlined,
        'absence' => Icons.event_busy_outlined,
        'bulletin' => Icons.description_outlined,
        'paiement' => Icons.payments_outlined,
        'warning' || 'danger' || 'error' => Icons.warning_amber_rounded,
        'success' => Icons.check_circle_outline_rounded,
        _ => Icons.notifications_none_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final notifications = provider.notifications;
    final nonLues = provider.unreadCount;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (notifications.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Plus',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (v) => v == 'lues' ? provider.markAllAsRead() : provider.deleteAllRead(),
              itemBuilder: (_) => [
                if (nonLues > 0) const PopupMenuItem(value: 'lues', child: Text('Tout marquer comme lu')),
                const PopupMenuItem(value: 'supprimer', child: Text('Supprimer les lues')),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: provider.isLoading && notifications.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (notifications.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                      child: Text(nonLues > 0 ? '$nonLues non lue${nonLues > 1 ? 's' : ''} sur ${notifications.length}' : 'Tout est lu', style: theme.textTheme.bodyMedium),
                    ),
                  if (notifications.isEmpty)
                    Carte(child: Vide(Icons.notifications_none_rounded, provider.error ?? 'Aucune notification', detail: provider.error == null ? 'Vous serez prévenu ici des nouveautés qui vous concernent.' : null))
                  else
                    Groupe([for (final n in notifications) _ligne(context, provider, n)]),
                ],
              ),
      ),
    );
  }

  Widget _ligne(BuildContext context, NotificationProvider provider, dynamic n) {
    final theme = Theme.of(context);
    final lue = n['read'] == true;

    return InkWell(
      onTap: () {
        if (!lue) provider.markAsRead(n['id']);
        // Le serveur envoie le chemin de l'écran concerné (ex. /parent/enfant/3/bulletins)
        final lien = n['link'];
        if (lien is String && lien.startsWith('/') && !lien.startsWith('//')) context.push(lien);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PastilleIcone(_icone(n['type']), taille: 36, couleur: lue ? theme.colorScheme.onSurfaceVariant : null),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${n['title'] ?? 'Notification'}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: lue ? FontWeight.w500 : FontWeight.w600))),
                if (!lue) Container(width: 8, height: 8, margin: const EdgeInsets.only(left: 6), decoration: BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle)),
              ]),
              if ('${n['message'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('${n['message']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(color: lue ? null : theme.colorScheme.onSurface.withValues(alpha: 0.8))),
                ),
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(dateCourte(n['created_at']), style: theme.textTheme.bodySmall)),
            ]),
          ),
          IconButton(
            tooltip: 'Supprimer',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
            onPressed: () => provider.deleteNotification(n['id']),
          ),
        ]),
      ),
    );
  }
}
