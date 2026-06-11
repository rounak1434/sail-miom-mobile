import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/google_sign_in_button.dart';

/// Civilian (PUBLIC) self-registration. Phone required, email optional.
/// Creates an immediately-active PUBLIC account via /api/auth/register.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameCtrl.text,
      phoneNumber: _phoneCtrl.text,
      email: _emailCtrl.text,
      password: _pwdCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      context.go(AppRoutes.home);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.lastError ?? 'Registration failed'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  /// Civilian Google sign-up: asPublic:true → backend creates an
  /// immediately-active PUBLIC account (or logs in an existing one).
  Future<void> _googleSignUp() async {
    final auth = context.read<AuthProvider>();
    final outcome = await auth.loginWithGoogle(asPublic: true);
    if (!mounted) return;
    switch (outcome) {
      case GoogleSignInOutcome.success:
        context.go(AppRoutes.home);
      case GoogleSignInOutcome.notConfigured:
        _snack('Google Sign-In is not configured for this build.');
      case GoogleSignInOutcome.pending:
        // Shouldn't happen for a civilian (public:true is auto-active), but if an
        // existing internal account collides, surface the approval message.
        _snack(auth.lastError ?? 'This account is awaiting administrator approval.');
      case GoogleSignInOutcome.cancelled:
        break;
      case GoogleSignInOutcome.failed:
        _snack(auth.lastError ?? 'Google sign-up failed');
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.bg3),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        elevation: 0,
        foregroundColor: AppColors.t1,
        title: const Text('Create account', style: TextStyle(fontSize: 17)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'House Maintenance',
                  style: TextStyle(color: AppColors.t1, fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Register to raise and track maintenance requests for your home.',
                  style: TextStyle(color: AppColors.t2, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 24),
                _field(
                  controller: _nameCtrl,
                  label: 'Full name',
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                _field(
                  controller: _phoneCtrl,
                  label: 'Phone number',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Phone number is required';
                    if (t.length < 10) return 'Enter a valid phone number';
                    return null;
                  },
                ),
                _field(
                  controller: _emailCtrl,
                  label: 'Email (optional)',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null; // optional
                    if (!t.contains('@') || !t.contains('.')) return 'Enter a valid email';
                    return null;
                  },
                ),
                _field(
                  controller: _pwdCtrl,
                  label: 'Password',
                  obscure: _obscure,
                  suffix: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.t3, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (v) => (v == null || v.length < 8) ? 'Minimum 8 characters' : null,
                ),
                _field(
                  controller: _confirmCtrl,
                  label: 'Confirm password',
                  obscure: _obscure,
                  validator: (v) => (v != _pwdCtrl.text) ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 12),
                Consumer<AuthProvider>(
                  builder: (_, auth, _) => SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: auth.isLoading ? null : _submit,
                      child: auth.isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Create account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: const [
                    Expanded(child: Divider(color: AppColors.bg3)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('OR',
                          style: TextStyle(color: AppColors.t3, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    Expanded(child: Divider(color: AppColors.bg3)),
                  ],
                ),
                const SizedBox(height: 18),
                Consumer<AuthProvider>(
                  builder: (_, auth, _) => GoogleSignInButton(
                    label: 'Sign up with Google',
                    loading: auth.isLoading,
                    onPressed: auth.isLoading ? null : _googleSignUp,
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('Already have an account? Sign in',
                        style: TextStyle(color: AppColors.blue, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    bool obscure = false,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: const TextStyle(color: AppColors.t1, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.t3, fontSize: 14),
          filled: true,
          fillColor: AppColors.bg3,
          suffixIcon: suffix,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.orange),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.red),
          ),
        ),
      ),
    );
  }
}
