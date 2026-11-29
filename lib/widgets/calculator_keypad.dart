import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/constants/currency_config.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/haptics.dart';
import '../core/utils/math_expression_evaluator.dart';
import '../themes/app_colors.dart';

/// Compact, responsive financial calculator keypad supporting +, -, *, /.
class CalculatorKeypad extends StatelessWidget {
  const CalculatorKeypad({
    super.key,
    required this.controller,
    required this.currency,
    required this.accentColor,
    this.onChanged,
    this.onDone,
  });

  final TextEditingController controller;
  final CurrencyConfig currency;
  final Color accentColor;
  final VoidCallback? onChanged;
  final VoidCallback? onDone;

  static const _operators = {'+', '−', '×', '÷', '-', '*', '/'};

  void _appendChar(String ch) {
    AppHaptics.selection();
    var text = controller.text;

    if (_operators.contains(ch)) {
      if (text.isEmpty) return;
      final last = text[text.length - 1];
      if (_operators.contains(last)) {
        text = text.substring(0, text.length - 1) + ch;
      } else {
        text = '$text$ch';
      }
    } else if (ch == '.') {
      if (currency.decimalDigits == 0) return;
      // Check current number segment after last operator
      final lastOpIdx = text.lastIndexOf(RegExp(r'[+\-*/×÷−]'));
      final segment = lastOpIdx >= 0 ? text.substring(lastOpIdx + 1) : text;
      if (segment.contains('.')) return;
      text = segment.isEmpty ? '${text}0.' : '$text.';
    } else {
      text = '$text$ch';
    }

    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged?.call();
  }

  void _backspace() {
    AppHaptics.selection();
    final text = controller.text;
    if (text.isEmpty) return;
    final next = text.substring(0, text.length - 1);
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    onChanged?.call();
  }

  void _clear() {
    AppHaptics.light();
    controller.clear();
    onChanged?.call();
  }

  void _evaluate() {
    AppHaptics.medium();
    final text = controller.text;
    if (text.isEmpty) return;
    final val = MathExpressionEvaluator.evaluateValue(text);
    if (val == null || val < 0) return;
    final formatted = MathExpressionEvaluator.formatEvaluatedInput(
      val,
      currency,
    );
    controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final hasExpr = MathExpressionEvaluator.hasOperator(controller.text);
    final previewUnits = hasExpr
        ? MathExpressionEvaluator.evaluateToMinorUnits(
            controller.text,
            currency,
            allowZero: true,
          )
        : null;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasExpr)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 6, right: 6),
              child: Row(
                children: [
                  Icon(LucideIcons.calculator, size: 14, color: accentColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      previewUnits != null
                          ? '= ${CurrencyFormatter.format(previewUnits, currency, trimTrailingZeroDecimals: true)}'
                          : 'Invalid expression',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: previewUnits != null
                            ? accentColor
                            : colors.cashOut,
                      ),
                    ),
                  ),
                  if (onDone != null)
                    GestureDetector(
                      onTap: () {
                        _evaluate();
                        onDone?.call();
                      },
                      child: Text(
                        'Apply',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          _buildRow(context, [
            _KeySpec('C', isAction: true, onTap: _clear),
            _KeySpec('÷', isOperator: true, onTap: () => _appendChar('÷')),
            _KeySpec('×', isOperator: true, onTap: () => _appendChar('×')),
            _KeySpec(
              '⌫',
              icon: LucideIcons.delete,
              isAction: true,
              onTap: _backspace,
            ),
          ]),
          const SizedBox(height: 6),
          _buildRow(context, [
            _KeySpec('7', onTap: () => _appendChar('7')),
            _KeySpec('8', onTap: () => _appendChar('8')),
            _KeySpec('9', onTap: () => _appendChar('9')),
            _KeySpec('−', isOperator: true, onTap: () => _appendChar('−')),
          ]),
          const SizedBox(height: 6),
          _buildRow(context, [
            _KeySpec('4', onTap: () => _appendChar('4')),
            _KeySpec('5', onTap: () => _appendChar('5')),
            _KeySpec('6', onTap: () => _appendChar('6')),
            _KeySpec('+', isOperator: true, onTap: () => _appendChar('+')),
          ]),
          const SizedBox(height: 6),
          _buildRow(context, [
            _KeySpec('1', onTap: () => _appendChar('1')),
            _KeySpec('2', onTap: () => _appendChar('2')),
            _KeySpec('3', onTap: () => _appendChar('3')),
            _KeySpec(
              '=',
              isPrimary: true,
              onTap: () {
                if (hasExpr) {
                  _evaluate();
                } else {
                  onDone?.call();
                }
              },
            ),
          ]),
          const SizedBox(height: 6),
          _buildRow(context, [
            _KeySpec('00', onTap: () => _appendChar('00')),
            _KeySpec('0', onTap: () => _appendChar('0')),
            _KeySpec(
              currency.decimalDigits > 0 ? '.' : 'Done',
              isAction: currency.decimalDigits == 0,
              onTap: currency.decimalDigits > 0
                  ? () => _appendChar('.')
                  : (onDone ?? _evaluate),
            ),
            _KeySpec(
              'OK',
              icon: LucideIcons.check,
              isPrimary: true,
              onTap: () {
                if (hasExpr) _evaluate();
                onDone?.call();
              },
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, List<_KeySpec> keys) {
    return Row(
      children: List.generate(keys.length, (i) {
        final spec = keys[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < keys.length - 1 ? 6 : 0),
            child: _CalcKeyButton(spec: spec, accentColor: accentColor),
          ),
        );
      }),
    );
  }
}

class _KeySpec {
  const _KeySpec(
    this.label, {
    required this.onTap,
    this.icon,
    this.isOperator = false,
    this.isAction = false,
    this.isPrimary = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isOperator;
  final bool isAction;
  final bool isPrimary;
}

class _CalcKeyButton extends StatelessWidget {
  const _CalcKeyButton({
    required this.spec,
    required this.accentColor,
  });

  final _KeySpec spec;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;

    final Color bgColor;
    final Color fgColor;

    if (spec.isPrimary) {
      bgColor = accentColor;
      fgColor = Colors.white;
    } else if (spec.isOperator) {
      bgColor = colors.accentSurface;
      fgColor = colors.accent;
    } else if (spec.isAction) {
      bgColor = colors.cardBorder.withValues(alpha: 0.45);
      fgColor = colors.textSecondary;
    } else {
      bgColor = colors.cardSurface;
      fgColor = colors.textPrimary;
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: spec.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: spec.isPrimary
                ? null
                : Border.all(color: colors.cardBorder, width: 0.8),
          ),
          child: spec.icon != null
              ? Icon(spec.icon, size: 18, color: fgColor)
              : Text(
                  spec.label,
                  style: TextStyle(
                    fontSize: spec.isOperator ? 20 : 17,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
        ),
      ),
    );
  }
}
