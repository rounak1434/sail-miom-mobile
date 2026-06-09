class DashboardStats {
  DashboardStats({
    this.openComplaints = 0,
    this.pendingMaintenance = 0,
    this.drawingsAccessed = 0,
    this.slaAdherence = 0,
    this.recentActivity = const [],
  });

  final int openComplaints;
  final int pendingMaintenance;
  final int drawingsAccessed;
  final double slaAdherence;
  final List<Map<String, dynamic>> recentActivity;

  factory DashboardStats.fromJson(Map<String, dynamic> j) {
    final activity = (j['recentActivity'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        const <Map<String, dynamic>>[];
    return DashboardStats(
      openComplaints: (j['openComplaints'] as num?)?.toInt() ?? 0,
      pendingMaintenance: (j['pendingMaintenance'] as num?)?.toInt() ?? 0,
      drawingsAccessed: (j['drawingsAccessed'] as num?)?.toInt() ?? 0,
      slaAdherence: (j['slaAdherence'] as num?)?.toDouble() ?? 0,
      recentActivity: activity,
    );
  }
}
