import 'package:flutter/foundation.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../data/models/dashboard_stats.dart';

class DashboardProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  DashboardStats? _stats;

  bool get isLoading => _loading;
  String? get error => _error;
  DashboardStats? get stats => _stats;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_stats != null && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.dashboardStats);
      final data = resp.data as Map<String, dynamic>;
      final payload = (data['data'] ?? data) as Map<String, dynamic>;
      _stats = DashboardStats.fromJson(payload);
    } catch (e) {
      _error = extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
