import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/category_model.dart';
import '../../../../themes/app_colors.dart';
import '../providers/transactions_provider.dart';

class TransactionFilterBar extends StatelessWidget {
  const TransactionFilterBar({
    super.key,
    required this.filter,
    required this.categories,
    required this.searchController,
    required this.onSearchChanged,
    required this.onTypeChanged,
    required this.onPickDateFilter,
    required this.onPickCategoryFilter,
    required this.onClearFilters,
  });

  final TransactionFilterState filter;
  final List<CashCategory> categories;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TransactionType?> onTypeChanged;
  final VoidCallback onPickDateFilter;
  final VoidCallback onPickCategoryFilter;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;

    final selectedCategoryName = filter.categoryId == null
        ? null
        : categories
            .where((c) => c.id == filter.categoryId)
            .map((c) => c.name)
            .firstOrNull;

    String dateLabel = filter.datePreset.label;
    if (filter.datePreset == DateFilterPreset.specificDate &&
        filter.specificDate != null) {
      dateLabel = DateFormatter.shortDate(filter.specificDate!);
    } else if (filter.datePreset == DateFilterPreset.custom &&
        filter.customDateRange != null) {
      final range = filter.customDateRange!;
      dateLabel =
          '${DateFormatter.dayMonth(range.start)} – ${DateFormatter.dayMonth(range.end)}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search by description, category, or notes',
            prefixIcon: Icon(LucideIcons.search, size: 18, color: colors.textMuted),
            suffixIcon: filter.searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(LucideIcons.x, size: 17, color: colors.textMuted),
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged('');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.subtleSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Row(
            children: [
              _SegmentPill(
                label: 'All',
                selected: filter.typeFilter == null,
                activeColor: colors.accent,
                onTap: () => onTypeChanged(null),
              ),
              _SegmentPill(
                label: 'Cash In',
                selected: filter.typeFilter == TransactionType.cashIn,
                activeColor: colors.cashIn,
                onTap: () => onTypeChanged(TransactionType.cashIn),
              ),
              _SegmentPill(
                label: 'Cash Out',
                selected: filter.typeFilter == TransactionType.cashOut,
                activeColor: colors.cashOut,
                onTap: () => onTypeChanged(TransactionType.cashOut),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipButton(
                icon: LucideIcons.calendar,
                label: dateLabel,
                active: filter.datePreset != DateFilterPreset.all,
                onTap: onPickDateFilter,
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                icon: LucideIcons.tag,
                label: selectedCategoryName ?? 'All Categories',
                active: filter.categoryId != null,
                onTap: onPickCategoryFilter,
              ),
              if (filter.hasActiveFilters) ...[
                const SizedBox(width: 8),
                ActionChip(
                  avatar: Icon(LucideIcons.x, size: 14, color: colors.cashOut),
                  label: Text(
                    'Reset',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.cashOut,
                    ),
                  ),
                  backgroundColor: colors.cashOutSurface,
                  side: BorderSide(color: colors.cashOutBorder),
                  onPressed: () {
                    AppHaptics.selection();
                    searchController.clear();
                    onClearFilters();
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return InkWell(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? colors.accentSurface : colors.cardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? colors.accent : colors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? colors.accent : colors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? colors.accent : colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
