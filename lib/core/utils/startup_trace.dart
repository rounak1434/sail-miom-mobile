import 'package:flutter/foundation.dart';

/// Lightweight startup timing trace. Logs `STARTUP +<ms>: <tag>` in debug only,
/// measured from the first call. Used to profile the launch → login/lock/home
/// path. No-op in release builds.
final Stopwatch _sw = Stopwatch()..start();

void traceStartup(String tag) {
  if (kDebugMode) {
    debugPrint('STARTUP +${_sw.elapsedMilliseconds}ms: $tag');
  }
}

/// Release-SAFE boot log. Unlike [traceStartup] this also emits in release
/// builds (via dart:developer, visible in logcat) so a stuck launch / watchdog
/// timeout is diagnosable in production, not just debug.
void bootLog(String message) {
  // Use print (not developer.log) so the line surfaces in `adb logcat` for
  // RELEASE/AOT builds too — developer.log is a no-op without an attached VM
  // service, which is why release startup traces were invisible.
  // ignore: avoid_print
  print('STARTUP +${_sw.elapsedMilliseconds}ms: $message');
}
