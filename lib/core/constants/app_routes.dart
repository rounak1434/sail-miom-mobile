class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String civilianGuest = '/civilian-complaint'; // no-login guest complaint
  static const String trackComplaint = '/track-complaint';   // no-login complaint tracking
  static const String createHouseComplaint = '/house-complaints/create';
  static const String pinSetup = '/pin-setup'; // first-login PIN onboarding
  static const String lock = '/lock';          // app-launch biometric/PIN unlock
  // The shell hosts the 5-tab UI (Home / Complaints / Drawings / Maint. / Profile).
  // Push routes below stack on top of the shell without the bottom nav.
  static const String home = '/home';

  static const String complaints = '/complaints'; // back-compat: opens shell
  static const String drawings = '/drawings';
  static const String maintenance = '/maintenance';
  static const String profile = '/profile';

  static const String createComplaint = '/complaints/create';
  static String complaintDetail(int id) => '/complaints/$id';
  static const String complaintDetailPattern = '/complaints/:id';
  static String drawingViewer(int id) => '/drawings/$id';
  static const String drawingViewerPattern = '/drawings/:id';
  static String maintenanceDetail(int id) => '/maintenance/$id';
  static const String maintenanceDetailPattern = '/maintenance/:id';
  static const String workOrders = '/work-orders';
  static const String notifications = '/notifications';

  // Back-compat for existing screens that still call /dashboard.
  static const String dashboard = home;
}
