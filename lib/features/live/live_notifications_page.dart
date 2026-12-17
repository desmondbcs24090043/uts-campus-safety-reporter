import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/notification_repository.dart';
import '../../preview/notifications_ui.dart';
import '../../preview/preview_theme.dart';
import '../offline/network_status.dart';

/// Converts a database notification into the Notifications screen's record.
CampusNotificationRecord toNotificationRecord(AppNotification n) =>
    CampusNotificationRecord(
      id: n.id,
      title: n.title,
      message: n.message,
      dateLabel: formatNotificationDate(n.createdAt),
      kind: switch (n.kind) {
        NotificationKind.received => CampusNotificationKind.received,
        NotificationKind.inProgress => CampusNotificationKind.inProgress,
        NotificationKind.resolved => CampusNotificationKind.resolved,
      },
      reportId: n.reportId ?? '',
      isRead: n.isRead,
    );

String formatNotificationDate(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = value.toLocal();
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Real notifications (created by the database on submit / status change),
/// shown with the existing Notifications screen. Read state is saved.
class LiveNotificationsPage extends StatefulWidget {
  const LiveNotificationsPage({
    super.key,
    required this.repository,
    this.network,
  });
  final NotificationRepository repository;

  /// Optional (Member 5): reload when the connection comes back.
  final NetworkStatus? network;

  @override
  State<LiveNotificationsPage> createState() => _LiveNotificationsPageState();
}

class _LiveNotificationsPageState extends State<LiveNotificationsPage> {
  late Future<List<AppNotification>> _items = widget.repository.fetchMine();
  StreamSubscription<bool>? _onlineSub;

  @override
  void initState() {
    super.initState();
    _onlineSub = widget.network?.onlineChanges.listen(
      (online) {
        if (online && widget.repository.lastLoadFromCache && mounted) {
          setState(() => _items = widget.repository.fetchMine());
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _onlineSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AppNotification>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return NotificationsV2Page(
            notifications: snapshot.data!.map(toNotificationRecord).toList(),
            previewMode: false,
            isOffline: widget.repository.lastLoadFromCache,
            onMarkRead: (id) => widget.repository.markRead(id).catchError((_) {}),
            onMarkAllRead: () => widget.repository.markAllRead().catchError((_) {}),
          );
        }
        return Scaffold(
          backgroundColor: AdaptivePalette.background,
          appBar: AppBar(title: const Text('Notifications')),
          body: Center(
            child: snapshot.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Notifications could not be loaded.',
                          style: TextStyle(color: AdaptivePalette.muted)),
                      TextButton(
                        onPressed: () => setState(
                            () => _items = widget.repository.fetchMine()),
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
