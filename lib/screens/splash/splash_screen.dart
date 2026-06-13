import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/pin_service.dart';
import '../../core/services/push_service.dart';
import '../../core/services/sync_queue.dart';
import '../../core/utils/startup_trace.dart';
import '../../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _fade = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  // Hard ceiling on the whole startup decision. The only awaits before
  // navigation are flutter_secure_storage reads (token / PIN / biometric flags),
  // which can stall on some physical devices (cold Android Keystore) and would
  // otherwise hang the splash forever → ANR. This watchdog guarantees we ALWAYS
  // navigate within this budget; on timeout we fall through to the login screen.
  static const Duration _bootBudget = Duration(seconds: 10);

  Future<void> _boot() async {
    traceStartup('splash _boot start');
    bootLog('boot start');
    setState(() => _fade = 1);

    String dest;
    try {
      dest = await _decideDestination().timeout(
        _bootBudget,
        onTimeout: () {
          bootLog('WATCHDOG: startup exceeded ${_bootBudget.inSeconds}s → login');
          return AppRoutes.login;
        },
      );
    } catch (e) {
      // Never let a startup failure trap the user on the splash.
      bootLog('boot error: $e → login');
      dest = AppRoutes.login;
    }

    if (!mounted) return;
    traceStartup('navigate → $dest');
    bootLog('navigate → $dest');
    context.go(dest);

    // Start heavy background services ONLY after navigation, so OneSignal init
    // and offline-cache loading never compete with the startup/auth path.
    if (!mounted) return;
    _startBackgroundServices(context.read<AuthProvider>().isLoggedIn);
  }

  /// Resolves the first route. Each secure-storage read is individually
  /// timeout-guarded with a safe default, so a single slow Keystore call can't
  /// wedge boot; the outer [_bootBudget] is the absolute backstop.
  Future<String> _decideDestination() async {
    final auth = context.read<AuthProvider>();
    bootLog('auth.init start');
    await auth.init().timeout(
      const Duration(seconds: 8),
      onTimeout: () => bootLog('auth.init TIMEOUT (8s)'),
    );
    bootLog('auth.init done (loggedIn=${auth.isLoggedIn})');
    traceStartup('auth.init done (loggedIn=${auth.isLoggedIn})');
    if (!auth.isLoggedIn) return AppRoutes.login;

    // Decide lock routing from FAST secure-storage flags only. The biometric
    // availability check (a slow local_auth platform call) and the actual
    // prompt happen on the Lock screen, off the startup critical path.
    // PIN + biometric flags are independent reads → fetch in PARALLEL to halve
    // the platform round-trips on the startup path.
    bootLog('lock-flags read start');
    final flags = await Future.wait([
      PinService.isSet().timeout(const Duration(seconds: 3), onTimeout: () => false),
      BiometricService.isEnabled().timeout(const Duration(seconds: 3), onTimeout: () => false),
    ]);
    bootLog('lock-flags read done (pin=${flags[0]} bio=${flags[1]})');
    return (flags[0] || flags[1]) ? AppRoutes.lock : AppRoutes.home;
  }

  void _startBackgroundServices(bool loggedIn) {
    PushService.init().then((_) {
      if (loggedIn) PushService.registerWithBackend();
    });
    SyncQueue.instance.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: AnimatedOpacity(
        duration: const Duration(milliseconds: 600),
        opacity: _fade,
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.1,
              colors: [Color(0xFF0F2A4A), AppColors.bg0],
              stops: [0, 0.7],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Logo(),
                  const SizedBox(height: 8),
                  const Text(
                    'SAIL',
                    style: TextStyle(
                      color: AppColors.t1,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'ELECTRICAL DEPARTMENT',
                    style: TextStyle(
                      color: AppColors.t2,
                      fontSize: 12,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Meghahatuburu Iron Ore Mine',
                    style: TextStyle(
                      color: AppColors.t3,
                      fontSize: 11,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 56),
                  const _PulsingDots(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Official SAIL logo (white mark) on the dark splash background.
    return Image.asset(
      'assets/icon/sail_logo_white.png',
      width: 96,
      height: 96,
      // Source PNG is 550×550; decode at display size (≈3x dpr) instead of full
      // res so the first frame doesn't raster a 1.2 MB bitmap.
      cacheWidth: 288,
      cacheHeight: 288,
      filterQuality: FilterQuality.high,
    );
  }
}

class _PulsingDots extends StatefulWidget {
  const _PulsingDots();
  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots>
    with TickerProviderStateMixin {
  late final List<AnimationController> _ctrls;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(3, (i) {
      final c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 800),
      );
      Future.delayed(Duration(milliseconds: i * 250), () {
        if (mounted) c.repeat(reverse: true);
      });
      return c;
    });
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: AnimatedBuilder(
            animation: _ctrls[i],
            builder: (_, _) {
              final t = _ctrls[i].value;
              return Opacity(
                opacity: 0.3 + (t * 0.7),
                child: Transform.scale(
                  scale: 0.8 + (t * 0.4),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == 0 ? AppColors.orange : AppColors.bg3,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
