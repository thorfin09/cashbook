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

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.currency,
    required this.onTap,
    this.onEdit,
    this.onDeleteConfirm,
    this.showDate = false,
    this.enableSwipeActions = true,
  });

  final CashTransaction transaction;
  final CashCategory? category;
  final CurrencyConfig currency;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final Future<bool> Function()? onDeleteConfirm;
  final bool showDate;
  final bool enableSwipeActions;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final isCashIn = transaction.isCashIn;
    final amountColor = isCashIn ? colors.cashIn : colors.cashOut;
    final primaryTitle = transaction.description.isNotEmpty
        ? transaction.description
        : (category?.name ?? transaction.type.label);
    final categoryLabel = category?.name ?? 'Other';
    final timestamp = showDate
        ? '${DateFormatter.dayMonth(transaction.dateTime)} · ${DateFormatter.time(transaction.dateTime)}'
        : DateFormatter.time(transaction.dateTime);

    final content = InkWell(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryIconBadge.fromCategory(category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primaryTitle,
                    style: textTheme.titleSmall?.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$categoryLabel · ${transaction.paymentMethod.label}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        ' · $timestamp',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.format(
                    isCashIn
                        ? transaction.amountMinorUnits
                        : -transaction.amountMinorUnits,
                    currency,
                    showSign: true,
                  ),
                  style: textTheme.titleSmall?.copyWith(
                    color: amountColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isCashIn
                        ? colors.cashInSurface
                        : colors.cashOutSurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCashIn
                            ? LucideIcons.arrowDownLeft
                            : LucideIcons.arrowUpRight,
                        size: 10,
                        color: amountColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        isCashIn ? 'IN' : 'OUT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: amountColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!enableSwipeActions || (onEdit == null && onDeleteConfirm == null)) {
      return content;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Dismissible(
        key: ValueKey('tx_${transaction.id}'),
        direction: DismissDirection.horizontal,
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          color: colors.accentSurface,
          child: Row(
            children: [
              Icon(LucideIcons.pencil, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Text(
                'Edit',
                style: TextStyle(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        secondaryBackground: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          color: colors.cashOutSurface,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Delete',
                style: TextStyle(
                  color: colors.cashOut,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.trash2, size: 18, color: colors.cashOut),
            ],
          ),
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            AppHaptics.light();
            onEdit?.call();
            return false;
          }
          if (onDeleteConfirm != null) {
            return await onDeleteConfirm!();
          }
          return false;
        },
        child: content,
      ),
    );
  }
}
