import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_routes.dart';
import 'core/network/api_client.dart';
import 'core/services/push_service.dart';
import 'core/services/sync_queue.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/complaint_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/drawing_provider.dart';
import 'providers/maintenance_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/work_order_provider.dart';
import 'screens/auth/lock_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/pin_setup_screen.dart';
import 'screens/complaints/complaint_detail_screen.dart';
import 'screens/complaints/create_complaint_screen.dart';
import 'screens/drawings/drawing_viewer_screen.dart';
import 'screens/maintenance/maintenance_detail_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/public/create_house_complaint_screen.dart';
import 'screens/public/civilian_guest_complaint_screen.dart';
import 'screens/public/track_complaint_screen.dart';
import 'screens/shell/shell_screen.dart';
import 'screens/splash/splash_screen.dart';

GoRouter _buildRouter(AuthProvider auth) => GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: auth,
      redirect: (context, state) {
        if (!auth.isInitialized) return null;
        final loc = state.matchedLocation;
        final isAuthRoute =
            loc == AppRoutes.splash ||
            loc == AppRoutes.login ||
            loc == AppRoutes.forgotPassword ||
            loc == AppRoutes.civilianGuest ||
            loc == AppRoutes.trackComplaint;
        if (!auth.isLoggedIn && !isAuthRoute) return AppRoutes.login;
        // Fresh login with no quick-unlock PIN → route once through PIN setup.
        if (auth.isLoggedIn &&
            auth.needsPinSetup &&
            loc != AppRoutes.pinSetup) {
          return AppRoutes.pinSetup;
        }
        if (auth.isLoggedIn && loc == AppRoutes.login) {
          return AppRoutes.home;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (_, _) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.civilianGuest,
          builder: (_, _) => const CivilianGuestComplaintScreen(),
        ),
        GoRoute(
          path: AppRoutes.trackComplaint,
          builder: (_, _) => const TrackComplaintScreen(),
        ),
        GoRoute(
          path: AppRoutes.createHouseComplaint,
          builder: (_, _) => const CreateHouseComplaintScreen(),
        ),
        GoRoute(
          path: AppRoutes.pinSetup,
          builder: (_, _) => const PinSetupScreen(),
        ),
        GoRoute(
          path: AppRoutes.lock,
          builder: (_, _) => const LockScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const ShellScreen(initialTab: 0),
        ),
        // Back-compat: lets dashboard tiles use `go('/complaints')` etc.
        GoRoute(
          path: AppRoutes.complaints,
          builder: (_, _) => const ShellScreen(initialTab: 1),
        ),
        GoRoute(
          path: AppRoutes.drawings,
          builder: (_, _) => const ShellScreen(initialTab: 2),
        ),
        GoRoute(
          path: AppRoutes.maintenance,
          builder: (_, _) => const ShellScreen(initialTab: 3),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const ShellScreen(initialTab: 4),
        ),
        GoRoute(
          path: AppRoutes.workOrders,
          builder: (_, _) => const ShellScreen(initialTab: 2),
        ),
        // Modal / detail screens — stack on top of the shell.
        GoRoute(
          path: AppRoutes.createComplaint,
          builder: (_, _) => const CreateComplaintScreen(),
        ),
        GoRoute(
          path: AppRoutes.complaintDetailPattern,
          builder: (_, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return ComplaintDetailScreen(complaintId: id);
          },
        ),
        GoRoute(
          path: AppRoutes.drawingViewerPattern,
          builder: (_, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            // extra: {'fileType': 'pdf', 'drawingNumber': 'MIOM-EL-001'}
            final extra = state.extra as Map<String, dynamic>?;
            return DrawingViewerScreen(
              drawingId: id,
              fileType: extra?['fileType'] as String? ?? 'pdf',
              drawingNumber: extra?['drawingNumber'] as String? ?? '',
            );
          },
        ),
        GoRoute(
          path: AppRoutes.maintenanceDetailPattern,
          builder: (_, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return MaintenanceDetailScreen(id: id);
          },
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const NotificationsScreen(),
        ),
      ],
    );

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider();
    ApiClient.instance.onUnauthorized = () => _auth.onSessionExpired();
    _router = _buildRouter(_auth);
    // Let push-notification taps deep-link through this router.
    PushService.attachRouter(_router);
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => ComplaintProvider()),
        ChangeNotifierProvider(create: (_) => DrawingProvider()),
        ChangeNotifierProvider(create: (_) => MaintenanceProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => WorkOrderProvider()),
        ChangeNotifierProvider<SyncQueue>.value(value: SyncQueue.instance),
      ],
      child: MaterialApp.router(
        title: 'MIOM Electrical',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
      ),
    );
  }
}
