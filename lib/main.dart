import 'package:flutter/material.dart';

import 'app.dart';
import 'core/utils/startup_trace.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  traceStartup('binding ready');
  // Render the UI immediately. Heavy background services (OneSignal push,
  // offline-sync cache) are started by the splash AFTER auth init + navigation,
  // so they never block the first frame OR contend with the secure-storage
  // reads on the startup/auth path. (Previously awaited here → ~2.4s freeze on
  // the native splash + the notification-permission dialog blocked launch.)
  runApp(const MyApp());
  traceStartup('runApp called');
}
