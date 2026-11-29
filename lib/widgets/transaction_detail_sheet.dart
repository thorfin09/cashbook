import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/constants/currency_config.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/haptics.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../themes/app_colors.dart';
import 'category_icon_badge.dart';
import 'confirmation_dialog.dart';

Future<void> showTransactionDetailSheet({
  required BuildContext context,
  required CashTransaction transaction,
  required CashCategory? category,
  required CurrencyConfig currency,
  required VoidCallback onEdit,
  required Future<void> Function() onDelete,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final colors = ctx.cashFlowColors;
      final textTheme = Theme.of(ctx).textTheme;
      final isCashIn = transaction.isCashIn;
      final semanticColor = isCashIn ? colors.cashIn : colors.cashOut;
      final semanticSurface =
          isCashIn ? colors.cashInSurface : colors.cashOutSurface;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            const SizedBox(height: 20),
            Row(
              children: [
                CategoryIconBadge.fromCategory(category, size: 52, iconSize: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: semanticSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          transaction.type.label,
                          style: TextStyle(
                            color: semanticColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        transaction.description.isNotEmpty
                            ? transaction.description
                            : (category?.name ?? transaction.type.label),
                        style: textTheme.titleLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.subtleSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Amount',
                    style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      isCashIn
                          ? transaction.amountMinorUnits
                          : -transaction.amountMinorUnits,
                      currency,
                      showSign: true,
                    ),
                    style: textTheme.displaySmall?.copyWith(
                      color: semanticColor,
                      fontSize: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: LucideIcons.tag,
                    label: 'Category',
                    value: category?.name ?? 'Other',
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: LucideIcons.calendar,
                    label: 'Date & Time',
                    value: DateFormatter.fullDateTime(transaction.dateTime),
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: LucideIcons.creditCard,
                    label: 'Payment Method',
                    value: transaction.paymentMethod.label,
                  ),
                  if (transaction.notes != null &&
                      transaction.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: LucideIcons.fileText,
                      label: 'Notes',
                      value: transaction.notes!,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: colors.cashOutBorder),
                      foregroundColor: colors.cashOut,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: const Text('Delete'),
                    onPressed: () async {
                      final confirmed = await showConfirmationDialog(
                        context: ctx,
                        title: 'Delete Transaction?',
                        message:
                            'This will permanently remove this entry and recalculate your ledger balance.',
                      );
                      if (!confirmed) return;
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                      }
                      await onDelete();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: colors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(LucideIcons.pencil, size: 18),
                    label: const Text('Edit Transaction'),
                    onPressed: () {
                      AppHaptics.light();
                      Navigator.of(ctx).pop();
                      onEdit();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: colors.textMuted),
        const SizedBox(width: 10),
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.titleSmall,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
