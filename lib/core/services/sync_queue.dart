import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_endpoints.dart';
import '../network/api_client.dart';
import '../storage/local_cache.dart';

/// A persistent queue of write actions performed while offline.
///
/// When a create/update fails purely because of connectivity, the action is
/// stored locally and replayed automatically once the device is back online
/// (on connectivity change, on app start, and right after enqueue in case the
/// failure was transient).
///
/// Supported actions:
///  - create_complaint            (JSON)
///  - update_complaint_status     (JSON)
///  - complete_maintenance        (multipart; photo file paths preserved)
///  - upload_complaint_attachments(multipart; photo file paths preserved)
class SyncQueue extends ChangeNotifier {
  SyncQueue._();
  static final SyncQueue instance = SyncQueue._();

  static const _key = 'offline_action_queue';

  List<Map<String, dynamic>> _items = [];
  bool _flushing = false;

  int get pendingCount => _items.length;
  bool get hasPending => _items.isNotEmpty;

  Future<void> init() async {
    _items = await LocalCache.loadList(_key);
    notifyListeners();
    // Replay whenever connectivity is (re)gained.
    Connectivity().onConnectivityChanged.listen((result) {
      final online = result.any((r) => r != ConnectivityResult.none);
      if (online) flush();
    });
    // Attempt once at startup (covers "was offline, reopened while online").
    flush();
  }

  Future<void> _persist() async {
    await LocalCache.saveList(_key, _items);
    notifyListeners();
  }

  /// Add an action to the queue and immediately try to flush.
  Future<void> enqueue(String kind, Map<String, dynamic> data) async {
    _items = [
      ..._items,
      {
        'kind': kind,
        'data': data,
        'queuedAt': DateTime.now().toIso8601String(),
      }
    ];
    await _persist();
    flush();
  }

  /// Replay queued actions in order. Stops on the first connectivity failure
  /// (keeps the item to retry later). Drops items the server rejects with a
  /// client error (4xx) so a bad action can't block the queue forever.
  Future<void> flush() async {
    if (_flushing || _items.isEmpty) return;
    _flushing = true;
    final remaining = <Map<String, dynamic>>[];
    var changed = false;

    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      try {
        await _replay(item);
        changed = true; // succeeded → drop from queue
      } on DioException catch (e) {
        if (isNetworkError(e)) {
          // Still offline — keep this and everything after it, preserve order.
          remaining.addAll(_items.sublist(i));
          break;
        }
        final code = e.response?.statusCode ?? 0;
        if (code >= 400 && code < 500) {
          // Permanent client error — discard so it doesn't wedge the queue.
          changed = true;
          debugPrint('SyncQueue dropped ${item['kind']} ($code): ${extractError(e)}');
        } else {
          // Server/unknown error — keep to retry.
          remaining.add(item);
        }
      } catch (e) {
        remaining.add(item);
        debugPrint('SyncQueue replay error: $e');
      }
    }

    _items = remaining;
    _flushing = false;
    if (changed) await _persist();
  }

  Future<void> _replay(Map<String, dynamic> item) async {
    final kind = item['kind'] as String;
    final data = (item['data'] as Map).cast<String, dynamic>();
    final dio = ApiClient.instance.dio;

    switch (kind) {
      case 'create_complaint':
        await dio.post(ApiEndpoints.complaints, data: data);
        break;
      case 'update_complaint_status':
        final id = data['id'] as int;
        await dio.put(
          ApiEndpoints.complaintStatus(id),
          data: {
            'status': data['status'],
            if (data['note'] != null) 'note': data['note'],
          },
        );
        break;
      case 'complete_maintenance':
        final id = data['id'] as int;
        final paths = (data['photoPaths'] as List?)?.cast<String>() ?? const [];
        final files = <MultipartFile>[];
        for (final p in paths) {
          if (File(p).existsSync()) {
            files.add(await MultipartFile.fromFile(p, filename: p.split('/').last));
          }
        }
        final form = FormData.fromMap({
          if (data['notes'] != null) 'notes': data['notes'],
          if (data['partsUsed'] != null) 'parts_used': data['partsUsed'],
          if (data['cost'] != null) 'cost': data['cost'].toString(),
          if (files.isNotEmpty) 'photos': files,
        });
        await dio.put(
          ApiEndpoints.maintenanceComplete(id),
          data: form,
          options: Options(contentType: 'multipart/form-data'),
        );
        break;
      case 'upload_complaint_attachments':
        final id = data['id'] as int;
        final paths = (data['photoPaths'] as List?)?.cast<String>() ?? const [];
        final files = <MultipartFile>[];
        for (final p in paths) {
          if (File(p).existsSync()) {
            files.add(await MultipartFile.fromFile(p, filename: p.split('/').last));
          }
        }
        if (files.isEmpty) break; // source files gone — nothing to send, drop it
        final form = FormData.fromMap({'files': files});
        await dio.post(
          ApiEndpoints.complaintAttachments(id),
          data: form,
          options: Options(contentType: 'multipart/form-data'),
        );
        break;
      default:
        // Unknown kind — drop silently by treating as success.
        debugPrint('SyncQueue: unknown action kind "$kind"');
    }
  }
}
