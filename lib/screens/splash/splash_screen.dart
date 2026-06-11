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

  Future<void> _boot() async {
    traceStartup('splash _boot start');
    setState(() => _fade = 1);
    final auth = context.read<AuthProvider>();
    await auth.init();
    traceStartup('auth.init done (loggedIn=${auth.isLoggedIn})');
    if (!mounted) return;

    String dest;
    if (!auth.isLoggedIn) {
      dest = AppRoutes.login;
    } else {
      // Decide lock routing from FAST secure-storage flags only. The biometric
      // availability check (a slow local_auth platform call) and the actual
      // prompt happen on the Lock screen, off the startup critical path.
      final pinSet = await PinService.isSet();
      final bioEnabled = await BiometricService.isEnabled();
      dest = (pinSet || bioEnabled) ? AppRoutes.lock : AppRoutes.home;
    }
    traceStartup('navigate → $dest');
    if (!mounted) return;
    context.go(dest);

    // Start heavy background services ONLY after navigation, so OneSignal init
    // and offline-cache loading never compete with the startup/auth path.
    _startBackgroundServices(auth.isLoggedIn);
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
