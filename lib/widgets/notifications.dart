import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app/app_state.dart';
import '../app/router.dart';
import '../models/app_notification.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';

/// The bell with the unread count (PRACFIELD-80). Opens the list.
class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = AppScope.of(context).unreadCount;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => _show(context),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: AppTheme.danger,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }

  Future<void> _show(BuildContext context) async {
    final app = AppScope.read(context);
    final opened = await showDialog<AppNotification>(
      context: context,
      builder: (_) => const _NotificationsDialog(),
    );
    if (opened == null || !context.mounted) return;
    context.go(opened.aboutInvoice ? AppRoutes.section(Section.invoices) : AppRoutes.request(opened.requestId));
    if (!opened.read) await app.markNotificationsRead([opened.id]);
  }
}

class _NotificationsDialog extends StatelessWidget {
  const _NotificationsDialog();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = app.notifications;
    return AlertDialog(
      title: const Text('Notifications'),
      contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      content: SizedBox(
        width: 440,
        child: items.isEmpty
            ? const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text('Nothing yet. You will hear about it here when something changes.',
                    style: TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textSecondary)),
              )
            : SingleChildScrollView(child: Column(children: [for (final n in items) _Tile(n)])),
      ),
      actions: [
        if (app.unreadCount > 0)
          TextButton(onPressed: () => app.markNotificationsRead(), child: const Text('Mark all as read')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final AppNotification notification;

  const _Tile(this.notification);

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return InkWell(
      onTap: () => Navigator.pop(context, n),
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6, right: 12),
              decoration: BoxDecoration(shape: BoxShape.circle, color: n.read ? Colors.transparent : AppTheme.accent),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title,
                      semanticsLabel: n.read ? n.title : '${n.title}, unread',
                      style: TextStyle(fontSize: 14, fontWeight: n.read ? FontWeight.w500 : FontWeight.w700)),
                  if (n.body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(n.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.textBody)),
                  ],
                  const SizedBox(height: 3),
                  Text('${n.requestId} · ${n.when}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
