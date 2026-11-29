import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/analytics_data.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../providers/analytics_provider.dart';
import '../widgets/analytics_period_navigator.dart';
import '../widgets/analytics_period_selector.dart';
import '../widgets/analytics_summary_row.dart';
import '../widgets/category_breakdown_chart.dart';
import '../widgets/description_breakdown_chart.dart';
import '../widgets/income_expense_bar_chart.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.cashFlowColors;
    final period = ref.watch(analyticsPeriodProvider);
    final referenceDate = ref.watch(analyticsReferenceDateProvider);
    final refNotifier = ref.read(analyticsReferenceDateProvider.notifier);
    final breakdownMode = ref.watch(analyticsBreakdownModeProvider);
    final breakdownType = ref.watch(analyticsBreakdownTypeProvider);
    final analytics = ref.watch(analyticsDataProvider);
    final transactions = ref.watch(allTransactionsProvider).value ?? const [];
    final activeAccount = ref.watch(activeAccountProvider);
    final currency = activeAccount.currency;

    final now = DateTime.now();
    var earliestYear = now.year;
    for (final tx in transactions) {
      if (tx.dateTime.year < earliestYear) {
        earliestYear = tx.dateTime.year;
      }
    }

    final isIncomeType = breakdownType == TransactionType.cashIn;
    final breakdownTotal = isIncomeType
        ? analytics.totalIncomeMinorUnits
        : analytics.totalExpenseMinorUnits;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Analytics'),
            Text(
              activeAccount.name,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                  ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.accent,
          onRefresh: () async {
            ref.invalidate(allTransactionsRawProvider);
            await Future<void>.delayed(const Duration(milliseconds: 250));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              AnalyticsPeriodSelector(
                selected: period,
                onChanged: (next) {
                  ref.read(analyticsPeriodProvider.notifier).setPeriod(next);
                },
              ),
              const SizedBox(height: 10),
              AnalyticsPeriodNavigator(
                period: period,
                periodTitle: analytics.periodTitle,
                referenceDate: referenceDate,
                canGoNext: refNotifier.canStepNext(period),
                earliestYear: earliestYear,
                onPrevious: () => refNotifier.stepPrevious(period),
                onNext: () => refNotifier.stepNext(period),
                onSelectDate: refNotifier.selectDate,
                onResetToday: refNotifier.resetToToday,
              ),
              const SizedBox(height: 16),
              if (transactions.isEmpty)
                Container(
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: const EmptyStateWidget(
                    icon: LucideIcons.chartColumn,
                    title: 'No financial insights yet',
                    subtitle:
                        'Add Cash In or Cash Out entries to visualize income, expenses, and category or description breakdowns.',
                  ),
                )
              else ...[
                AnalyticsSummaryRow(data: analytics, currency: currency),
                const SizedBox(height: 16),
                IncomeExpenseBarChart(
                  data: analytics,
                  currency: currency,
                  onDrillDownMonth: (month) {
                    ref
                        .read(analyticsPeriodProvider.notifier)
                        .setPeriod(AnalyticsPeriod.monthly);
                    refNotifier.selectDate(
                      DateTime(referenceDate.year, month, 1),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Breakdown Mode (Category vs Description) & Type (Out vs In)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.cardBorder),
                        ),
                        child: Row(
                          children: AnalyticsBreakdownMode.values.map((mode) {
                            final selected = mode == breakdownMode;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  AppHaptics.selection();
                                  ref
                                      .read(
                                        analyticsBreakdownModeProvider.notifier,
                                      )
                                      .setMode(mode);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.accentSurface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    mode.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? colors.accent
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.cardBorder),
                        ),
                        child: Row(
                          children: TransactionType.values.map((t) {
                            final selected = t == breakdownType;
                            final c = t == TransactionType.cashIn
                                ? colors.cashIn
                                : colors.cashOut;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  AppHaptics.selection();
                                  ref
                                      .read(
                                        analyticsBreakdownTypeProvider.notifier,
                                      )
                                      .setType(t);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected ? c : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    t == TransactionType.cashIn ? 'In' : 'Out',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (breakdownMode == AnalyticsBreakdownMode.byCategory)
                  CategoryBreakdownChart(
                    items: isIncomeType
                        ? analytics.incomeBreakdown
                        : analytics.expenseBreakdown,
                    totalMinorUnits: breakdownTotal,
                    currency: currency,
                    type: breakdownType,
                  )
                else
                  DescriptionBreakdownChart(
                    items: isIncomeType
                        ? analytics.incomeDescriptionBreakdown
                        : analytics.expenseDescriptionBreakdown,
                    totalMinorUnits: breakdownTotal,
                    currency: currency,
                    type: breakdownType,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
