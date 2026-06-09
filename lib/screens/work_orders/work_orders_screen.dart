import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../data/models/work_order.dart';
import '../../providers/work_order_provider.dart';

class WorkOrdersScreen extends StatefulWidget {
  const WorkOrdersScreen({super.key});

  @override
  State<WorkOrdersScreen> createState() => _WorkOrdersScreenState();
}

class _WorkOrdersScreenState extends State<WorkOrdersScreen> {
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WorkOrderProvider>().fetchWorkOrders();
    });
  }

  void _applyFilter(String status) {
    setState(() => _statusFilter = status);
    context.read<WorkOrderProvider>().fetchWorkOrders(
          filters: status.isEmpty ? null : {'status': status},
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WorkOrderProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(total: provider.total),
            _FilterBar(active: _statusFilter, onTap: _applyFilter),
            Expanded(
              child: provider.loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.orange))
                  : provider.error != null
                      ? _ErrorState(
                          onRetry: () => context
                              .read<WorkOrderProvider>()
                              .fetchWorkOrders())
                      : provider.workOrders.isEmpty
                          ? const _EmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              itemCount: provider.workOrders.length,
                              itemBuilder: (_, i) =>
                                  _WorkOrderCard(wo: provider.workOrders[i]),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Work Orders',
                  style: TextStyle(
                    color: AppColors.t1,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$total work orders',
                  style: const TextStyle(color: AppColors.t3, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.active, required this.onTap});
  final String active;
  final ValueChanged<String> onTap;

  static const _filters = [
    ('', 'All'),
    ('OPEN', 'Open'),
    ('IN_PROGRESS', 'In Progress'),
    ('COMPLETED', 'Completed'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        scrollDirection: Axis.horizontal,
        children: _filters.map((f) {
          final selected = active == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => onTap(f.$1),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.orange : AppColors.bg2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        selected ? AppColors.orange : AppColors.border,
                  ),
                ),
                child: Text(
                  f.$2,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.t2,
                    fontSize: 12,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _WorkOrderCard extends StatelessWidget {
  const _WorkOrderCard({required this.wo});
  final WorkOrder wo;

  Color _statusColor(String status) {
    switch (status) {
      case 'OPEN':
        return AppColors.blue;
      case 'IN_PROGRESS':
        return AppColors.orange;
      case 'COMPLETED':
        return AppColors.green;
      default:
        return AppColors.t3;
    }
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'HIGH':
        return AppColors.red;
      case 'MEDIUM':
        return AppColors.orange;
      default:
        return AppColors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(wo.status);
    final priorityColor = _priorityColor(wo.priority);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wo.title,
                    style: const TextStyle(
                      color: AppColors.t1,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Chip(label: wo.priority, color: priorityColor),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              wo.workOrderNumber,
              style: const TextStyle(color: AppColors.t3, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Text(
              wo.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.t2, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _Chip(
                  label: wo.status.replaceAll('_', ' '),
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                if (wo.location != null)
                  _InfoPill(
                    icon: Icons.location_on_outlined,
                    label: wo.location!['name'] as String? ?? '',
                  ),
                const Spacer(),
                if (wo.dueDate != null)
                  Text(
                    'Due ${_formatDate(wo.dueDate!)}',
                    style: const TextStyle(
                      color: AppColors.t3,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
            if (wo.assignedTo != null) ...[
              const SizedBox(height: 8),
              const Divider(color: AppColors.border, height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person_outline,
                      size: 13, color: AppColors.t3),
                  const SizedBox(width: 4),
                  Text(
                    'Assigned to you',
                    style: const TextStyle(
                      color: AppColors.t3,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year}';
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.t3),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(color: AppColors.t3, fontSize: 11)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 56, color: AppColors.t3),
          SizedBox(height: 12),
          Text('No work orders',
              style: TextStyle(color: AppColors.t2, fontSize: 16)),
          SizedBox(height: 4),
          Text('Work orders assigned to you will appear here.',
              style: TextStyle(color: AppColors.t3, fontSize: 12)),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_outlined, size: 48, color: AppColors.t3),
          const SizedBox(height: 12),
          const Text('Could not load work orders',
              style: TextStyle(color: AppColors.t2, fontSize: 14)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
