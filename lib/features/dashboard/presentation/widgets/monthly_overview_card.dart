import 'package:flutter/material.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../models/financial_summary.dart';
import '../../../../themes/app_colors.dart';
import '../../../../widgets/animated_counter.dart';

class MonthlyOverviewCard extends StatelessWidget {
  const MonthlyOverviewCard({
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

    final monthlyIn = summary.monthlyCashInMinorUnits;
    final monthlyOut = summary.monthlyCashOutMinorUnits;
    final total = monthlyIn + monthlyOut;
    final inRatio = total > 0 ? monthlyIn / total : 0.5;
    final monthlyNet = summary.monthlyNetMinorUnits;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormatter.monthYear(DateTime.now()),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Monthly Overview · ${summary.monthlyTransactionCount} entries',
                    style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Net',
                    style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                  ),
                  AnimatedCurrencyCounter(
                    amountMinorUnits: monthlyNet,
                    currency: currency,
                    showSign: true,
                    style: textTheme.titleSmall?.copyWith(
                      color: monthlyNet >= 0 ? colors.cashIn : colors.cashOut,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? Container(color: colors.subtleSurface)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final inWidth = constraints.maxWidth * inRatio;
                        return Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              width: inWidth,
                              color: colors.cashIn,
                            ),
                            Expanded(
                              child: Container(color: colors.cashOut),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _LegendValue(
                dotColor: colors.cashIn,
                label: 'Income',
                value: CurrencyFormatter.format(monthlyIn, currency),
              ),
              _LegendValue(
                dotColor: colors.cashOut,
                label: 'Expense',
                value: CurrencyFormatter.format(monthlyOut, currency),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendValue extends StatelessWidget {
  const _LegendValue({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  final Color dotColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}
