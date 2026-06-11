import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../shell/shell_screen.dart';

/// PUBLIC (civilian) home. Deliberately shows NO SAIL operational data —
/// no internal stats, work orders, reports or drawings. Just a welcome and
/// quick entry points to raise / track house-maintenance complaints.
class PublicHomeScreen extends StatelessWidget {
  const PublicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().user?.name ?? 'there';
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hello, $name',
                  style: const TextStyle(color: AppColors.t1, fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('House Maintenance Portal',
                  style: TextStyle(color: AppColors.t2, fontSize: 13)),
              const SizedBox(height: 24),

              // Primary CTA — raise a new house-maintenance complaint.
              _ActionCard(
                icon: Icons.add_home_work_outlined,
                color: AppColors.orange,
                title: 'Raise a Maintenance Request',
                subtitle: 'Report an electrical issue at your house',
                onTap: () => context.push(AppRoutes.createHouseComplaint),
              ),
              const SizedBox(height: 12),
              _ActionCard(
                icon: Icons.fact_check_outlined,
                color: AppColors.blue,
                title: 'Track My Complaints',
                subtitle: 'View status, timeline and updates',
                onTap: () => ShellScreenState.of(context)?.switchTo(2),
              ),

              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bg2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.info_outline, size: 18, color: AppColors.blue),
                      SizedBox(width: 8),
                      Text('How it works',
                          style: TextStyle(color: AppColors.t1, fontSize: 14, fontWeight: FontWeight.w600)),
                    ]),
                    SizedBox(height: 10),
                    _Step(n: '1', text: 'Raise a request with your address and a photo.'),
                    _Step(n: '2', text: 'Our team reviews and assigns an engineer/contractor.'),
                    _Step(n: '3', text: 'Track progress and updates under "My Complaints".'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: AppColors.t1, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(color: AppColors.t2, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.t3),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final String n;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.bg4, shape: BoxShape.circle),
            child: Text(n, style: const TextStyle(color: AppColors.t1, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.t2, fontSize: 12.5, height: 1.4))),
        ],
      ),
    );
  }
}
