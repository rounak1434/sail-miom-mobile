import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/services/sync_queue.dart';
import '../core/storage/local_cache.dart';
import '../data/models/complaint.dart';
import '../data/models/reference_data.dart';

const _cacheKey = 'cache_complaints';

class ComplaintProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  List<ComplaintModel> _items = [];
  String _statusFilter = 'ALL';
  String _query = '';

  // Reference data caches.
  List<LocationRef> _locations = [];
  List<InstallationTypeRef> _types = [];
  List<InstallationRef> _installations = [];

  bool get isLoading => _loading;
  String? get error => _error;
  List<ComplaintModel> get items => _filtered;
  String get statusFilter => _statusFilter;
  String get query => _query;
  List<LocationRef> get locations => _locations;
  List<InstallationTypeRef> get types => _types;
  List<InstallationRef> get installations => _installations;

  List<ComplaintModel> get _filtered {
    return _items.where((c) {
      final passStatus = _statusFilter == 'ALL' || c.status == _statusFilter;
      final q = _query.trim().toLowerCase();
      final passQuery =
          q.isEmpty ||
          c.title.toLowerCase().contains(q) ||
          c.complaintNumber.toLowerCase().contains(q) ||
          c.locationName.toLowerCase().contains(q);
      return passStatus && passQuery;
    }).toList();
  }

  void setStatusFilter(String s) {
    _statusFilter = s;
    notifyListeners();
  }

  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  // FIX #6: load from cache first, then refresh from API
  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_items.isNotEmpty && !force) return;
    _loading = true;
    _error = null;
    notifyListeners();

    // Show cached data immediately while fetching
    if (_items.isEmpty) {
      final cached = await LocalCache.loadList(_cacheKey);
      if (cached.isNotEmpty) {
        _items = cached.map((e) => ComplaintModel.fromJson(e)).toList();
        notifyListeners();
      }
    }

    try {
      final resp = await ApiClient.instance.dio.get(
        ApiEndpoints.complaints,
        queryParameters: {'page': 1, 'limit': 100},
      );
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => ComplaintModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _items = list;
      // Persist to cache for offline use
      await LocalCache.saveList(
        _cacheKey,
        list.map((c) => c.toJson()).toList(),
      );
    } catch (e) {
      // If network fails but we have cached data, stay silent — cached data is shown
      if (_items.isEmpty) _error = extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<ComplaintModel?> getDetail(int id) async {
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.complaint(id));
      final body = resp.data as Map<String, dynamic>;
      final payload =
          (body['complaint'] ?? body['data'] ?? body) as Map<String, dynamic>;
      return ComplaintModel.fromJson(payload);
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return null;
    }
  }

  Future<ComplaintModel?> create({
    required String title,
    required String description,
    required String priority,
    required int locationId,
    required int installationTypeId,
    int? installationId,
    bool safetyConcern = false,
    String? safetyDescription,
    String? estimatedDowntime,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'description': description,
      'priority': priority,
      'locationId': locationId,
      'installationTypeId': installationTypeId,
      'installationId': ?installationId,
      'safetyConcern': safetyConcern,
      'safetyDescription': ?safetyDescription,
      'estimatedDowntime': ?estimatedDowntime,
    };
    try {
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.complaints,
        data: data,
      );
      final body = resp.data as Map<String, dynamic>;
      final payload =
          (body['complaint'] ?? body['data'] ?? body) as Map<String, dynamic>;
      final c = ComplaintModel.fromJson(payload);
      _items = [c, ..._items];
      notifyListeners();
      return c;
    } on DioException catch (e) {
      // Offline → queue the action and show an optimistic local entry.
      if (isNetworkError(e)) {
        await SyncQueue.instance.enqueue('create_complaint', data);
        String locName = '';
        for (final l in _locations) {
          if (l.id == locationId) {
            locName = l.name;
            break;
          }
        }
        String typeName = '';
        for (final t in _types) {
          if (t.id == installationTypeId) {
            typeName = t.name;
            break;
          }
        }
        final optimistic = ComplaintModel.fromJson({
          'id': 0, // 0 marks a not-yet-synced complaint
          'complaintNumber': 'Pending sync',
          'title': title,
          'description': description,
          'priority': priority,
          'status': 'OPEN',
          'locationId': locationId,
          'location': {'name': locName},
          'installationTypeId': installationTypeId,
          'installationType': {'name': typeName},
          'safetyConcern': safetyConcern,
          'safetyDescription': safetyDescription,
          'estimatedDowntime': estimatedDowntime,
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        });
        _items = [optimistic, ..._items];
        notifyListeners();
        return optimistic;
      }
      _error = extractError(e);
      notifyListeners();
      return null;
    }
  }

  /// Civilian (PUBLIC) house-maintenance complaint. No SAIL location/installation —
  /// carries the resident's address/contact. The backend sets source=HOUSE from
  /// the authenticated PUBLIC role; these fields are just the house details.
  Future<ComplaintModel?> createHouse({
    required String title,
    required String description,
    required String priority,
    required String address,
    String? houseOwnerName,
    String? houseOwnerPhone,
    String? landmark,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'description': description,
      'priority': priority,
      'address': address,
      if (houseOwnerName != null && houseOwnerName.isNotEmpty) 'houseOwnerName': houseOwnerName,
      if (houseOwnerPhone != null && houseOwnerPhone.isNotEmpty) 'houseOwnerPhone': houseOwnerPhone,
      if (landmark != null && landmark.isNotEmpty) 'landmark': landmark,
    };
    try {
      final resp = await ApiClient.instance.dio.post(ApiEndpoints.complaints, data: data);
      final body = resp.data as Map<String, dynamic>;
      final payload = (body['complaint'] ?? body['data'] ?? body) as Map<String, dynamic>;
      final c = ComplaintModel.fromJson(payload);
      _items = [c, ..._items];
      notifyListeners();
      return c;
    } on DioException catch (e) {
      if (isNetworkError(e)) {
        await SyncQueue.instance.enqueue('create_complaint', data);
        final optimistic = ComplaintModel.fromJson({
          'id': 0,
          'complaintNumber': 'Pending sync',
          'title': title,
          'description': description,
          'priority': priority,
          'status': 'OPEN',
          'source': 'HOUSE',
          'address': address,
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        });
        _items = [optimistic, ..._items];
        notifyListeners();
        return optimistic;
      }
      _error = extractError(e);
      notifyListeners();
      return null;
    }
  }

  /// Civilian GUEST complaint — no login, no account. Posts the guest's contact
  /// details + issue to the public endpoint and returns the reference number to
  /// show the guest (there is no in-app tracking for guests). Returns null on
  /// failure with [error] set. No offline queue — a guest has no session to replay.
  Future<String?> createGuest({
    required String name,
    required String phone,
    required String address,
    String? email,
    required String title,
    required String description,
    required String priority,
    String? landmark,
  }) async {
    _error = null;
    final data = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'title': title.trim(),
      'description': description.trim(),
      'priority': priority,
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (landmark != null && landmark.trim().isNotEmpty) 'landmark': landmark.trim(),
    };
    try {
      final resp = await ApiClient.instance.dio.post(ApiEndpoints.guestComplaint, data: data);
      final body = resp.data as Map<String, dynamic>;
      final payload = (body['data'] ?? body) as Map<String, dynamic>;
      final ref = (payload['referenceNumber'] ?? payload['complaintNumber'])?.toString();
      if (body['success'] == false || ref == null) {
        _error = body['message'] as String? ?? 'Could not submit complaint';
        notifyListeners();
        return null;
      }
      return ref;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return null;
    }
  }

  /// Public complaint tracking — no login. Returns the complaint detail map on
  /// success (number, status, priority, category, dates, assignedRole/User,
  /// description, timeline) or null with [error] set (404 = wrong number/phone).
  Future<Map<String, dynamic>?> trackComplaint({
    required String complaintNumber,
    required String phone,
  }) async {
    _error = null;
    try {
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.trackComplaint,
        data: {'complaintNumber': complaintNumber.trim(), 'phone': phone.trim()},
      );
      final body = resp.data as Map<String, dynamic>;
      if (body['success'] == true && body['data'] != null) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
      _error = body['message'] as String? ?? 'Complaint not found';
      return null;
    } on DioException catch (e) {
      final data = e.response?.data;
      _error = (data is Map && data['message'] is String)
          ? data['message'] as String
          : extractError(e);
      return null;
    } catch (e) {
      _error = extractError(e);
      return null;
    }
  }

  void _setStatusLocally(int id, String status) {
    _items = _items.map((c) {
      if (c.id != id) return c;
      return ComplaintModel(
        id: c.id,
        complaintNumber: c.complaintNumber,
        title: c.title,
        description: c.description,
        priority: c.priority,
        status: status,
        locationId: c.locationId,
        locationName: c.locationName,
        installationTypeId: c.installationTypeId,
        installationTypeName: c.installationTypeName,
        installationId: c.installationId,
        installationName: c.installationName,
        safetyConcern: c.safetyConcern,
        safetyDescription: c.safetyDescription,
        estimatedDowntime: c.estimatedDowntime,
        raisedById: c.raisedById,
        raisedByName: c.raisedByName,
        assignedToId: c.assignedToId,
        assignedToName: c.assignedToName,
        slaDeadline: c.slaDeadline,
        isSlaBreached: c.isSlaBreached,
        attachments: c.attachments,
        createdAt: c.createdAt,
        updatedAt: DateTime.now(),
      );
    }).toList();
  }

  Future<bool> updateStatus(int id, String status, {String? note}) async {
    try {
      await ApiClient.instance.dio.put(
        ApiEndpoints.complaintStatus(id),
        data: {'status': status, 'note': ?note},
      );
      _setStatusLocally(id, status);
      notifyListeners();
      return true;
    } on DioException catch (e) {
      // Offline → queue and update locally so the UI reflects the change.
      if (isNetworkError(e)) {
        await SyncQueue.instance.enqueue('update_complaint_status', {
          'id': id,
          'status': status,
          'note': ?note,
        });
        _setStatusLocally(id, status);
        notifyListeners();
        return true;
      }
      _error = extractError(e);
      notifyListeners();
      return false;
    }
  }

  /// Outcome of an attachment upload so callers can tell success from a queued
  /// (offline) upload from an outright failure.
  /// - `uploaded`: created attachments returned by the server
  /// - `queued`:   no connectivity — saved to the offline queue, will retry
  /// - `failed`:   a real error (returns null-equivalent)
  Future<AttachmentUploadResult> uploadAttachments(
    int complaintId,
    List<File> files,
  ) async {
    if (files.isEmpty) return AttachmentUploadResult.uploaded(const []);
    try {
      final form = FormData.fromMap({
        'files': await Future.wait(
          files.map((f) => MultipartFile.fromFile(
                f.path,
                filename: f.path.split('/').last,
              )),
        ),
      });
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.complaintAttachments(complaintId),
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      final body = resp.data as Map<String, dynamic>;
      final list = (body['data'] as List? ?? const [])
          .map((e) => AttachmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return AttachmentUploadResult.uploaded(list);
    } on DioException catch (e) {
      // Offline → queue the upload (file paths are preserved on disk) and replay
      // once connectivity returns. Only valid for synced complaints (id > 0).
      if (isNetworkError(e) && complaintId > 0) {
        await SyncQueue.instance.enqueue('upload_complaint_attachments', {
          'id': complaintId,
          'photoPaths': files.map((f) => f.path).toList(),
        });
        return AttachmentUploadResult.queued();
      }
      _error = extractError(e);
      notifyListeners();
      return AttachmentUploadResult.failed();
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return AttachmentUploadResult.failed();
    }
  }

  Future<bool> deleteAttachment(int complaintId, int attachmentId) async {
    try {
      await ApiClient.instance.dio
          .delete('${ApiEndpoints.complaintAttachments(complaintId)}/$attachmentId');
      return true;
    } catch (e) {
      _error = extractError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> loadReferenceData() async {
    try {
      final responses = await Future.wait([
        ApiClient.instance.dio.get(ApiEndpoints.locations),
        ApiClient.instance.dio.get(ApiEndpoints.installationTypes),
        ApiClient.instance.dio.get(ApiEndpoints.installations),
      ]);
      _locations = _unwrapList(
        responses[0].data,
      ).map((e) => LocationRef.fromJson(e as Map<String, dynamic>)).toList();
      _types = _unwrapList(responses[1].data)
          .map((e) => InstallationTypeRef.fromJson(e as Map<String, dynamic>))
          .toList();
      _installations = _unwrapList(responses[2].data)
          .map((e) => InstallationRef.fromJson(e as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      // Reference data is optional — silently degrade.
      debugPrint('Reference data load failed: $e');
    }
  }

  // The settings endpoints return {success, data:[...]}, but tolerate a bare
  // list too so a future API change won't blank out the dropdowns again.
  List _unwrapList(dynamic body) {
    if (body is List) return body;
    if (body is Map && body['data'] is List) return body['data'] as List;
    return const [];
  }
}

enum AttachmentUploadStatus { uploaded, queued, failed }

class AttachmentUploadResult {
  const AttachmentUploadResult._(this.status, this.attachments);
  final AttachmentUploadStatus status;
  final List<AttachmentModel> attachments;

  factory AttachmentUploadResult.uploaded(List<AttachmentModel> a) =>
      AttachmentUploadResult._(AttachmentUploadStatus.uploaded, a);
  factory AttachmentUploadResult.queued() =>
      const AttachmentUploadResult._(AttachmentUploadStatus.queued, []);
  factory AttachmentUploadResult.failed() =>
      const AttachmentUploadResult._(AttachmentUploadStatus.failed, []);

  bool get isSuccess => status != AttachmentUploadStatus.failed;
}
