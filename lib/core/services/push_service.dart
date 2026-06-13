import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../constants/api_endpoints.dart';
import '../network/api_client.dart';
import '../utils/startup_trace.dart';

/// Handles OneSignal push-notification setup, device registration, and
/// deep-linking when a notification is tapped.
///
/// Flow:
///  - [init] is called once at app start (SDK + permission + tap listener).
///  - [attachRouter] is called by the app once the GoRouter exists, so taps
///    that arrived before the UI was ready can be flushed.
///  - [registerWithBackend] is called after login (and on startup if already
///    logged in) to send this device's OneSignal subscription id to the backend.
///  - [unregister] is called on logout.
class PushService {
  /// Must match ONESIGNAL_APP_ID in the backend .env. Verified 2026-06-11
  /// against the OneSignal "SAIL_MIOM" app that the backend REST key owns.
  static const String oneSignalAppId =
      'e52ac36b-4023-49e1-b093-33909436193b';

  static bool _initialized = false;
  static bool _observerAttached = false;

  static GoRouter? _router;
  static String? _pendingRoute;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      bootLog('OneSignal init start');
      OneSignal.Debug.setLogLevel(OSLogLevel.none);
      OneSignal.initialize(oneSignalAppId);
      await OneSignal.Notifications.requestPermission(true);
      bootLog('OneSignal init done');

      // Deep-link when a notification is tapped.
      OneSignal.Notifications.addClickListener((event) {
        final route = _routeForData(event.notification.additionalData);
        if (route != null) _navigate(route);
      });
    } catch (e) {
      debugPrint('PushService.init error: $e');
    }
  }

  /// Called by the app once the router is built; flushes any tap that arrived
  /// while the app was still starting (e.g. launched from a terminated state).
  static void attachRouter(GoRouter router) {
    _router = router;
    final pending = _pendingRoute;
    if (pending != null) {
      _pendingRoute = null;
      // Defer to the next frame so the first route is in place first.
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigate(pending));
    }
  }

  /// Re-attempt a queued deep-link after a successful login (cold start that
  /// was redirected to the login screen first).
  static void flushPending() {
    final pending = _pendingRoute;
    if (pending != null && _router != null) {
      _pendingRoute = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigate(pending));
    }
  }

  /// Maps an OneSignal payload to an in-app route.
  /// Backend sends e.g. { complaintId: "12", type: "NEW_COMPLAINT_ASSIGNED" }.
  static String? _routeForData(Map<String, dynamic>? data) {
    if (data == null) return null;
    final complaintId = data['complaintId'];
    if (complaintId != null) {
      final id = int.tryParse(complaintId.toString());
      if (id != null) return '/complaints/$id';
    }
    final maintenanceId = data['maintenanceId'];
    if (maintenanceId != null) {
      final id = int.tryParse(maintenanceId.toString());
      if (id != null) return '/maintenance/$id';
    }
    // Fallback: open the notifications list so the tap isn't a dead end.
    return '/notifications';
  }

  static void _navigate(String route) {
    final router = _router;
    if (router == null) {
      // App not ready yet — remember it and flush once the router attaches.
      _pendingRoute = route;
      return;
    }
    try {
      router.push(route);
    } catch (e) {
      debugPrint('PushService._navigate error: $e');
    }
  }

  /// Sends the OneSignal subscription id to the backend. Safe to call multiple
  /// times. If the id isn't ready yet, attaches a one-time observer that
  /// registers as soon as the subscription becomes available.
  static Future<void> registerWithBackend() async {
    if (!_initialized) await init();
    final id = OneSignal.User.pushSubscription.id;
    if (id != null && id.isNotEmpty) {
      await _send(id);
      return;
    }
    if (_observerAttached) return;
    _observerAttached = true;
    OneSignal.User.pushSubscription.addObserver((state) {
      final newId = state.current.id;
      if (newId != null && newId.isNotEmpty) {
        _send(newId);
      }
    });
  }

  static Future<void> _send(String subscriptionId) async {
    try {
      await ApiClient.instance.dio.post(
        ApiEndpoints.pushToken,
        data: {'token': subscriptionId, 'device_id': subscriptionId},
      );
    } catch (e) {
      // Best-effort; backend may be unreachable. Will retry on next login.
      debugPrint('PushService.registerWithBackend error: $e');
    }
  }

  /// Clears the OneSignal identity on logout so a shared device doesn't keep
  /// receiving the previous user's notifications.
  static Future<void> unregister() async {
    try {
      OneSignal.logout();
    } catch (e) {
      debugPrint('PushService.unregister error: $e');
    }
  }
}
