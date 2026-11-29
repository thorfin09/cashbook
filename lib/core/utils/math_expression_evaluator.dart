import '../constants/currency_config.dart';
import 'currency_formatter.dart';

/// Evaluates simple financial arithmetic expressions (`+`, `-`, `*`, `/`)
/// and converts the result into exact integer minor units.
class MathExpressionEvaluator {
  MathExpressionEvaluator._();

  static const Set<String> _operators = {'+', '-', '*', '/'};

  /// Normalizes display symbols (`×`, `÷`, `−`) into standard operators.
  static String normalize(String input) {
    return input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();
  }

  /// Returns true if [input] contains at least one binary operator after a digit.
  static bool hasOperator(String input) {
    final norm = normalize(input);
    for (var i = 1; i < norm.length; i++) {
      if (_operators.contains(norm[i])) return true;
    }
    return false;
  }

  /// Evaluates [rawInput] and returns the numeric value as a double,
  /// or null if invalid or division by zero occurs.
  static double? evaluateValue(String rawInput) {
    var expr = normalize(rawInput);
    if (expr.isEmpty) return null;

    // Strip trailing operator if user hasn't finished typing second operand
    while (expr.isNotEmpty && _operators.contains(expr[expr.length - 1])) {
      expr = expr.substring(0, expr.length - 1);
    }
    if (expr.isEmpty) return null;

    final tokens = _tokenize(expr);
    if (tokens == null || tokens.isEmpty) return null;

    // Pass 1: evaluate * and /
    final reducedNumbers = <double>[];
    final reducedOps = <String>[];

    double? firstNum = double.tryParse(tokens[0]);
    if (firstNum == null) return null;
    reducedNumbers.add(firstNum);

    var i = 1;
    while (i + 1 < tokens.length) {
      final op = tokens[i];
      final rhs = double.tryParse(tokens[i + 1]);
      if (rhs == null) return null;

      if (op == '*') {
        reducedNumbers[reducedNumbers.length - 1] =
            reducedNumbers.last * rhs;
      } else if (op == '/') {
        if (rhs == 0) return null;
        reducedNumbers[reducedNumbers.length - 1] =
            reducedNumbers.last / rhs;
      } else {
        reducedOps.add(op);
        reducedNumbers.add(rhs);
      }
      i += 2;
    }

    // Pass 2: evaluate + and -
    var result = reducedNumbers[0];
    for (var j = 0; j < reducedOps.length; j++) {
      final op = reducedOps[j];
      final rhs = reducedNumbers[j + 1];
      if (op == '+') {
        result += rhs;
      } else if (op == '-') {
        result -= rhs;
      }
    }

    if (result.isNaN || result.isInfinite) return null;
    return result;
  }

  /// Evaluates [rawInput] directly into exact integer minor units for [currency].
  /// Returns null if invalid, <= 0 (when [allowZero] is false), or division by zero.
  static int? evaluateToMinorUnits(
    String rawInput,
    CurrencyConfig currency, {
    bool allowZero = false,
  }) {
    final norm = normalize(rawInput);
    if (norm.isEmpty) return null;

    // Fast path: pure number without operators -> exact string minor-unit parse
    if (!hasOperator(norm)) {
      return CurrencyFormatter.parseToMinorUnits(
        norm,
        currency,
        allowZero: allowZero,
      );
    }

    final value = evaluateValue(norm);
    if (value == null) return null;

    final scaled = (value * currency.minorUnitsFactor).round();
    if (scaled < 0) return null;
    if (!allowZero && scaled == 0) return null;
    return scaled;
  }

  /// Formats a numeric value cleanly for display inside the input field.
  static String formatEvaluatedInput(double value, CurrencyConfig currency) {
    final minorUnits = (value * currency.minorUnitsFactor).round();
    return CurrencyFormatter.formatForInput(minorUnits, currency);
  }

  static List<String>? _tokenize(String expr) {
    final tokens = <String>[];
    final current = StringBuffer();

    for (var i = 0; i < expr.length; i++) {
      final ch = expr[i];
      final isUnaryMinus =
          ch == '-' && (i == 0 || _operators.contains(expr[i - 1]));

      if (_operators.contains(ch) && !isUnaryMinus) {
        if (current.isEmpty) return null;
        tokens.add(current.toString());
        current.clear();
        tokens.add(ch);
      } else {
        if (ch == '.' && current.toString().contains('.')) {
          return null;
        }
        current.write(ch);
      }
    }

    if (current.isEmpty) return null;
    tokens.add(current.toString());
    return tokens;
  }
}
