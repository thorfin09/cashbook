import 'package:flutter/material.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';

Future<int?> showOpeningBalanceDialog({
  required BuildContext context,
  required int currentMinorUnits,
  required CurrencyConfig currency,
}) async {
  final initialText = currentMinorUnits == 0
      ? '0'
      : '${currentMinorUnits < 0 ? '-' : ''}${CurrencyFormatter.formatForInput(currentMinorUnits, currency)}';
  final controller = TextEditingController(text: initialText);
  String? errorText;

  final result = await showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Opening Balance'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Net Balance = Opening Balance + Total Cash In - Total Cash Out',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: currency.decimalDigits > 0,
                signed: true,
              ),
              decoration: InputDecoration(
                prefixText: '${currency.symbol} ',
                hintText: '0',
                errorText: errorText,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: ctx.cashFlowColors.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ctx.cashFlowColors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              final parsed = CurrencyFormatter.parseToMinorUnits(
                controller.text,
                currency,
                allowZero: true,
                allowNegative: true,
              );
              if (parsed == null) {
                setState(() => errorText = 'Enter a valid amount');
                return;
              }
              AppHaptics.medium();
              Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  return result;
}
