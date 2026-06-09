import 'package:flutter/material.dart';

/// Dark palette from the SAIL Electrical App design.
class AppColors {
  // Scaffold / surfaces
  static const Color bg0 = Color(0xFF000000); // deepest (splash)
  static const Color bg1 = Color(0xFF000000); // scaffold — pure black
  static const Color bg2 = Color(0xFF0A0A0A); // cards
  static const Color bg3 = Color(0xFF141414); // inputs, raised
  static const Color bg4 = Color(0xFF1F1F1F);

  // Brand accents
  static const Color blue = Color(0xFF4D8EE8);
  static const Color orange = Color(0xFFFF6B35); // primary accent
  static const Color green = Color(0xFF2FBF71);
  static const Color amber = Color(0xFFF4A261);
  static const Color red = Color(0xFFE63946);

  // Text
  static const Color t1 = Color(0xFFE2EAF5); // primary
  static const Color t2 = Color(0xFF6B88A8); // secondary
  static const Color t3 = Color(0xFF3A5470); // muted / placeholders

  static const Color border = Color(0xFF1F1F1F);

  // Backward-compatible aliases used across existing screens.
  static const Color primary = orange;
  static const Color secondary = blue;
  static const Color action = orange;
  static const Color background = bg1;
  static const Color card = bg2;
  static const Color surface = bg2;
  static const Color divider = border;
  static const Color textPrimary = t1;
  static const Color textSecondary = t2;
  static const Color textMuted = t3;
  static const Color success = green;
  static const Color warning = amber;
  static const Color error = red;
  static const Color info = blue;

  // Status colors (matches the design's StatusBadge map).
  static const Color statusOpen = red;
  static const Color statusInProgress = Color(0xFFF77F00);
  static const Color statusResolved = green;
  static const Color statusClosed = t3;

  // Priority colors
  static const Color priorityCritical = red;
  static const Color priorityHigh = Color(0xFFF77F00);
  static const Color priorityMedium = Color(0xFFFCBF49);
  static const Color priorityLow = green;

  static Color statusFor(String s) {
    switch (s.toUpperCase()) {
      case 'OPEN':
        return statusOpen;
      case 'IN_PROGRESS':
        return statusInProgress;
      case 'RESOLVED':
        return statusResolved;
      case 'CLOSED':
        return statusClosed;
    }
    return t3;
  }

  static Color priorityFor(String p) {
    switch (p.toUpperCase()) {
      case 'CRITICAL':
        return priorityCritical;
      case 'HIGH':
        return priorityHigh;
      case 'MEDIUM':
        return priorityMedium;
      case 'LOW':
        return priorityLow;
    }
    return t3;
  }
}
