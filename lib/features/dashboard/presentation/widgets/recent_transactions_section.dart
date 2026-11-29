import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../models/category_model.dart';
import '../../../../models/transaction_model.dart';
import '../../../../themes/app_colors.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/transaction_tile.dart';

class RecentTransactionsSection extends StatelessWidget {
  const RecentTransactionsSection({
    super.key,
    required this.transactions,
    required this.categoriesById,
    required this.currency,
    required this.onViewAll,
    required this.onTapTransaction,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
  });

  final List<CashTransaction> transactions;
  final Map<String, CashCategory> categoriesById;
  final CurrencyConfig currency;
  final VoidCallback onViewAll;
  final void Function(CashTransaction tx) onTapTransaction;
  final void Function(CashTransaction tx) onEditTransaction;
  final Future<bool> Function(CashTransaction tx) onDeleteTransaction;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Recent Transactions', style: textTheme.titleMedium),
            const Spacer(),
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    style: TextStyle(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 15,
                    color: colors.accent,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (transactions.isEmpty)
          Container(
            decoration: BoxDecoration(
              color: colors.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.cardBorder),
            ),
            child: const EmptyStateWidget(
              icon: LucideIcons.bookOpen,
              title: 'No transactions yet',
              subtitle:
                  'Tap CASH IN or CASH OUT above to record your first cashbook entry.',
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: colors.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.cardBorder),
            ),
            child: Column(
              children: List.generate(transactions.length, (index) {
                final tx = transactions[index];
                return Column(
                  key: ValueKey('recent_tx_${tx.id}'),
                  children: [
                    TransactionTile(
                      transaction: tx,
                      category: categoriesById[tx.categoryId],
                      currency: currency,
                      showDate: true,
                      onTap: () => onTapTransaction(tx),
                      onEdit: () => onEditTransaction(tx),
                      onDeleteConfirm: () => onDeleteTransaction(tx),
                    ),
                    if (index < transactions.length - 1)
                      const Divider(indent: 68, endIndent: 14),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }
}
