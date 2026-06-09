import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../data/models/notification.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/sail_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<NotificationProvider>();
    final items =
        _unreadOnly ? p.items.where((n) => !n.isRead).toList() : p.items;
    final unread = p.unreadCount;

    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 26),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                color: AppColors.t1,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (unread > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () =>
                  context.read<NotificationProvider>().markAllAsRead(),
              child: const Text('Mark all read'),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                FilterChipPill(
                  label: 'All',
                  count: p.items.length,
                  selected: !_unreadOnly,
                  onTap: () => setState(() => _unreadOnly = false),
                ),
                FilterChipPill(
                  label: 'Unread',
                  count: unread,
                  selected: _unreadOnly,
                  onTap: () => setState(() => _unreadOnly = true),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.orange,
        backgroundColor: AppColors.bg2,
        onRefresh: () =>
            context.read<NotificationProvider>().load(force: true),
        child: _body(p, items),
      ),
    );
  }

  Widget _body(NotificationProvider p, List<NotificationModel> items) {
    if (p.isLoading && p.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      );
    }
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(40),
        children: [
          const SizedBox(height: 60),
          const Text(
            '🔔',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 12),
          Text(
            _unreadOnly ? "You're all caught up!" : 'No notifications',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.t2,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (_, i) => _Tile(notif: items[i]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.notif});
  final NotificationModel notif;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM, HH:mm');
    final spec = _specFor(notif.type);
    final color = spec.color;
    final icon = spec.icon;
    return InkWell(
      onTap: () => context.read<NotificationProvider>().markAsRead(notif.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: notif.isRead ? null : color.withValues(alpha: 0.04),
          border: const Border(
            bottom: BorderSide(color: AppColors.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: TextStyle(
                            color: AppColors.t1,
                            fontSize: 13,
                            fontWeight: notif.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        df.format(notif.createdAt),
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notif.body,
                    style: const TextStyle(
                      color: AppColors.t2,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            if (!notif.isRead)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 14),
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  _NotifSpec _specFor(String type) {
    switch (type) {
      case 'SLA_BREACHED':
      case 'breach':
        return _NotifSpec(Icons.warning_amber, AppColors.red);
      case 'NEW_COMPLAINT_ASSIGNED':
      case 'assigned':
        return _NotifSpec(Icons.task_alt, AppColors.blue);
      case 'MAINTENANCE_DUE':
      case 'maintenance':
        return _NotifSpec(Icons.build_outlined, AppColors.amber);
      case 'COMPLAINT_UPDATED':
      case 'updated':
        return _NotifSpec(Icons.edit_outlined, AppColors.blue);
      case 'NEW_DRAWING_AVAILABLE':
      case 'drawing':
        return _NotifSpec(Icons.menu_book_outlined, AppColors.green);
      case 'resolved':
        return _NotifSpec(Icons.check_circle_outline, AppColors.green);
      case 'SLA_WARNING':
      case 'sla_warn':
        return _NotifSpec(Icons.shield_outlined, AppColors.amber);
    }
    return _NotifSpec(Icons.notifications_outlined, AppColors.blue);
  }
}

class _NotifSpec {
  _NotifSpec(this.icon, this.color);
  final IconData icon;
  final Color color;
}
