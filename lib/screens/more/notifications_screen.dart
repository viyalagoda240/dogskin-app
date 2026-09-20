import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../models/misc.dart';
import '../../widgets/common.dart';
import '../scans/messages_screen.dart';
import '../scans/scan_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<(int, List<AppNotification>)> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().notifications();
  }

  void _reload() => setState(() { _future = context.read<Repository>().notifications(); });

  static IconData _icon(String type) => switch (type) {
        'review_done' => Icons.verified_outlined,
        'images_requested' => Icons.add_a_photo_outlined,
        'new_message' => Icons.chat_bubble_outline,
        _ => Icons.notifications_outlined,
      };

  Future<void> _open(AppNotification n) async {
    final repo = context.read<Repository>();
    if (!n.isRead) repo.markRead(n.id).ignore();
    final scanId = n.scanId;
    if (scanId != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => n.type == 'new_message' ? MessagesScreen(scanId: scanId) : ScanDetailScreen(scanId: scanId)),
      );
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await context.read<Repository>().markAllRead();
              _reload();
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: FutureBuilder<(int, List<AppNotification>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
          final items = snap.data!.$2;
          if (items.isEmpty) return const EmptyView(icon: Icons.notifications_none, title: 'No notifications yet');
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = items[i];
                return ListTile(
                  tileColor: n.isRead ? null : Theme.of(context).colorScheme.primaryContainer.withAlpha(90),
                  leading: Icon(_icon(n.type)),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                  subtitle: Text([if (n.body != null) n.body!, fmtDateTime(n.createdAt)].join('\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
                  isThreeLine: n.body != null,
                  onTap: () => _open(n),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
