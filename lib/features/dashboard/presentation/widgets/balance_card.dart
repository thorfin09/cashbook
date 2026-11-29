import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/financial_summary.dart';
import '../../../../themes/app_colors.dart';
import '../../../../widgets/animated_counter.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.summary,
    required this.currency,
  });

  final FinancialSummary summary;
  final CurrencyConfig currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final isPositive = summary.netBalanceMinorUnits >= 0;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: colors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: colors.shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total Available Balance',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isPositive
                      ? colors.cashInSurface
                      : colors.cashOutSurface,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${summary.totalTransactionCount} ${summary.totalTransactionCount == 1 ? 'entry' : 'entries'}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPositive ? colors.cashIn : colors.cashOut,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedCurrencyCounter(
            amountMinorUnits: summary.netBalanceMinorUnits,
            currency: currency,
            style: textTheme.displaySmall?.copyWith(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: summary.netBalanceMinorUnits < 0
                  ? colors.cashOut
                  : colors.textPrimary,
            ),
          ),
          if (summary.openingBalanceMinorUnits != 0) ...[
            const SizedBox(height: 4),
            Text(
              'Includes ${CurrencyFormatter.format(summary.openingBalanceMinorUnits, currency)} opening balance',
              style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _TotalPill(
                  label: 'Total Cash In',
                  amountMinorUnits: summary.totalCashInMinorUnits,
                  currency: currency,
                  icon: LucideIcons.arrowDownLeft,
                  color: colors.cashIn,
                  surface: colors.cashInSurface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TotalPill(
                  label: 'Total Cash Out',
                  amountMinorUnits: summary.totalCashOutMinorUnits,
                  currency: currency,
                  icon: LucideIcons.arrowUpRight,
                  color: colors.cashOut,
                  surface: colors.cashOutSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

class _TotalPill extends StatelessWidget {
  const _TotalPill({
    required this.label,
    required this.amountMinorUnits,
    required this.currency,
    required this.icon,
    required this.color,
    required this.surface,
  });

  final String label;
  final int amountMinorUnits;
  final CurrencyConfig currency;
  final IconData icon;
  final Color color;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                AnimatedCurrencyCounter(
                  amountMinorUnits: amountMinorUnits,
                  currency: currency,
                  style: textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
