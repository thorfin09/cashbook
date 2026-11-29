import 'package:flutter/services.dart';

/// Subtle tactile feedback helpers for key ledger interactions.
class AppHaptics {
  AppHaptics._();

  static Future<void> light() => HapticFeedback.lightImpact();

  static Future<void> medium() => HapticFeedback.mediumImpact();

  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> heavy() => HapticFeedback.heavyImpact();
}
