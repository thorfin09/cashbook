import '../constants/currency_config.dart';

/// Exact integer-based currency formatting and parsing.
/// All monetary values are represented in integer minor units (e.g., paise for INR).
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Formats [amountMinorUnits] using exact integer division and modulo.
  static String format(
    int amountMinorUnits,
    CurrencyConfig currency, {
    bool showSign = false,
    bool trimTrailingZeroDecimals = false,
  }) {
    final isNegative = amountMinorUnits < 0;
    final absAmount = amountMinorUnits.abs();
    final decimals = currency.decimalDigits;
    final factor = currency.minorUnitsFactor;

    final whole = absAmount ~/ factor;
    final fractional = absAmount % factor;

    final groupedWhole = currency.code == 'INR'
        ? _groupIndianDigits(whole.toString())
        : _groupStandardDigits(whole.toString());

    String decimalPart = '';
    if (decimals > 0) {
      final padded = fractional.toString().padLeft(decimals, '0');
      if (!(trimTrailingZeroDecimals && fractional == 0)) {
        decimalPart = '.$padded';
      }
    }

    final signPrefix = isNegative
        ? '-'
        : (showSign && amountMinorUnits > 0 ? '+' : '');

    return '$signPrefix${currency.symbol}$groupedWhole$decimalPart';
  }

  /// Compact formatting for chart axes (e.g., ₹12.5k, ₹1.2L).
  static String formatCompact(int amountMinorUnits, CurrencyConfig currency) {
    final isNegative = amountMinorUnits < 0;
    final absWhole = amountMinorUnits.abs() ~/ currency.minorUnitsFactor;
    final prefix = isNegative ? '-${currency.symbol}' : currency.symbol;

    if (currency.code == 'INR') {
      if (absWhole >= 10000000) {
        final cr = absWhole / 10000000;
        return '$prefix${_trimCompact(cr)}Cr';
      }
      if (absWhole >= 100000) {
        final l = absWhole / 100000;
        return '$prefix${_trimCompact(l)}L';
      }
      if (absWhole >= 1000) {
        final k = absWhole / 1000;
        return '$prefix${_trimCompact(k)}k';
      }
      return '$prefix$absWhole';
    }

    if (absWhole >= 1000000) {
      return '$prefix${_trimCompact(absWhole / 1000000)}M';
    }
    if (absWhole >= 1000) {
      return '$prefix${_trimCompact(absWhole / 1000)}k';
    }
    return '$prefix$absWhole';
  }

  /// Formats integer minor units as an editable plain decimal string (no grouping/symbol).
  static String formatForInput(int amountMinorUnits, CurrencyConfig currency) {
    final absAmount = amountMinorUnits.abs();
    final factor = currency.minorUnitsFactor;
    final whole = absAmount ~/ factor;
    final fractional = absAmount % factor;
    if (currency.decimalDigits == 0 || fractional == 0) {
      return whole.toString();
    }
    final fracStr = fractional
        .toString()
        .padLeft(currency.decimalDigits, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return '$whole.$fracStr';
  }

  /// Parses a user-entered decimal string into exact integer minor units
  /// without ever converting through floating-point multiplication.
  /// Returns null if invalid or non-positive when [allowZero] is false.
  static int? parseToMinorUnits(
    String rawInput,
    CurrencyConfig currency, {
    bool allowZero = false,
    bool allowNegative = false,
  }) {
    final trimmed = rawInput.trim().replaceAll(',', '');
    if (trimmed.isEmpty) return null;

    var negative = false;
    var unsigned = trimmed;
    if (unsigned.startsWith('-')) {
      if (!allowNegative) return null;
      negative = true;
      unsigned = unsigned.substring(1);
    } else if (unsigned.startsWith('+')) {
      unsigned = unsigned.substring(1);
    }

    if (unsigned.isEmpty) return null;

    final parts = unsigned.split('.');
    if (parts.length > 2) return null;

    final wholePartStr = parts[0].isEmpty ? '0' : parts[0];
    if (!RegExp(r'^\d+$').hasMatch(wholePartStr)) return null;

    final whole = int.tryParse(wholePartStr);
    if (whole == null) return null;

    var fractionalUnits = 0;
    if (parts.length == 2) {
      final fracRaw = parts[1];
      if (fracRaw.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracRaw)) {
        return null;
      }
      if (currency.decimalDigits == 0) {
        if (fracRaw.isNotEmpty && int.tryParse(fracRaw) != 0) {
          return null;
        }
      } else {
        if (fracRaw.length > currency.decimalDigits) {
          return null;
        }
        final padded = fracRaw.padRight(currency.decimalDigits, '0');
        fractionalUnits = int.parse(padded);
      }
    }

    final total = (whole * currency.minorUnitsFactor) + fractionalUnits;
    if (!allowZero && total == 0) return null;

    return negative ? -total : total;
  }

  static String _trimCompact(double value) {
    final fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  static String _groupIndianDigits(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '${groups.join(',')},$lastThree';
  }

  static String _groupStandardDigits(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final mod = digits.length % 3;
    if (mod > 0) {
      buffer.write(digits.substring(0, mod));
      if (digits.length > mod) buffer.write(',');
    }
    for (var i = mod; i < digits.length; i += 3) {
      buffer.write(digits.substring(i, i + 3));
      if (i + 3 < digits.length) buffer.write(',');
    }
    return buffer.toString();
  }
}
