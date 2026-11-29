import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';

Future<CurrencyConfig?> showCurrencyPickerSheet({
  required BuildContext context,
  required String currentCode,
}) {
  final colors = context.cashFlowColors;
  return showModalBottomSheet<CurrencyConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.cardBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Select Currency', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...CurrencyConfig.supported.map((currency) {
              final selected = currency.code == currentCode;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.accentSurface
                        : colors.subtleSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: selected ? colors.accent : colors.textPrimary,
                    ),
                  ),
                ),
                title: Text(currency.name),
                subtitle: Text(currency.code),
                trailing: selected
                    ? Icon(LucideIcons.check, size: 18, color: colors.accent)
                    : null,
                onTap: () {
                  AppHaptics.selection();
                  Navigator.of(ctx).pop(currency);
                },
              );
            }),
          ],
        ),
      ),
    ),
  );
}
