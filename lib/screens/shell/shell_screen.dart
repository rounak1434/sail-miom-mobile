import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../complaints/complaints_list_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../drawings/drawings_screen.dart';
import '../maintenance/maintenance_screen.dart';
import '../profile/profile_screen.dart';
import '../public/public_home_screen.dart';
import '../work_orders/work_orders_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<ShellScreen> createState() => ShellScreenState();
}

class ShellScreenState extends State<ShellScreen> {
  late int _tab;
  late List<Widget> _pages;
  late List<_NavItem> _navItems;
  late int _complaintsIndex; // which tab is Complaints (for the unread badge)
  bool _isPublic = false;

  static ShellScreenState? of(BuildContext c) =>
      c.findAncestorStateOfType<ShellScreenState>();

  @override
  void initState() {
    super.initState();
    final role =
        context.read<AuthProvider>().user?.role.toUpperCase() ?? '';

    const home = _NavItem(label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home);
    const complaints = _NavItem(label: 'Complaints', icon: Icons.description_outlined, activeIcon: Icons.description);
    const myComplaints = _NavItem(label: 'My Complaints', icon: Icons.description_outlined, activeIcon: Icons.description);
    const createComplaint = _NavItem(label: 'Create', icon: Icons.add_circle_outline, activeIcon: Icons.add_circle);
    const drawings = _NavItem(label: 'Drawings', icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book);
    const maint = _NavItem(label: 'Maint.', icon: Icons.build_outlined, activeIcon: Icons.build);
    const workOrders = _NavItem(label: 'Work Orders', icon: Icons.assignment_outlined, activeIcon: Icons.assignment);
    const profile = _NavItem(label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person);

    if (role == 'PUBLIC') {
      // Civilians: Home, Create (pushes the form), My Complaints, Profile.
      // The Create tab (index 1) is a placeholder — tapping it pushes a route.
      _isPublic = true;
      _pages = const [PublicHomeScreen(), SizedBox.shrink(), ComplaintsListScreen(), ProfileScreen()];
      _navItems = [home, createComplaint, myComplaints, profile];
      _complaintsIndex = 2;
    } else if (role == 'SUPERADMIN' || role == 'ADMIN' || role == 'ENGINEER') {
      // Home, Complaints, Drawings, Maintenance, Work Orders, Profile.
      _pages = const [DashboardScreen(), ComplaintsListScreen(), DrawingsScreen(), MaintenanceScreen(), WorkOrdersScreen(), ProfileScreen()];
      _navItems = [home, complaints, drawings, maint, workOrders, profile];
      _complaintsIndex = 1;
    } else if (role == 'STAFF' || role == 'CONTRACTOR') {
      // Home, Complaints, Maintenance, Work Orders, Profile — NO Drawings.
      _pages = const [DashboardScreen(), ComplaintsListScreen(), MaintenanceScreen(), WorkOrdersScreen(), ProfileScreen()];
      _navItems = [home, complaints, maint, workOrders, profile];
      _complaintsIndex = 1;
    } else {
      // Unknown internal role → safe minimal set.
      _pages = const [DashboardScreen(), ComplaintsListScreen(), ProfileScreen()];
      _navItems = [home, complaints, profile];
      _complaintsIndex = 1;
    }
    _tab = widget.initialTab.clamp(0, _pages.length - 1);
  }

  void switchTo(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
  }

  void _select(int i) {
    // PUBLIC "Create" tab (index 1) opens the house-complaint form as a route
    // instead of switching to a persistent tab.
    if (_isPublic && i == 1) {
      context.push(AppRoutes.createHouseComplaint);
      return;
    }
    switchTo(i);
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unreadCount;
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: IndexedStack(index: _tab, children: _pages),
      bottomNavigationBar: _BottomNav(
        active: _tab,
        onChange: _select,
        complaintsBadge: unread,
        badgeIndex: _complaintsIndex,
        items: _navItems,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.active,
    required this.onChange,
    required this.complaintsBadge,
    required this.badgeIndex,
    required this.items,
  });
  final int active;
  final ValueChanged<int> onChange;
  final int complaintsBadge;
  final int badgeIndex;
  final List<_NavItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: AppColors.bg2,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final selected = active == i;
          return Expanded(
            child: InkWell(
              onTap: () => onChange(i),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 22,
                        color: selected ? AppColors.orange : AppColors.t3,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected ? AppColors.orange : AppColors.t3,
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    Positioned(
                      bottom: 6,
                      child: Container(
                        width: 20,
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  if (i == badgeIndex && complaintsBadge > 0)
                    Positioned(
                      top: 6,
                      right: 26,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        constraints: const BoxConstraints(minWidth: 16),
                        child: Text(
                          complaintsBadge > 9 ? '9+' : '$complaintsBadge',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
