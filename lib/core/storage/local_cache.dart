import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Simple JSON cache backed by SharedPreferences.
/// Used for offline fallback across complaints, maintenance, drawings.
class LocalCache {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> _get() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Save a list of JSON-serialisable objects under [key].
  static Future<void> saveList(String key, List<Map<String, dynamic>> items) async {
    final prefs = await _get();
    await prefs.setString(key, jsonEncode(items));
  }

  /// Load a previously saved list. Returns empty list if nothing cached.
  static Future<List<Map<String, dynamic>>> loadList(String key) async {
    final prefs = await _get();
    final raw = prefs.getString(key);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return const [];
    }
  }

  /// Save a single JSON object under [key].
  static Future<void> saveMap(String key, Map<String, dynamic> data) async {
    final prefs = await _get();
    await prefs.setString(key, jsonEncode(data));
  }

  /// Load a previously saved map.
  static Future<Map<String, dynamic>?> loadMap(String key) async {
    final prefs = await _get();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ─── Bookmark helpers ─────────────────────────────────────────────────────

  static const _bookmarksKey = 'drawing_bookmarks';

  static Future<Set<int>> loadBookmarks() async {
    final prefs = await _get();
    final list = prefs.getStringList(_bookmarksKey) ?? [];
    return list.map((s) => int.tryParse(s) ?? -1).where((i) => i >= 0).toSet();
  }

  static Future<void> toggleBookmark(int drawingId) async {
    final prefs = await _get();
    final bookmarks = await loadBookmarks();
    if (bookmarks.contains(drawingId)) {
      bookmarks.remove(drawingId);
    } else {
      bookmarks.add(drawingId);
    }
    await prefs.setStringList(_bookmarksKey, bookmarks.map((i) => '$i').toList());
  }

  static Future<bool> isBookmarked(int drawingId) async {
    final bookmarks = await loadBookmarks();
    return bookmarks.contains(drawingId);
  }

  // ─── Downloaded-drawing TTL (time-limited offline access) ─────────────────

  static String _downloadedAtKey(String drawingId) =>
      'drawing_downloaded_at_$drawingId';

  /// Record when a drawing PDF was downloaded (so it can later be expired).
  static Future<void> markDrawingDownloaded(int drawingId) async {
    final prefs = await _get();
    await prefs.setString(
      _downloadedAtKey('$drawingId'),
      DateTime.now().toIso8601String(),
    );
  }

  /// Returns [filePath] if the cached PDF is still within the TTL; otherwise
  /// deletes the file, removes its timestamp, and returns null (forces a
  /// re-download — and therefore a re-authenticated, re-signed access).
  static Future<String?> checkAndExpireDrawing(
    String drawingId,
    String filePath,
  ) async {
    final prefs = await _get();
    final raw = prefs.getString(_downloadedAtKey(drawingId));
    if (raw != null) {
      final downloadedAt = DateTime.tryParse(raw);
      if (downloadedAt != null &&
          DateTime.now().difference(downloadedAt).inDays >= kDrawingCacheTTLDays) {
        try {
          final f = File(filePath);
          if (f.existsSync()) f.deleteSync();
        } catch (_) {/* best-effort */}
        await prefs.remove(_downloadedAtKey(drawingId));
        return null;
      }
    }
    return filePath;
  }

  /// Remove every 'drawing_downloaded_at_*' timestamp key (used on logout).
  static Future<void> clearAllDrawingDownloadTimestamps() async {
    final prefs = await _get();
    final keys = prefs
        .getKeys()
        .where((k) => k.startsWith('drawing_downloaded_at_'))
        .toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }

  // ─── Drawing annotation notes ─────────────────────────────────────────────

  static String _noteKey(int drawingId) => 'drawing_note_$drawingId';

  static Future<String?> loadNote(int drawingId) async {
    final prefs = await _get();
    return prefs.getString(_noteKey(drawingId));
  }

  static Future<void> saveNote(int drawingId, String note) async {
    final prefs = await _get();
    if (note.trim().isEmpty) {
      await prefs.remove(_noteKey(drawingId));
    } else {
      await prefs.setString(_noteKey(drawingId), note.trim());
    }
  }
}
