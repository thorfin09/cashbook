import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/analytics_data.dart';
import '../../../../themes/app_colors.dart';

class AnalyticsPeriodNavigator extends StatelessWidget {
  const AnalyticsPeriodNavigator({
    super.key,
    required this.period,
    required this.periodTitle,
    required this.referenceDate,
    required this.canGoNext,
    required this.earliestYear,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectDate,
    required this.onResetToday,
  });

  final AnalyticsPeriod period;
  final String periodTitle;
  final DateTime referenceDate;
  final bool canGoNext;
  final int earliestYear;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onResetToday;

  Future<void> _openPeriodPicker(BuildContext context) async {
    AppHaptics.selection();
    final now = DateTime.now();

    if (period == AnalyticsPeriod.weekly) {
      final picked = await showDatePicker(
        context: context,
        initialDate: referenceDate.isAfter(now) ? now : referenceDate,
        firstDate: DateTime(earliestYear, 1, 1),
        lastDate: now,
      );
      if (picked != null) onSelectDate(picked);
      return;
    }

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => _MonthYearPickerSheet(
        period: period,
        initialDate: referenceDate,
        earliestYear: earliestYear,
        onSelect: (dt) {
          Navigator.of(ctx).pop();
          onSelectDate(dt);
        },
        onResetToday: () {
          Navigator.of(ctx).pop();
          onResetToday();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous ${period.label}',
            onPressed: () {
              AppHaptics.selection();
              onPrevious();
            },
            style: IconButton.styleFrom(
              backgroundColor: colors.subtleSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: Icon(
              LucideIcons.chevronLeft,
              size: 18,
              color: colors.textPrimary,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => _openPeriodPicker(context),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.calendar,
                      size: 15,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        periodTitle,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      LucideIcons.chevronDown,
                      size: 15,
                      color: colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next ${period.label}',
            onPressed: canGoNext
                ? () {
                    AppHaptics.selection();
                    onNext();
                  }
                : null,
            style: IconButton.styleFrom(
              backgroundColor: colors.subtleSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: canGoNext
                  ? colors.textPrimary
                  : colors.textMuted.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  const _MonthYearPickerSheet({
    required this.period,
    required this.initialDate,
    required this.earliestYear,
    required this.onSelect,
    required this.onResetToday,
  });

  final AnalyticsPeriod period;
  final DateTime initialDate;
  final int earliestYear;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onResetToday;

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialDate.year;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final minYear = widget.earliestYear < now.year - 5
        ? widget.earliestYear
        : now.year - 5;
    final years = [
      for (var y = now.year; y >= minYear; y--) y,
    ];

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
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                widget.period == AnalyticsPeriod.yearly
                    ? 'Select Year'
                    : 'Select Month & Year',
                style: textTheme.titleLarge,
              ),
              const Spacer(),
              TextButton(
                onPressed: widget.onResetToday,
                child: const Text('Current'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: years.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, index) {
                final yr = years[index];
                final isSelected = yr == _selectedYear;
                return ChoiceChip(
                  label: Text('$yr'),
                  selected: isSelected,
                  showCheckmark: false,
                  selectedColor: colors.accentSurface,
                  backgroundColor: colors.subtleSurface,
                  side: BorderSide(
                    color: isSelected ? colors.accent : colors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isSelected ? colors.accent : colors.textPrimary,
                  ),
                  onSelected: (_) {
                    AppHaptics.selection();
                    if (widget.period == AnalyticsPeriod.yearly) {
                      widget.onSelect(DateTime(yr, 1, 1));
                    } else {
                      setState(() => _selectedYear = yr);
                    }
                  },
                );
              },
            ),
          ),
          if (widget.period == AnalyticsPeriod.monthly) ...[
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.1,
              ),
              itemCount: 12,
              itemBuilder: (ctx, index) {
                final month = index + 1;
                final isFuture =
                    _selectedYear == now.year && month > now.month;
                final isSelected =
                    _selectedYear == widget.initialDate.year &&
                    month == widget.initialDate.month;
                final label = DateFormatter.shortMonth(
                  DateTime(_selectedYear, month, 1),
                );

                return InkWell(
                  onTap: isFuture
                      ? null
                      : () {
                          AppHaptics.selection();
                          widget.onSelect(DateTime(_selectedYear, month, 1));
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accent
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.cardBorder,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isFuture
                            ? colors.textMuted.withValues(alpha: 0.4)
                            : isSelected
                                ? Colors.white
                                : colors.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
