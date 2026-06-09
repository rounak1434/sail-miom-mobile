import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/pin_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pin_pad.dart';

/// App-launch unlock for an existing session. Tries biometrics first (if
/// enabled + available), then falls back to the PIN. Too many wrong PINs forces
/// a full re-login (which clears all local auth state).
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _value = '';
  bool _error = false;
  bool _pinSet = false;
  bool _biometricAvailable = false;
  String? _hint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    _pinSet = await PinService.isSet();
    final bioEnabled = await BiometricService.isEnabled();
    _biometricAvailable =
        bioEnabled ? await BiometricService.isAvailable() : false;
    if (!mounted) return;
    setState(() {});

    // Nothing configured → shouldn't normally happen; just enter.
    if (!_pinSet && !_biometricAvailable) {
      _enter();
      return;
    }
    if (_biometricAvailable) await _tryBiometric();
  }

  Future<void> _tryBiometric() async {
    final ok = await BiometricService.authenticate(reason: 'Unlock SAIL MIOM');
    if (!mounted) return;
    if (ok) {
      _enter();
    } else if (!_pinSet) {
      // Biometric is the only method and it failed → offer retry / sign out.
      setState(() => _hint = 'Biometric unlock cancelled');
    }
    // else: fall through to the PIN pad already on screen.
  }

  Future<void> _onCompleted(String pin) async {
    final result = await PinService.verify(pin);
    if (!mounted) return;
    switch (result) {
      case PinResult.ok:
        _enter();
      case PinResult.wrong:
        final left = await PinService.attemptsRemaining();
        if (!mounted) return;
        setState(() {
          _error = true;
          _value = '';
          _hint = 'Wrong PIN — $left attempt${left == 1 ? '' : 's'} left';
        });
      case PinResult.lockedOut:
        await _forceLogin();
    }
  }

  Future<void> _forceLogin() async {
    await context.read<AuthProvider>().logout(); // clears tokens + PIN
    if (mounted) context.go(AppRoutes.login);
  }

  void _enter() {
    if (mounted) context.go(AppRoutes.home);
  }

  Future<void> _signOut() async {
    await context.read<AuthProvider>().logout();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 48),
            const Icon(Icons.lock_outline, color: AppColors.orange, size: 36),
            const SizedBox(height: 14),
            const Text('Enter PIN to unlock',
                style: TextStyle(
                    color: AppColors.t1,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 18,
              child: Text(
                _hint ?? 'SAIL MIOM Electrical',
                style: TextStyle(
                    color: _error ? AppColors.red : AppColors.t3, fontSize: 12),
              ),
            ),
            const Spacer(),
            if (_pinSet)
              PinPad(
                value: _value,
                onChanged: (v) => setState(() {
                  _value = v;
                  _error = false;
                }),
                onCompleted: _onCompleted,
                onBiometric: _biometricAvailable ? _tryBiometric : null,
                error: _error,
              )
            else
              // Biometric-only mode: show a retry button.
              FilledButton.icon(
                onPressed: _tryBiometric,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  minimumSize: const Size(180, 46),
                ),
                icon: const Icon(Icons.fingerprint, size: 20),
                label: const Text('Unlock'),
              ),
            const Spacer(),
            TextButton(
              onPressed: _signOut,
              child:
                  const Text('Sign out', style: TextStyle(color: AppColors.t3)),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
