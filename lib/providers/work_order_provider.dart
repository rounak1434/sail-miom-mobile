import 'package:flutter/foundation.dart';
import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/storage/local_cache.dart';
import '../data/models/work_order.dart';

const _cacheKey = 'cache_work_orders';

class WorkOrderProvider extends ChangeNotifier {
  List<WorkOrder> _workOrders = [];
  bool _loading = false;
  String? _error;
  int _total = 0;

  List<WorkOrder> get workOrders => _workOrders;
  bool get loading => _loading;
  String? get error => _error;
  int get total => _total;

  Future<void> fetchWorkOrders({Map<String, dynamic>? filters}) async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    // Serve cached data immediately for a snappy UI
    if (_workOrders.isEmpty) {
      final cached = await LocalCache.loadList(_cacheKey);
      if (cached.isNotEmpty) {
        _workOrders = cached.map((e) => WorkOrder.fromJson(e)).toList();
        notifyListeners();
      }
    }

    try {
      final resp = await ApiClient.instance.dio.get(
        ApiEndpoints.workOrders,
        queryParameters: filters,
      );
      final data = resp.data as Map<String, dynamic>;
      _workOrders = (data['data'] as List<dynamic>)
          .map((e) => WorkOrder.fromJson(e as Map<String, dynamic>))
          .toList();
      _total = data['total'] as int? ?? _workOrders.length;
      // Persist for offline use
      await LocalCache.saveList(
          _cacheKey, _workOrders.map((w) => w.toJson()).toList());
    } catch (e) {
      if (_workOrders.isEmpty) _error = extractError(e);
      // else: silently keep cached data — user stays productive offline
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
