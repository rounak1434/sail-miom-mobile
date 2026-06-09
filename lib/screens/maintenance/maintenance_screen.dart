import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../data/models/maintenance.dart';
import '../../providers/maintenance_provider.dart';
import '../../widgets/sail_widgets.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});
  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final Map<int, int> _checked = {};
  final Set<int> _expanded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MaintenanceProvider>().load();
    });
  }

  void _toggleExpand(int id) {
    setState(() {
      if (_expanded.contains(id)) {
        _expanded.remove(id);
      } else {
        _expanded.add(id);
      }
    });
  }

  void _toggleCheck(int mid, int idx) {
    setState(() {
      final mask = _checked[mid] ?? 0;
      _checked[mid] = mask ^ (1 << idx);
    });
  }

  int _doneCount(int mid) {
    final mask = _checked[mid] ?? 0;
    var n = 0;
    var m = mask;
    while (m != 0) {
      if (m & 1 == 1) n++;
      m >>= 1;
    }
    return n;
  }

  Future<void> _complete(int id) async {
    final ok = await context.read<MaintenanceProvider>().complete(id);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maintenance marked complete'),
          backgroundColor: AppColors.green,
        ),
      );
      setState(() {
        _expanded.remove(id);
        _checked.remove(id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MaintenanceProvider>();
    final all = p.items;
    final grouped = <String, List<MaintenanceModel>>{
      'OVERDUE': [],
      'DUE': [],
      'UPCOMING': [],
      'COMPLETED': [],
    };
    for (final m in all) {
      grouped[m.status]?.add(m);
    }

    final showGrouped = p.statusFilter == 'ALL';
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Maintenance Schedule',
                    style: TextStyle(
                      color: AppColors.t1,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChipPill(
                          label: 'All',
                          count: all.length,
                          selected: p.statusFilter == 'ALL',
                          onTap: () => context
                              .read<MaintenanceProvider>()
                              .setStatusFilter('ALL'),
                        ),
                        FilterChipPill(
                          label: 'Overdue',
                          count: grouped['OVERDUE']!.length,
                          selected: p.statusFilter == 'OVERDUE',
                          onTap: () => context
                              .read<MaintenanceProvider>()
                              .setStatusFilter('OVERDUE'),
                        ),
                        FilterChipPill(
                          label: 'Due Soon',
                          count: grouped['DUE']!.length,
                          selected: p.statusFilter == 'DUE',
                          onTap: () => context
                              .read<MaintenanceProvider>()
                              .setStatusFilter('DUE'),
                        ),
                        FilterChipPill(
                          label: 'Upcoming',
                          count: grouped['UPCOMING']!.length,
                          selected: p.statusFilter == 'UPCOMING',
                          onTap: () => context
                              .read<MaintenanceProvider>()
                              .setStatusFilter('UPCOMING'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.orange,
                backgroundColor: AppColors.bg2,
                onRefresh: () =>
                    context.read<MaintenanceProvider>().load(force: true),
                child: _body(p, all, grouped, showGrouped),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    MaintenanceProvider p,
    List<MaintenanceModel> all,
    Map<String, List<MaintenanceModel>> grouped,
    bool showGrouped,
  ) {
    if (p.isLoading && all.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      );
    }
    if (p.error != null && all.isEmpty) {
      return _empty('Could not load', p.error!, Icons.cloud_off);
    }
    if (p.items.isEmpty) {
      return _empty(
        'No maintenance scheduled',
        'Items will appear here when scheduled.',
        Icons.build_outlined,
      );
    }
    if (!showGrouped) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: p.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _buildCard(p.items[i]),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (grouped['OVERDUE']!.isNotEmpty)
          _Section(
            label: 'Overdue',
            color: AppColors.red,
            items: grouped['OVERDUE']!,
            buildCard: _buildCard,
          ),
        if (grouped['DUE']!.isNotEmpty)
          _Section(
            label: 'Due Soon',
            color: AppColors.amber,
            items: grouped['DUE']!,
            buildCard: _buildCard,
          ),
        if (grouped['UPCOMING']!.isNotEmpty)
          _Section(
            label: 'Upcoming',
            color: AppColors.t3,
            items: grouped['UPCOMING']!,
            buildCard: _buildCard,
          ),
        if (grouped['COMPLETED']!.isNotEmpty)
          _Section(
            label: 'Completed',
            color: AppColors.green,
            items: grouped['COMPLETED']!,
            buildCard: _buildCard,
          ),
      ],
    );
  }

  Widget _empty(String title, String subtitle, IconData icon) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(40),
      children: [
        const SizedBox(height: 60),
        Icon(icon, size: 48, color: AppColors.t3),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.t2,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.t3, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildCard(MaintenanceModel m) {
    final statusColor = switch (m.status) {
      'OVERDUE' => AppColors.red,
      'DUE' => AppColors.amber,
      'COMPLETED' => AppColors.green,
      _ => AppColors.t3,
    };
    final typeColor = switch (m.type) {
      'MONTHLY' => AppColors.blue,
      'QUARTERLY' => AppColors.green,
      'HALF_YEARLY' => AppColors.amber,
      'YEARLY' => const Color(0xFF8B5CF6),
      _ => AppColors.blue,
    };
    final done = _doneCount(m.id);
    final total = m.checklist.length;
    final pct = total == 0 ? 0 : ((done / total) * 100).round();
    final expanded = _expanded.contains(m.id);
    final df = DateFormat('dd MMM yyyy');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: statusColor, width: 3),
          top: const BorderSide(color: AppColors.border),
          right: const BorderSide(color: AppColors.border),
          bottom: const BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title,
                      style: const TextStyle(
                        color: AppColors.t1,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [m.installationName, m.locationName]
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                      style: const TextStyle(
                        color: AppColors.t3,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  AppStrings.prettyEnum(m.type),
                  style: TextStyle(
                    color: typeColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _statusLine(m, df, statusColor),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (m.status != 'COMPLETED')
                Text(
                  '$pct% done',
                  style: const TextStyle(
                    color: AppColors.t3,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          if (m.status != 'COMPLETED' && total > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct / 100,
                minHeight: 4,
                backgroundColor: AppColors.bg4,
                valueColor: AlwaysStoppedAnimation<Color>(
                  pct == 100 ? AppColors.green : statusColor,
                ),
              ),
            ),
          ],
          if (m.status != 'COMPLETED') ...[
            const SizedBox(height: 10),
            if (!expanded)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _toggleExpand(m.id),
                      icon: const Icon(Icons.expand_more, size: 16),
                      label: Text('Checklist ($total)'),
                    ),
                  ),
                  if (m.status == 'OVERDUE' || m.status == 'DUE') ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _toggleExpand(m.id),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                        child: const Text('Start PM'),
                      ),
                    ),
                  ],
                  if (m.status != 'OVERDUE' && m.status != 'DUE') ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            context.push(AppRoutes.maintenanceDetail(m.id)),
                        child: const Text('Details'),
                      ),
                    ),
                  ],
                ],
              ),
            if (expanded) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border:
                      Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: SectionLabel('Checklist'),
                    ),
                    for (var i = 0; i < m.checklist.length; i++) ...[
                      InkWell(
                        onTap: () => _toggleCheck(m.id, i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _CheckBox(
                                checked: (_checked[m.id] ?? 0) & (1 << i) !=
                                    0,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  m.checklist[i],
                                  style: TextStyle(
                                    color: (_checked[m.id] ?? 0) & (1 << i) !=
                                            0
                                        ? AppColors.t3
                                        : AppColors.t1,
                                    fontSize: 12,
                                    height: 1.45,
                                    decoration: (_checked[m.id] ?? 0) &
                                                (1 << i) !=
                                            0
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < m.checklist.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                    ],
                    if (pct == 100) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _complete(m.id),
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              AppColors.green.withValues(alpha: 0.18),
                          foregroundColor: AppColors.green,
                          minimumSize: const Size.fromHeight(40),
                        ),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Mark as Complete'),
                      ),
                    ],
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: () => _toggleExpand(m.id),
                      icon: const Icon(Icons.expand_less, size: 16),
                      label: const Text('Collapse'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _statusLine(MaintenanceModel m, DateFormat df, Color color) {
    if (m.status == 'COMPLETED') {
      return m.completedDate != null
          ? '✓ Completed ${df.format(m.completedDate!)}'
          : '✓ Completed';
    }
    if (m.status == 'OVERDUE') {
      return '${m.daysOverdue}d overdue';
    }
    return 'Due ${df.format(m.dueDate)}';
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.label,
    required this.color,
    required this.items,
    required this.buildCard,
  });
  final String label;
  final Color color;
  final List<MaintenanceModel> items;
  final Widget Function(MaintenanceModel) buildCard;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                SectionLabel(label, color: color),
                const SizedBox(width: 6),
                Text(
                  '(${items.length})',
                  style: const TextStyle(
                    color: AppColors.t3,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            buildCard(items[i]),
            if (i < items.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked});
  final bool checked;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        color: checked ? AppColors.green.withValues(alpha: 0.18) : AppColors.bg3,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: checked ? AppColors.green : AppColors.border,
          width: 1.5,
        ),
      ),
      child: checked
          ? const Icon(Icons.check, size: 11, color: AppColors.green)
          : null,
    );
  }
}
