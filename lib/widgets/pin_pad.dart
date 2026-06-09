import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_colors.dart';

/// Reusable 6-dot indicator + numeric keypad for PIN entry.
///
/// Presentational: the parent owns the entered [value] and is notified via
/// [onChanged] / [onCompleted]. An optional [onBiometric] shows a fingerprint
/// key in the lower-left.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onCompleted,
    this.length = 6,
    this.onBiometric,
    this.error = false,
  });

  final String value;
  final int length;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;
  final VoidCallback? onBiometric;
  final bool error;

  void _tap(String digit) {
    if (value.length >= length) return;
    HapticFeedback.selectionClick();
    final next = value + digit;
    onChanged(next);
    if (next.length == length) onCompleted(next);
  }

  void _backspace() {
    if (value.isEmpty) return;
    HapticFeedback.selectionClick();
    onChanged(value.substring(0, value.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(length, (i) {
            final filled = i < value.length;
            final color = error
                ? AppColors.red
                : (filled ? AppColors.orange : AppColors.bg3);
            return AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: filled ? color : Colors.transparent,
                border: Border.all(color: color, width: 1.6),
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
        const SizedBox(height: 36),
        // Keypad
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final d in row) _Key(label: d, onTap: () => _tap(d))],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              onBiometric != null
                  ? _Key(icon: Icons.fingerprint, onTap: onBiometric!)
                  : const SizedBox(width: 76),
              _Key(label: '0', onTap: () => _tap('0')),
              _Key(icon: Icons.backspace_outlined, onTap: _backspace),
            ],
          ),
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({this.label, this.icon, required this.onTap});
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Material(
        color: AppColors.bg2,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(
              child: icon != null
                  ? Icon(icon, color: AppColors.t1, size: 24)
                  : Text(
                      label!,
                      style: const TextStyle(
                        color: AppColors.t1,
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
