import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/analytics_data.dart';
import '../../../../themes/app_colors.dart';
import '../../../../widgets/category_icon_badge.dart';
import '../../../../widgets/empty_state_widget.dart';

class CategoryBreakdownChart extends StatefulWidget {
  const CategoryBreakdownChart({
    super.key,
    required this.items,
    required this.totalMinorUnits,
    required this.currency,
    this.type = TransactionType.cashOut,
  });

  final List<CategoryBreakdownItem> items;
  final int totalMinorUnits;
  final CurrencyConfig currency;
  final TransactionType type;

  @override
  State<CategoryBreakdownChart> createState() => _CategoryBreakdownChartState();
}

class _CategoryBreakdownChartState extends State<CategoryBreakdownChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final isIn = widget.type == TransactionType.cashIn;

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
            Text(
              isIn ? 'Category Income Breakdown' : 'Category Expense Breakdown',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              widget.items.isEmpty
                  ? 'No ${isIn ? 'income' : 'expenses'} recorded in this period'
                  : 'Tap a slice or row to inspect share',
              style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
            if (widget.items.isEmpty)
              EmptyStateWidget(
                icon: LucideIcons.pieChart,
                title: isIn ? 'No Income Data' : 'No Expense Data',
                subtitle:
                    '${isIn ? 'Income' : 'Expenses'} recorded for this period will appear here.',
              )
            else ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 54,
                        sectionsSpace: 2,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (!event.isInterestedForInteractions ||
                                response == null ||
                                response.touchedSection == null) {
                              return;
                            }
                            final idx = response
                                .touchedSection!.touchedSectionIndex;
                            if (idx != _touchedIndex && idx >= 0) {
                              AppHaptics.selection();
                            }
                            setState(() => _touchedIndex = idx);
                          },
                        ),
                        sections: List.generate(widget.items.length, (i) {
                          final item = widget.items[i];
                          final isTouched = i == _touchedIndex;
                          return PieChartSectionData(
                            color: Color(item.category.colorValue),
                            value: item.amountMinorUnits.toDouble(),
                            radius: isTouched ? 34 : 26,
                            showTitle: false,
                          );
                        }),
                      ),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                    ),
                    SizedBox(
                      width: 96,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _touchedIndex >= 0 &&
                                    _touchedIndex < widget.items.length
                                ? widget.items[_touchedIndex].category.name
                                : (isIn ? 'Total In' : 'Total Spent'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.format(
                              _touchedIndex >= 0 &&
                                      _touchedIndex < widget.items.length
                                  ? widget.items[_touchedIndex].amountMinorUnits
                                  : widget.totalMinorUnits,
                              widget.currency,
                              trimTrailingZeroDecimals: true,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Column(
                children: List.generate(widget.items.length, (index) {
                  final item = widget.items[index];
                  final catColor = Color(item.category.colorValue);
                  final selected = index == _touchedIndex;

                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < widget.items.length - 1 ? 10 : 0,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        AppHaptics.selection();
                        setState(() {
                          _touchedIndex = _touchedIndex == index ? -1 : index;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: selected
                              ? catColor.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CategoryIconBadge.fromCategory(
                                  item.category,
                                  size: 36,
                                  iconSize: 17,
                                  borderRadius: 11,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.category.name,
                                        style: textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${item.transactionCount} ${item.transactionCount == 1 ? 'entry' : 'entries'} · ${item.percentage.toStringAsFixed(1)}%',
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(
                                    item.amountMinorUnits,
                                    widget.currency,
                                  ),
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: (item.percentage / 100).clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: colors.subtleSurface,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(catColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
