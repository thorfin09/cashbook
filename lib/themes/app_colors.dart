import 'package:flutter/material.dart';

/// Semantic color tokens for CashFlow light & dark themes.
@immutable
class CashFlowColors extends ThemeExtension<CashFlowColors> {
  const CashFlowColors({
    required this.background,
    required this.cardSurface,
    required this.subtleSurface,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.cashIn,
    required this.cashInSurface,
    required this.cashInBorder,
    required this.cashOut,
    required this.cashOutSurface,
    required this.cashOutBorder,
    required this.accent,
    required this.accentSurface,
    required this.shadowColor,
  });

  final Color background;
  final Color cardSurface;
  final Color subtleSurface;
  final Color cardBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color cashIn;
  final Color cashInSurface;
  final Color cashInBorder;
  final Color cashOut;
  final Color cashOutSurface;
  final Color cashOutBorder;
  final Color accent;
  final Color accentSurface;
  final Color shadowColor;

  static const CashFlowColors light = CashFlowColors(
    background: Color(0xFFF6F8FB),
    cardSurface: Color(0xFFFFFFFF),
    subtleSurface: Color(0xFFF1F5F9),
    cardBorder: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF94A3B8),
    cashIn: Color(0xFF059669),
    cashInSurface: Color(0xFFECFDF5),
    cashInBorder: Color(0xFFA7F3D0),
    cashOut: Color(0xFFE11D48),
    cashOutSurface: Color(0xFFFFF1F2),
    cashOutBorder: Color(0xFFFECDD3),
    accent: Color(0xFF2563EB),
    accentSurface: Color(0xFFEFF6FF),
    shadowColor: Color(0x0D0F172A),
  );

  static const CashFlowColors dark = CashFlowColors(
    background: Color(0xFF090C12),
    cardSurface: Color(0xFF121824),
    subtleSurface: Color(0xFF1A2232),
    cardBorder: Color(0xFF273248),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    cashIn: Color(0xFF34D399),
    cashInSurface: Color(0xFF0B2E24),
    cashInBorder: Color(0xFF16654B),
    cashOut: Color(0xFFFB7185),
    cashOutSurface: Color(0xFF35141E),
    cashOutBorder: Color(0xFF6B2135),
    accent: Color(0xFF60A5FA),
    accentSurface: Color(0xFF17284D),
    shadowColor: Color(0x33000000),
  );

  @override
  CashFlowColors copyWith({
    Color? background,
    Color? cardSurface,
    Color? subtleSurface,
    Color? cardBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? cashIn,
    Color? cashInSurface,
    Color? cashInBorder,
    Color? cashOut,
    Color? cashOutSurface,
    Color? cashOutBorder,
    Color? accent,
    Color? accentSurface,
    Color? shadowColor,
  }) {
    return CashFlowColors(
      background: background ?? this.background,
      cardSurface: cardSurface ?? this.cardSurface,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      cardBorder: cardBorder ?? this.cardBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      cashIn: cashIn ?? this.cashIn,
      cashInSurface: cashInSurface ?? this.cashInSurface,
      cashInBorder: cashInBorder ?? this.cashInBorder,
      cashOut: cashOut ?? this.cashOut,
      cashOutSurface: cashOutSurface ?? this.cashOutSurface,
      cashOutBorder: cashOutBorder ?? this.cashOutBorder,
      accent: accent ?? this.accent,
      accentSurface: accentSurface ?? this.accentSurface,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  CashFlowColors lerp(ThemeExtension<CashFlowColors>? other, double t) {
    if (other is! CashFlowColors) return this;
    return CashFlowColors(
      background: Color.lerp(background, other.background, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      cashIn: Color.lerp(cashIn, other.cashIn, t)!,
      cashInSurface: Color.lerp(cashInSurface, other.cashInSurface, t)!,
      cashInBorder: Color.lerp(cashInBorder, other.cashInBorder, t)!,
      cashOut: Color.lerp(cashOut, other.cashOut, t)!,
      cashOutSurface: Color.lerp(cashOutSurface, other.cashOutSurface, t)!,
      cashOutBorder: Color.lerp(cashOutBorder, other.cashOutBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSurface: Color.lerp(accentSurface, other.accentSurface, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
    );
  }
}

extension CashFlowThemeContext on BuildContext {
  CashFlowColors get cashFlowColors =>
      Theme.of(this).extension<CashFlowColors>() ?? CashFlowColors.light;
}
