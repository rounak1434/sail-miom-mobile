import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/services/sync_queue.dart';
import '../../data/models/dashboard_stats.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/sail_widgets.dart';
import '../shell/shell_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  // Load sequentially with a yield between each call so three large JSON parses
  // don't run on the same frame and skip frames at startup.
  Future<void> _loadInitial() async {
    // Capture providers up front so we don't touch context across async gaps.
    final dash = context.read<DashboardProvider>();
    final notif = context.read<NotificationProvider>();
    final complaints = context.read<ComplaintProvider>();
    await dash.load();
    await Future<void>.delayed(Duration.zero);
    await notif.load();
    await Future<void>.delayed(Duration.zero);
    await complaints.load();
  }

  Future<void> _refresh() async {
    // Capture providers before awaiting so we don't use context across async gaps.
    final dash = context.read<DashboardProvider>();
    final notif = context.read<NotificationProvider>();
    final complaints = context.read<ComplaintProvider>();
    await dash.load(force: true);
    await notif.load(force: true);
    await complaints.load(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final dash = context.watch<DashboardProvider>();
    final unread = context.watch<NotificationProvider>().unreadCount;
    final stats = dash.stats ?? DashboardStats();
    final greeting = _greetingFor(DateTime.now().hour);

    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.orange,
          backgroundColor: AppColors.bg2,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _Header(
                  greeting: greeting,
                  name: user?.name ?? 'User',
                  location: user?.locationName,
                  employeeId: user?.employeeId,
                  hasUnread: unread > 0,
                  onNotifications: () => context.push(AppRoutes.notifications),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Consumer<SyncQueue>(
                      builder: (_, q, _) => q.hasPending
                          ? Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.amber.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.amber.withValues(alpha: 0.35)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.cloud_upload_outlined,
                                      color: AppColors.amber, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${q.pendingCount} change${q.pendingCount == 1 ? '' : 's'} waiting to sync',
                                      style: const TextStyle(
                                          color: AppColors.t1, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (dash.error != null) _ErrorBanner(message: dash.error!),
                    _SlaBanner(),
                    const SizedBox(height: 14),
                    _StatsGrid(stats: stats, loading: dash.isLoading),
                    const SizedBox(height: 20),
                    const SectionLabel('Quick Actions'),
                    const SizedBox(height: 10),
                    _QuickActions(),
                    const SizedBox(height: 20),
                    const SectionLabel('Recent Activity'),
                    const SizedBox(height: 10),
                    _ActivityList(items: stats.recentActivity),
                    const SizedBox(height: 8),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _greetingFor(int h) {
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.greeting,
    required this.name,
    required this.location,
    required this.employeeId,
    required this.hasUnread,
    required this.onNotifications,
  });
  final String greeting;
  final String name;
  final String? location;
  final String? employeeId;
  final bool hasUnread;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1, -1),
          end: Alignment(1, 1),
          colors: [Color(0xFF0E2040), AppColors.bg1],
        ),
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.t3,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 18,
                    color: AppColors.t1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    location ?? '—',
                    if (employeeId != null) employeeId,
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.t3,
                  ),
                ),
              ],
            ),
          ),
          _IconButton(
            onTap: onNotifications,
            hasDot: hasUnread,
            icon: Icons.notifications_outlined,
          ),
          const SizedBox(width: 10),
          InitialsAvatar(name: name, size: 38),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.onTap,
    required this.icon,
    this.hasDot = false,
  });
  final VoidCallback onTap;
  final IconData icon;
  final bool hasDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.bg3,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 18, color: AppColors.t2),
          ),
        ),
        if (hasDot)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.red,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.bg3, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _SlaBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.red.withValues(alpha: 0.12),
            AppColors.priorityHigh.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.red.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.warning_amber, color: AppColors.red, size: 18),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SLA Breached — Action Required',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Open complaints past their SLA deadline',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.t2,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => ShellScreenState.of(context)?.switchTo(1),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.red.withValues(alpha: 0.25)),
              ),
              child: const Text(
                'View',
                style: TextStyle(
                  color: AppColors.red,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats, required this.loading});
  final DashboardStats stats;
  final bool loading;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Open Complaints',
                value: '${stats.openComplaints}',
                color: AppColors.red,
                icon: Icons.description_outlined,
                loading: loading,
                onTap: () => ShellScreenState.of(context)?.switchTo(1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Pending Maint.',
                value: '${stats.pendingMaintenance}',
                color: AppColors.amber,
                icon: Icons.build_outlined,
                loading: loading,
                onTap: () => ShellScreenState.of(context)?.switchTo(3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Drawings',
                value: '${stats.drawingsAccessed}',
                color: AppColors.blue,
                icon: Icons.menu_book_outlined,
                loading: loading,
                onTap: () => ShellScreenState.of(context)?.switchTo(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'SLA Adherence',
                value: '${stats.slaAdherence.toStringAsFixed(0)}%',
                color: AppColors.green,
                icon: Icons.show_chart,
                loading: loading,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.loading,
    this.onTap,
  });
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool loading;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: loading
                      ? Container(
                          width: 40,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.bg3,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )
                      : Text(
                          value,
                          style: TextStyle(
                            color: color,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1,
                          ),
                        ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 17),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.t2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.add,
            label: 'Raise Complaint',
            color: AppColors.orange,
            onTap: () => context.push(AppRoutes.createComplaint),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickAction(
            icon: Icons.task_alt,
            label: 'My Complaints',
            color: AppColors.blue,
            onTap: () => ShellScreenState.of(context)?.switchTo(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickAction(
            icon: Icons.menu_book_outlined,
            label: 'Drawings',
            color: AppColors.green,
            onTap: () => ShellScreenState.of(context)?.switchTo(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickAction(
            icon: Icons.build_outlined,
            label: 'Maintenance',
            color: AppColors.amber,
            onTap: () => ShellScreenState.of(context)?.switchTo(3),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.t1,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No recent activity',
            style: TextStyle(color: AppColors.t3, fontSize: 13),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final it = items[i];
          final tag = it['tag']?.toString() ?? 'blue';
          final color = switch (tag) {
            'red' => AppColors.red,
            'amber' => AppColors.amber,
            'green' => AppColors.green,
            _ => AppColors.blue,
          };
          return Container(
            decoration: BoxDecoration(
              border: i < items.length - 1
                  ? const Border(
                      bottom: BorderSide(color: AppColors.border),
                    )
                  : null,
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    it['t']?.toString() ?? '',
                    style: const TextStyle(
                      color: AppColors.t1,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  it['time']?.toString() ?? '',
                  style: const TextStyle(
                    color: AppColors.t3,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.red, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
