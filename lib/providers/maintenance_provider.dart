import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/services/sync_queue.dart';
import '../core/storage/local_cache.dart';
import '../data/models/maintenance.dart';

const _maintCacheKey = 'cache_maintenance';

class MaintenanceProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  List<MaintenanceModel> _items = [];
  String _statusFilter = 'ALL';

  bool get isLoading => _loading;
  String? get error => _error;
  List<MaintenanceModel> get items {
    if (_statusFilter == 'ALL') return _items;
    return _items.where((m) => m.status == _statusFilter).toList();
  }

  String get statusFilter => _statusFilter;

  void setStatusFilter(String s) {
    _statusFilter = s;
    notifyListeners();
  }

  // FIX #6: offline caching
  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_items.isNotEmpty && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();

    if (_items.isEmpty) {
      final cached = await LocalCache.loadList(_maintCacheKey);
      if (cached.isNotEmpty) {
        _items = cached.map((e) => MaintenanceModel.fromJson(e)).toList();
        notifyListeners();
      }
    }

    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.maintenance);
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => MaintenanceModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _items = list;
      await LocalCache.saveList(_maintCacheKey, list.map((m) => m.toJson()).toList());
    } catch (e) {
      if (_items.isEmpty) _error = extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // FIX #10: support photo upload when completing maintenance
  Future<bool> complete(
    int id, {
    String? notes,
    String? partsUsed,
    double? cost,
    List<File>? photos,
  }) async {
    try {
      final formData = FormData.fromMap({
        'notes': ?notes,
        'parts_used': ?partsUsed,
        if (cost != null) 'cost': cost.toString(),
        if (photos != null)
          'photos': await Future.wait(
            photos.map((f) => MultipartFile.fromFile(f.path,
                filename: f.path.split('/').last)),
          ),
      });

      await ApiClient.instance.dio.put(
        ApiEndpoints.maintenanceComplete(id),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      await load(force: true);
      return true;
    } on DioException catch (e) {
      // Offline → queue (photo file paths are preserved on disk) and mark done locally.
      if (isNetworkError(e)) {
        await SyncQueue.instance.enqueue('complete_maintenance', {
          'id': id,
          'notes': ?notes,
          'partsUsed': ?partsUsed,
          'cost': ?cost,
          if (photos != null) 'photoPaths': photos.map((f) => f.path).toList(),
        });
        _items = _items.map((m) {
          if (m.id != id) return m;
          final j = m.toJson();
          j['status'] = 'COMPLETED';
          return MaintenanceModel.fromJson(j);
        }).toList();
        notifyListeners();
        return true;
      }
      _error = extractError(e);
      notifyListeners();
      return false;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return false;
    }
  }
}
