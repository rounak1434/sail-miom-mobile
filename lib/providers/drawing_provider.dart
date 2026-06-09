import 'dart:io';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/storage/local_cache.dart';
import '../data/models/drawing.dart';
import '../data/models/drawing_annotation.dart';

const _drawingsCacheKey = 'cache_drawings';

class DrawingProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  List<DrawingModel> _items = [];
  String _query = '';
  String _typeFilter = 'ALL';
  final Map<int, double> _downloadProgress = {};

  bool get isLoading => _loading;
  String? get error => _error;
  List<DrawingModel> get items => _filtered;
  String get query => _query;
  String get typeFilter => _typeFilter;
  Map<int, double> get downloadProgress => _downloadProgress;

  List<DrawingModel> get _filtered {
    return _items.where((d) {
      final q = _query.trim().toLowerCase();
      final passQ = q.isEmpty ||
          d.title.toLowerCase().contains(q) ||
          d.drawingNumber.toLowerCase().contains(q);
      final passT = _typeFilter == 'ALL' || d.type == _typeFilter;
      return passQ && passT;
    }).toList();
  }

  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  void setTypeFilter(String t) {
    _typeFilter = t;
    notifyListeners();
  }

  // FIX #6: offline caching for drawings list
  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_items.isNotEmpty && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();

    if (_items.isEmpty) {
      final cached = await LocalCache.loadList(_drawingsCacheKey);
      if (cached.isNotEmpty) {
        _items = cached.map((e) => DrawingModel.fromJson(e)).toList();
        notifyListeners();
      }
    }

    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.drawings);
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => DrawingModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _items = list;
      await LocalCache.saveList(_drawingsCacheKey, list.map((d) => d.toJson()).toList());
    } catch (e) {
      if (_items.isEmpty) _error = extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Returns a local file path of the downloaded PDF (or null on failure).
  Future<String?> downloadPdf(int id) async {
    try {
      final resp = await ApiClient.instance.dio.get(
        ApiEndpoints.drawingDownload(id),
      );
      final body = resp.data as Map<String, dynamic>;
      final url = (body['downloadUrl'] ?? body['url']) as String?;
      if (url == null) {
        _error = 'No download URL returned';
        notifyListeners();
        return null;
      }
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/drawing_$id.pdf';
      _downloadProgress[id] = 0;
      notifyListeners();
      await Dio().download(
        url,
        path,
        onReceiveProgress: (rcv, total) {
          if (total > 0) {
            _downloadProgress[id] = rcv / total;
            notifyListeners();
          }
        },
      );
      _downloadProgress.remove(id);
      // Stamp the download time so the TTL can expire it later.
      await LocalCache.markDrawingDownloaded(id);
      notifyListeners();
      return path;
    } catch (e) {
      _error = extractError(e);
      _downloadProgress.remove(id);
      notifyListeners();
      return null;
    }
  }

  /// Returns the signed download URL for a drawing (used for DWG open-with).
  Future<String?> getDownloadUrl(int id) async {
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.drawingDownload(id));
      final body = resp.data as Map<String, dynamic>;
      return (body['downloadUrl'] ?? body['url']) as String?;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return null;
    }
  }

  Future<String?> cachedPath(int id) async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/drawing_$id.pdf');
    if (!await f.exists()) return null;
    // Enforce the offline-access TTL: an expired file is deleted and treated as
    // not-cached, forcing a fresh (re-authenticated, re-signed) download.
    return LocalCache.checkAndExpireDrawing('$id', f.path);
  }

  // ─── On-PDF markup annotations (shared via backend) ───────────────────────
  final Map<int, List<DrawingAnnotation>> _annotations = {};
  bool _annotationsLoading = false;

  bool get annotationsLoading => _annotationsLoading;
  List<DrawingAnnotation> annotationsFor(int drawingId) =>
      _annotations[drawingId] ?? const [];

  /// Fetch all markup strokes for a drawing from the backend.
  Future<void> loadAnnotations(int drawingId) async {
    _annotationsLoading = true;
    notifyListeners();
    try {
      final resp = await ApiClient.instance.dio
          .get(ApiEndpoints.drawingAnnotations(drawingId));
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => DrawingAnnotation.fromJson(e as Map<String, dynamic>))
          .toList();
      _annotations[drawingId] = list;
    } catch (_) {
      // Offline / failure: keep whatever we already have (markup is best-effort).
    } finally {
      _annotationsLoading = false;
      notifyListeners();
    }
  }

  /// Persist one freehand stroke (normalised 0..1 points) to the backend.
  Future<bool> addAnnotation(
    int drawingId, {
    required int page,
    required String color,
    required double width,
    required List<Offset> points,
  }) async {
    try {
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.drawingAnnotations(drawingId),
        data: {
          'page': page,
          'type': 'stroke',
          'data': {
            'color': color,
            'width': width,
            'points': points.map((p) => [p.dx, p.dy]).toList(),
          },
        },
      );
      final created = DrawingAnnotation.fromJson(
          (resp.data['data']) as Map<String, dynamic>);
      (_annotations[drawingId] ??= []).add(created);
      notifyListeners();
      return true;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return false;
    }
  }

  /// Delete a markup stroke (author or admin only — enforced server-side).
  Future<bool> deleteAnnotation(int drawingId, int annotationId) async {
    try {
      await ApiClient.instance.dio
          .delete(ApiEndpoints.drawingAnnotation(drawingId, annotationId));
      _annotations[drawingId]?.removeWhere((a) => a.id == annotationId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return false;
    }
  }

  /// Deletes every downloaded drawing PDF and clears their TTL timestamps.
  /// Called on logout so a signed-out device keeps no offline drawings.
  static Future<void> purgeAllDownloadedDrawings() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (final entity in dir.listSync()) {
        if (entity is File) {
          final name = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          if (name.startsWith('drawing_') && name.endsWith('.pdf')) {
            try {
              entity.deleteSync();
            } catch (_) {/* best-effort */}
          }
        }
      }
    } catch (_) {/* best-effort */}
    await LocalCache.clearAllDrawingDownloadTimestamps();
  }
}
