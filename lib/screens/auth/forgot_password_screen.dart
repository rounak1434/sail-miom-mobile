import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';

/// Email-based password reset request. Submitting emails a reset link (handled
/// on the web portal) to the address if a local account exists. The backend
/// never reveals whether the email matched, so we always show the same notice.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.requestPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.lastError ?? 'Could not send reset email'), backgroundColor: AppColors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        elevation: 0,
        foregroundColor: AppColors.t1,
        title: const Text('Reset password', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: _sent ? _sentView() : _formView(),
        ),
      ),
    );
  }

  Widget _formView() => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter the email on your account and we will send you a link to reset your password.',
              style: TextStyle(color: AppColors.t2, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _emailCtrl,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: AppColors.t1, fontSize: 15),
              decoration: const InputDecoration(hintText: 'Email address'),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Email is required';
                return s.contains('@') ? null : 'Enter a valid email';
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 18),
            Consumer<AuthProvider>(
              builder: (_, auth, _) => FilledButton(
                onPressed: auth.isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: AppColors.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: auth.isLoading
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Send reset link', style: TextStyle(fontSize: 15)),
              ),
            ),
          ],
        ),
      );

  Widget _sentView() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          const Icon(Icons.mark_email_read_outlined, color: AppColors.green, size: 56),
          const SizedBox(height: 16),
          const Text(
            'Check your email',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.t1, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            'If an account exists for ${_emailCtrl.text.trim()}, a password reset link is on its way. '
            'Open it on the web portal to set a new password. The link expires in 30 minutes.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.t2, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.pop(),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: AppColors.orange,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Back to sign in', style: TextStyle(fontSize: 15)),
          ),
        ],
      );
}
