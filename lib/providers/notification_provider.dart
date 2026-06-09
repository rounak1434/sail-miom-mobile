import 'package:flutter/foundation.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../data/models/notification.dart';

class NotificationProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  List<NotificationModel> _items = [];

  bool get isLoading => _loading;
  String? get error => _error;
  List<NotificationModel> get items => _items;
  int get unreadCount => _items.where((n) => !n.isRead).length;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_items.isNotEmpty && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.notifications);
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _items = list;
    } catch (e) {
      _error = extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(int id) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx < 0 || _items[idx].isRead) return;
    _items[idx] = _items[idx].copyWith(isRead: true);
    notifyListeners();
    try {
      await ApiClient.instance.dio.put(ApiEndpoints.notificationRead(id));
    } catch (_) {
      // Best-effort; UI already updated.
    }
  }

  Future<void> markAllAsRead() async {
    _items = _items.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    try {
      await ApiClient.instance.dio.put(ApiEndpoints.notificationsReadAll);
    } catch (_) {}
  }
}
