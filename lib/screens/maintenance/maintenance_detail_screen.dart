import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../data/models/maintenance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/maintenance_provider.dart';

class MaintenanceDetailScreen extends StatefulWidget {
  const MaintenanceDetailScreen({super.key, required this.id});
  final int id;

  @override
  State<MaintenanceDetailScreen> createState() =>
      _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState extends State<MaintenanceDetailScreen> {
  MaintenanceModel? _item;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final list = context.read<MaintenanceProvider>().items;
      _item = list.firstWhere(
        (m) => m.id == widget.id,
        orElse: () => MaintenanceModel(
          id: widget.id,
          title: 'Loading...',
          type: 'MONTHLY',
          status: 'UPCOMING',
          locationId: 0,
          locationName: '',
          installationId: 0,
          installationName: '',
          dueDate: DateTime.now(),
        ),
      );
      setState(() {});
    });
  }

  Future<void> _complete() async {
    final res = await showModalBottomSheet<_CompleteResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CompleteSheet(),
    );
    if (res == null || !mounted) return;
    final ok = await context.read<MaintenanceProvider>().complete(
          widget.id,
          notes: res.notes,
          partsUsed: res.partsUsed,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marked as completed'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not mark complete'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_item == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final m = _item!;
    final role = context.read<AuthProvider>().user?.role.toUpperCase() ?? '';
    final canComplete = m.status != 'COMPLETED' &&
        (role == 'ENGINEER' || role == 'CONTRACTOR' || role == 'ADMIN');
    final color = switch (m.status) {
      'OVERDUE' => AppColors.error,
      'COMPLETED' => AppColors.success,
      'DUE' => AppColors.warning,
      _ => AppColors.primary,
    };
    final df = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Maintenance')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              AppStrings.prettyEnum(m.status),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            m.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          _Section(
            title: 'Equipment',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Row(label: 'Installation', value: m.installationName),
                _Row(label: 'Location', value: m.locationName),
                _Row(
                  label: 'Cycle',
                  value: AppStrings.prettyEnum(m.type),
                ),
              ],
            ),
          ),
          _Section(
            title: 'Schedule',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Row(label: 'Due date', value: df.format(m.dueDate)),
                if (m.completedDate != null)
                  _Row(
                    label: 'Completed',
                    value: df.format(m.completedDate!),
                  ),
                if (m.completedByName != null)
                  _Row(label: 'By', value: m.completedByName!),
              ],
            ),
          ),
          if (m.checklist.isNotEmpty)
            _Section(
              title: 'Checklist (${m.checklist.length})',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in m.checklist)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.check_box_outline_blank,
                              size: 18,
                              color: AppColors.textMuted),
                          const SizedBox(width: 8),
                          Expanded(child: Text(c, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (m.notes != null)
            _Section(
              title: 'Notes',
              child: Text(m.notes!, style: const TextStyle(fontSize: 13, height: 1.5)),
            ),
        ],
      ),
      bottomNavigationBar: !canComplete
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  onPressed: _complete,
                  icon: const Icon(Icons.check),
                  label: const Text('MARK AS COMPLETED'),
                ),
              ),
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                )),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
          ),
        ],
      ),
    );
  }
}

class _CompleteResult {
  _CompleteResult({this.notes, this.partsUsed});
  final String? notes;
  final String? partsUsed;
}

class _CompleteSheet extends StatefulWidget {
  const _CompleteSheet();
  @override
  State<_CompleteSheet> createState() => _CompleteSheetState();
}

class _CompleteSheetState extends State<_CompleteSheet> {
  final _notesCtrl = TextEditingController();
  final _partsCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    _partsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Mark as completed',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'What was done?',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _partsCtrl,
              decoration: const InputDecoration(
                labelText: 'Parts used (optional)',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _CompleteResult(
                  notes: _notesCtrl.text.trim().isEmpty
                      ? null
                      : _notesCtrl.text.trim(),
                  partsUsed: _partsCtrl.text.trim().isEmpty
                      ? null
                      : _partsCtrl.text.trim(),
                ),
              ),
              child: const Text('CONFIRM COMPLETE'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
