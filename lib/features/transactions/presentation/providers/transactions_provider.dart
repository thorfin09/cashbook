import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../models/transaction_model.dart';
import '../../../../themes/theme_provider.dart';

enum DateFilterPreset {
  all('All Dates'),
  today('Today'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  specificDate('Specific Date'),
  custom('Custom Range');

  const DateFilterPreset(this.label);
  final String label;
}

class TransactionFilterState {
  const TransactionFilterState({
    this.typeFilter,
    this.searchQuery = '',
    this.datePreset = DateFilterPreset.all,
    this.specificDate,
    this.customDateRange,
    this.categoryId,
  });

  final TransactionType? typeFilter;
  final String searchQuery;
  final DateFilterPreset datePreset;
  final DateTime? specificDate;
  final DateTimeRange? customDateRange;
  final String? categoryId;

  bool get hasActiveFilters =>
      typeFilter != null ||
      searchQuery.trim().isNotEmpty ||
      datePreset != DateFilterPreset.all ||
      categoryId != null;

  TransactionFilterState copyWith({
    TransactionType? Function()? typeFilter,
    String? searchQuery,
    DateFilterPreset? datePreset,
    DateTime? Function()? specificDate,
    DateTimeRange? Function()? customDateRange,
    String? Function()? categoryId,
  }) {
    return TransactionFilterState(
      typeFilter: typeFilter != null ? typeFilter() : this.typeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      datePreset: datePreset ?? this.datePreset,
      specificDate: specificDate != null ? specificDate() : this.specificDate,
      customDateRange:
          customDateRange != null ? customDateRange() : this.customDateRange,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
    );
  }
}

class TransactionFilterNotifier extends Notifier<TransactionFilterState> {
  @override
  TransactionFilterState build() => const TransactionFilterState();

  void setTypeFilter(TransactionType? type) {
    state = state.copyWith(typeFilter: () => type);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setDatePreset(
    DateFilterPreset preset, {
    DateTime? specificDate,
    DateTimeRange? customRange,
  }) {
    state = state.copyWith(
      datePreset: preset,
      specificDate: () =>
          preset == DateFilterPreset.specificDate ? specificDate : null,
      customDateRange: () =>
          preset == DateFilterPreset.custom ? customRange : null,
    );
  }

  void setCategoryId(String? categoryId) {
    state = state.copyWith(categoryId: () => categoryId);
  }

  void clearAll() {
    state = const TransactionFilterState();
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilterState>(
  TransactionFilterNotifier.new,
);

class TransactionDateGroup {
  const TransactionDateGroup({
    required this.date,
    required this.transactions,
    required this.netMinorUnits,
  });

  final DateTime date;
  final List<CashTransaction> transactions;
  final int netMinorUnits;
}

final filteredTransactionsProvider = Provider<List<CashTransaction>>((ref) {
  final all = ref.watch(allTransactionsProvider).value ?? const [];
  final filter = ref.watch(transactionFilterProvider);
  final categoriesById = ref.watch(categoriesByIdProvider);
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);

  final query = filter.searchQuery.trim().toLowerCase();

  return all.where((tx) {
    if (filter.typeFilter != null && tx.type != filter.typeFilter) {
      return false;
    }

    if (filter.categoryId != null && tx.categoryId != filter.categoryId) {
      return false;
    }

    if (query.isNotEmpty) {
      final descMatch = tx.description.toLowerCase().contains(query);
      final notesMatch = (tx.notes ?? '').toLowerCase().contains(query);
      final catName =
          (categoriesById[tx.categoryId]?.name ?? '').toLowerCase();
      final catMatch = catName.contains(query);
      if (!descMatch && !notesMatch && !catMatch) {
        return false;
      }
    }

    switch (filter.datePreset) {
      case DateFilterPreset.all:
        break;
      case DateFilterPreset.today:
        if (!DateFormatter.isSameDay(tx.dateTime, now)) return false;
      case DateFilterPreset.thisWeek:
        final weekStart = todayStart.subtract(
          Duration(days: now.weekday - 1),
        );
        final weekEnd = weekStart.add(const Duration(days: 7));
        if (tx.dateTime.isBefore(weekStart) || !tx.dateTime.isBefore(weekEnd)) {
          return false;
        }
      case DateFilterPreset.thisMonth:
        if (tx.dateTime.year != now.year || tx.dateTime.month != now.month) {
          return false;
        }
      case DateFilterPreset.specificDate:
        final picked = filter.specificDate;
        if (picked != null && !DateFormatter.isSameDay(tx.dateTime, picked)) {
          return false;
        }
      case DateFilterPreset.custom:
        final range = filter.customDateRange;
        if (range != null) {
          final start = DateFormatter.dateOnly(range.start);
          final endExclusive = DateFormatter.dateOnly(range.end).add(
            const Duration(days: 1),
          );
          if (tx.dateTime.isBefore(start) ||
              !tx.dateTime.isBefore(endExclusive)) {
            return false;
          }
        }
    }

    return true;
  }).toList();
});

final groupedTransactionsProvider = Provider<List<TransactionDateGroup>>((ref) {
  final filtered = ref.watch(filteredTransactionsProvider);
  if (filtered.isEmpty) return const [];

  final groupsMap = <DateTime, List<CashTransaction>>{};
  for (final tx in filtered) {
    final dayKey = DateFormatter.dateOnly(tx.dateTime);
    groupsMap.putIfAbsent(dayKey, () => []).add(tx);
  }

  final sortedDays = groupsMap.keys.toList()
    ..sort((a, b) => b.compareTo(a));

  return sortedDays.map((day) {
    final items = groupsMap[day]!;
    var net = 0;
    for (final tx in items) {
      net += tx.isCashIn ? tx.amountMinorUnits : -tx.amountMinorUnits;
    }
    return TransactionDateGroup(
      date: day,
      transactions: items,
      netMinorUnits: net,
    );
  }).toList();
});
