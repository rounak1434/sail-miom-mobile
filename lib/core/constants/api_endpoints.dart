class ApiEndpoints {
  static const String login = '/api/auth/login';
  static const String googleAuth = '/api/auth/google';
  static const String logout = '/api/auth/logout';
  static const String refresh = '/api/auth/refresh';
  static const String changePassword = '/api/auth/change-password';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';

  static const String dashboardStats = '/api/dashboard/stats';

  static const String complaints = '/api/complaints';
  // PUBLIC, no-auth civilian guest complaint submission.
  static const String guestComplaint = '/api/complaints/guest';
  // PUBLIC, no-auth complaint tracking (complaint number + phone).
  static const String trackComplaint = '/api/complaints/track';
  static String complaint(int id) => '/api/complaints/$id';
  static String complaintStatus(int id) => '/api/complaints/$id/status';
  static String complaintAttachments(int id) => '/api/complaints/$id/attachments';
  static String complaintComments(int id) => '/api/complaints/$id/comments';
  static String complaintTimeline(int id) => '/api/complaints/$id/timeline';

  static const String drawings = '/api/drawings';
  static String drawing(int id) => '/api/drawings/$id';
  static String drawingDownload(int id) => '/api/drawings/$id/download';
  static const String drawingCategories = '/api/drawings/categories';
  static String drawingAnnotations(int id) => '/api/drawings/$id/annotations';
  static String drawingAnnotation(int id, int annotationId) =>
      '/api/drawings/$id/annotations/$annotationId';

  static const String maintenance = '/api/maintenance';
  static String maintenanceItem(int id) => '/api/maintenance/$id';
  static String maintenanceComplete(int id) => '/api/maintenance/$id/complete';
  static const String maintenanceUpcoming = '/api/maintenance/upcoming';

  static const String notifications = '/api/notifications';
  static String notificationRead(int id) => '/api/notifications/$id/read';
  static const String notificationsReadAll = '/api/notifications/read-all';
  // Backend route is /notifications/push-token (registers the OneSignal subscription id)
  static const String pushToken = '/api/notifications/push-token';

  static const String me = '/api/users/me';
  static const String myStats = '/api/users/me/stats';
  static const String locations = '/api/settings/locations';
  static const String installationTypes = '/api/settings/installation-types';
  static const String installations = '/api/settings/installations';

  static const String workOrders = '/api/work-orders';
  static String workOrder(int id) => '/api/work-orders/$id';
}
