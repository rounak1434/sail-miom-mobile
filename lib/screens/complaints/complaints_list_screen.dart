import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../data/models/complaint.dart';
import '../../providers/complaint_provider.dart';
import '../../widgets/sail_widgets.dart';

class ComplaintsListScreen extends StatefulWidget {
  const ComplaintsListScreen({super.key});
  @override
  State<ComplaintsListScreen> createState() => _ComplaintsListScreenState();
}

class _ComplaintsListScreenState extends State<ComplaintsListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComplaintProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Map<String, int> _counts(List<ComplaintModel> all) {
    final m = <String, int>{};
    for (final s in ['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED']) {
      m[s] = all.where((c) => c.status == s).length;
    }
    m['ALL'] = all.length;
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ComplaintProvider>();
    // Counts off the unfiltered set:
    final all = p.items;
    final allUnfiltered = p.items;
    final counts = _counts(allUnfiltered);

    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.bg1,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Complaints',
                          style: TextStyle(
                            color: AppColors.t1,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => context.push(AppRoutes.createComplaint),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.orange,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, size: 14, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'New',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SailSearchField(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        context.read<ComplaintProvider>().setQuery(v),
                    placeholder: 'Search complaints, number, location…',
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChipPill(
                          label: 'All',
                          count: counts['ALL'],
                          selected: p.statusFilter == 'ALL',
                          onTap: () => context
                              .read<ComplaintProvider>()
                              .setStatusFilter('ALL'),
                        ),
                        for (final s in AppStrings.statuses)
                          FilterChipPill(
                            label: AppStrings.prettyEnum(s),
                            count: counts[s] ?? 0,
                            selected: p.statusFilter == s,
                            onTap: () => context
                                .read<ComplaintProvider>()
                                .setStatusFilter(s),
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
                    context.read<ComplaintProvider>().load(force: true),
                child: _Body(provider: p, all: all),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.provider, required this.all});
  final ComplaintProvider provider;
  final List<ComplaintModel> all;
  @override
  Widget build(BuildContext context) {
    final items = provider.items;
    if (provider.isLoading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      );
    }
    if (provider.error != null && items.isEmpty) {
      return _Empty(
        icon: Icons.cloud_off,
        title: 'Could not load complaints',
        subtitle: provider.error!,
        onRetry: () => context.read<ComplaintProvider>().load(force: true),
      );
    }
    if (items.isEmpty) {
      return const _Empty(
        icon: Icons.description_outlined,
        title: 'No complaints found',
        subtitle: 'Pull to refresh, or tap NEW to raise one.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _ComplaintCard(complaint: items[i]),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.complaint});
  final ComplaintModel complaint;

  @override
  Widget build(BuildContext context) {
    final priorityColor = AppColors.priorityFor(complaint.priority);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push(AppRoutes.complaintDetail(complaint.id)),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Priority accent. Kept as a separate strip rather than a
              // colored left BorderSide: a non-uniform Border combined with a
              // borderRadius throws during paint ("A borderRadius can only be
              // given on borders with uniform colors") and blanks the card.
              Container(width: 3, color: priorityColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              complaint.complaintNumber,
                              style: const TextStyle(
                                color: AppColors.t3,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          StatusBadge(status: complaint.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        complaint.title,
                        style: const TextStyle(
                          color: AppColors.t1,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          PriorityBadge(priority: complaint.priority),
                          if (complaint.safetyConcern)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '⚠ SAFETY',
                                style: TextStyle(
                                  color: AppColors.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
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
                              complaint.locationName.isEmpty
                                  ? '—'
                                  : complaint.locationName,
                              style: const TextStyle(
                                color: AppColors.t3,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _slaText(complaint),
                            style: TextStyle(
                              color: complaint.isSlaBreached
                                  ? AppColors.red
                                  : AppColors.t3,
                              fontSize: 11,
                              fontWeight: complaint.isSlaBreached
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      if (complaint.assignedToName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '→ ${complaint.assignedToName}',
                          style: const TextStyle(
                            color: AppColors.t3,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _slaText(ComplaintModel c) {
    if (c.isSlaBreached) return '⚠ SLA BREACHED';
    if (c.status == 'RESOLVED' || c.status == 'CLOSED') {
      return _relative(c.createdAt);
    }
    final diff = c.slaDeadline.difference(DateTime.now());
    if (diff.isNegative) return 'Overdue';
    if (diff.inHours < 24) return 'SLA: ${diff.inHours}h left';
    return 'SLA: ${diff.inDays}d left';
  }

  String _relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inDays >= 1) return '${d.inDays}d ago';
    if (d.inHours >= 1) return '${d.inHours}h ago';
    return '${d.inMinutes}m ago';
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(40),
      children: [
        const SizedBox(height: 60),
        Icon(icon, size: 48, color: AppColors.t3),
        const SizedBox(height: 14),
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
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ),
        ],
      ],
    );
  }
}
