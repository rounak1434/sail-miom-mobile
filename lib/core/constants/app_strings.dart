class AppStrings {
  static const String appName = 'MIOM Electrical';
  static const String department = 'Electrical Department';
  static const String organization = 'SAIL MIOM';

  static const List<String> priorities = ['CRITICAL', 'HIGH', 'MEDIUM', 'LOW'];
  static const List<String> statuses = ['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED'];
  static const List<String> maintenanceTypes = [
    'MONTHLY',
    'QUARTERLY',
    'HALF_YEARLY',
    'YEARLY',
  ];

  static String prettyEnum(String s) =>
      s.toLowerCase().split('_').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
}
