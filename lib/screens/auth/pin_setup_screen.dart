import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/pin_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pin_pad.dart';

/// Shown once after a fresh login (gated by AuthProvider.needsPinSetup) to let
/// the user create a 6-digit quick-unlock PIN, then optionally enable biometrics.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});
  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

enum _Step { enter, confirm }

class _PinSetupScreenState extends State<PinSetupScreen> {
  _Step _step = _Step.enter;
  String _first = '';
  String _value = '';
  bool _error = false;
  bool _busy = false;

  void _onChanged(String v) => setState(() {
        _value = v;
        _error = false;
      });

  Future<void> _onCompleted(String v) async {
    if (_step == _Step.enter) {
      setState(() {
        _first = v;
        _value = '';
        _step = _Step.confirm;
      });
      return;
    }
    // Confirm step
    if (v != _first) {
      setState(() {
        _error = true;
        _value = '';
        _step = _Step.enter;
        _first = '';
      });
      _toast('PINs did not match — try again');
      return;
    }
    setState(() => _busy = true);
    final ok = await PinService.setPin(v);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _value = '';
        _step = _Step.enter;
        _first = '';
      });
      _toast('Could not save PIN');
      return;
    }
    await _maybeEnableBiometric();
    if (!mounted) return;
    _finish();
  }

  Future<void> _maybeEnableBiometric() async {
    final available = await BiometricService.isAvailable();
    if (!available || !mounted) return;
    final enable = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg2,
        title: const Text('Enable biometric unlock?',
            style: TextStyle(color: AppColors.t1, fontSize: 16)),
        content: const Text(
          'Use your fingerprint or face to unlock the app, with your PIN as a fallback.',
          style: TextStyle(color: AppColors.t2, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Not now')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );
    if (enable == true) await BiometricService.setEnabled(true);
  }

  void _skip() {
    _toast('You can set a PIN later in Profile › Security');
    _finish();
  }

  void _finish() {
    context.read<AuthProvider>().completePinSetup();
    context.go(AppRoutes.home);
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(m), backgroundColor: AppColors.bg3),
      );

  @override
  Widget build(BuildContext context) {
    final title = _step == _Step.enter ? 'Create a PIN' : 'Confirm your PIN';
    final subtitle = _step == _Step.enter
        ? 'Set a 6-digit PIN for quick, secure access.'
        : 'Re-enter the same 6 digits to confirm.';
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),
            const Icon(Icons.lock_outline, color: AppColors.orange, size: 36),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    color: AppColors.t1,
                    fontSize: 20,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.t2, fontSize: 13)),
            ),
            const Spacer(),
            if (_busy)
              const CircularProgressIndicator(color: AppColors.orange)
            else
              PinPad(
                value: _value,
                onChanged: _onChanged,
                onCompleted: _onCompleted,
                error: _error,
              ),
            const Spacer(),
            TextButton(
              onPressed: _busy ? null : _skip,
              child: const Text('Set up later',
                  style: TextStyle(color: AppColors.t3)),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
