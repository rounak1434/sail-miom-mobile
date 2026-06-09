import 'package:flutter/material.dart';

/// Google's official **dark-theme** "Sign in with Google" button.
///
/// Reusable + self-contained styling (no styles leak into the login screen):
/// near-black background, thin gray border, pill (stadium) shape, the official
/// multicolor "G" mark, white text, Material 3 ripple + hover overlay, and
/// `loading` / disabled states. Height is 52dp (≥ 48dp touch target).
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.label = 'Sign in with Google',
  });

  /// Tapped when enabled. Pass null to disable.
  final VoidCallback? onPressed;

  /// When true, shows a spinner in place of the logo and blocks taps.
  final bool loading;
  final String label;

  // Google brand palette + dark-button tokens (kept here, not in the app theme).
  static const Color _bg = Color(0xFF202124); // near-black
  static const Color _border = Color(0xFF5F6368); // thin gray
  static const Color _text = Color(0xFFE3E3E3); // near-white

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Sign in with Google',
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.disabled)
                  ? _bg.withValues(alpha: 0.6)
                  : _bg,
            ),
            foregroundColor: const WidgetStatePropertyAll(_text),
            // Hover (web/desktop) + pressed ripple overlay.
            overlayColor: WidgetStatePropertyAll(
              Colors.white.withValues(alpha: 0.08),
            ),
            side: WidgetStateProperty.resolveWith(
              (s) => BorderSide(
                color: s.contains(WidgetState.disabled)
                    ? _border.withValues(alpha: 0.5)
                    : _border,
                width: 1,
              ),
            ),
            shape: const WidgetStatePropertyAll(StadiumBorder()),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 16),
            ),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: loading
                    ? const CircularProgressIndicator(
                        strokeWidth: 2, color: _text)
                    : Image.asset(
                        'assets/google_g_logo.png',
                        width: 20,
                        height: 20,
                        filterQuality: FilterQuality.medium,
                      ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
