import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';

Future<AppThemePreference?> showThemePickerSheet({
  required BuildContext context,
  required AppThemePreference current,
}) {
  final colors = context.cashFlowColors;
  return showModalBottomSheet<AppThemePreference>(
    context: context,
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
            Text('Appearance', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...AppThemePreference.values.map((pref) {
              final selected = pref == current;
              final icon = switch (pref) {
                AppThemePreference.light => LucideIcons.sun,
                AppThemePreference.dark => LucideIcons.moon,
                AppThemePreference.system => LucideIcons.smartphone,
              };
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(
                  icon,
                  size: 20,
                  color: selected ? colors.accent : colors.textSecondary,
                ),
                title: Text(pref.label),
                trailing: selected
                    ? Icon(LucideIcons.check, size: 18, color: colors.accent)
                    : null,
                onTap: () {
                  AppHaptics.selection();
                  Navigator.of(ctx).pop(pref);
                },
              );
            }),
          ],
        ),
      ),
    ),
  );
}
