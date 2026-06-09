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
