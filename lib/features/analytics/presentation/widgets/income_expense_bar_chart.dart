import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/analytics_data.dart';
import '../../../../themes/app_colors.dart';

class IncomeExpenseBarChart extends StatefulWidget {
  const IncomeExpenseBarChart({
    super.key,
    required this.data,
    required this.currency,
    this.onDrillDownMonth,
  });

  final AnalyticsData data;
  final CurrencyConfig currency;
  final void Function(int monthIndex)? onDrillDownMonth;

  @override
  State<IncomeExpenseBarChart> createState() => _IncomeExpenseBarChartState();
}

class _IncomeExpenseBarChartState extends State<IncomeExpenseBarChart> {
  int _selectedGroup = -1;

  @override
  void didUpdateWidget(covariant IncomeExpenseBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.period != widget.data.period ||
        oldWidget.data.periodTitle != widget.data.periodTitle) {
      _selectedGroup = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final data = widget.data;
    final currency = widget.currency;
    final factor = currency.minorUnitsFactor.toDouble();

    var maxMinor = 0;
    for (final b in data.buckets) {
      maxMinor = math.max(
        maxMinor,
        math.max(b.cashInMinorUnits, b.cashOutMinorUnits),
      );
    }
    final maxY = maxMinor > 0 ? (maxMinor / factor) * 1.22 : 100.0;
    final rodWidth = data.buckets.length > 8 ? 6.0 : 10.0;

    final selectedBucket =
        _selectedGroup >= 0 && _selectedGroup < data.buckets.length
            ? data.buckets[_selectedGroup]
            : null;

    return RepaintBoundary(
      child: Container(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Income vs Expense', style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${data.periodTitle} · Tap any bar to inspect',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                _ChartLegendDot(color: colors.cashIn, label: 'In'),
                const SizedBox(width: 12),
                _ChartLegendDot(color: colors.cashOut, label: 'Out'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  minY: 0,
                  groupsSpace: data.buckets.length > 8 ? 10 : 18,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: colors.cardBorder,
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.spot == null) {
                        return;
                      }
                      final idx = response.spot!.touchedBarGroupIndex;
                      if (idx != _selectedGroup && idx >= 0) {
                        AppHaptics.selection();
                        setState(() => _selectedGroup = idx);
                      }
                    },
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => colors.textPrimary,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final bucket = data.buckets[group.x];
                        final isCashIn = rodIndex == 0;
                        final amount = isCashIn
                            ? bucket.cashInMinorUnits
                            : bucket.cashOutMinorUnits;
                        return BarTooltipItem(
                          '${bucket.label} · ${isCashIn ? 'In' : 'Out'}\n${CurrencyFormatter.format(amount, currency)}',
                          TextStyle(
                            color: colors.cardSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        interval: maxY / 4,
                        getTitlesWidget: (value, meta) {
                          if (value == 0) {
                            return const SizedBox.shrink();
                          }
                          final minor = (value * factor).round();
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              CurrencyFormatter.formatCompact(minor, currency),
                              style: TextStyle(
                                fontSize: 10,
                                color: colors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= data.buckets.length) {
                            return const SizedBox.shrink();
                          }
                          if (data.buckets.length == 12 &&
                              idx.isOdd &&
                              idx != _selectedGroup) {
                            return const SizedBox.shrink();
                          }
                          final isSelected = idx == _selectedGroup;
                          return SideTitleWidget(
                            meta: meta,
                            space: 6,
                            child: Text(
                              data.buckets[idx].label,
                              style: TextStyle(
                                fontSize: 11,
                                color: isSelected
                                    ? colors.accent
                                    : colors.textMuted,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(data.buckets.length, (i) {
                    final b = data.buckets[i];
                    final dimmed =
                        _selectedGroup >= 0 && _selectedGroup != i;
                    return BarChartGroupData(
                      x: i,
                      barsSpace: 3,
                      barRods: [
                        BarChartRodData(
                          toY: b.cashInMinorUnits / factor,
                          color: dimmed
                              ? colors.cashIn.withValues(alpha: 0.35)
                              : colors.cashIn,
                          width: rodWidth,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                        BarChartRodData(
                          toY: b.cashOutMinorUnits / factor,
                          color: dimmed
                              ? colors.cashOut.withValues(alpha: 0.35)
                              : colors.cashOut,
                          width: rodWidth,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              ),
            ),
            if (selectedBucket != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedBucket.label,
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'In ${CurrencyFormatter.format(selectedBucket.cashInMinorUnits, currency, trimTrailingZeroDecimals: true)} · Out ${CurrencyFormatter.format(selectedBucket.cashOutMinorUnits, currency, trimTrailingZeroDecimals: true)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (data.period == AnalyticsPeriod.yearly &&
                        widget.onDrillDownMonth != null)
                      TextButton.icon(
                        onPressed: () {
                          AppHaptics.selection();
                          widget.onDrillDownMonth!(_selectedGroup + 1);
                        },
                        icon: const Icon(LucideIcons.arrowUpRight, size: 14),
                        label: Text('Open ${selectedBucket.label}'),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.accent,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
