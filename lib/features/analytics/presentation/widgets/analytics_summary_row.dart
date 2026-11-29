import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/analytics_data.dart';
import '../../../../themes/app_colors.dart';
import '../../../../widgets/animated_counter.dart';

class AnalyticsSummaryRow extends StatelessWidget {
  const AnalyticsSummaryRow({
    super.key,
    required this.data,
    required this.currency,
  });

  final AnalyticsData data;
  final CurrencyConfig currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final net = data.netSavingsMinorUnits;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Income',
                amountMinorUnits: data.totalIncomeMinorUnits,
                currency: currency,
                color: colors.cashIn,
                surface: colors.cashInSurface,
                icon: LucideIcons.arrowDownLeft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Expenses',
                amountMinorUnits: data.totalExpenseMinorUnits,
                currency: currency,
                color: colors.cashOut,
                surface: colors.cashOutSurface,
                icon: LucideIcons.arrowUpRight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: colors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: net >= 0 ? colors.cashInSurface : colors.cashOutSurface,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  LucideIcons.piggyBank,
                  size: 18,
                  color: net >= 0 ? colors.cashIn : colors.cashOut,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Net Savings (${data.periodTitle})',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    AnimatedCurrencyCounter(
                      amountMinorUnits: net,
                      currency: currency,
                      showSign: true,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: net >= 0 ? colors.cashIn : colors.cashOut,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '7-Day Spend',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.format(
                      data.weeklySpendingMinorUnits,
                      currency,
                    ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.amountMinorUnits,
    required this.currency,
    required this.color,
    required this.surface,
    required this.icon,
  });

  final String label;
  final int amountMinorUnits;
  final CurrencyConfig currency;
  final Color color;
  final Color surface;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedCurrencyCounter(
            amountMinorUnits: amountMinorUnits,
            currency: currency,
            style: textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}
