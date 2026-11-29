import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/analytics_data.dart';
import '../../../../services/financial_calculator.dart';
import '../../../../themes/theme_provider.dart';

class AnalyticsPeriodNotifier extends Notifier<AnalyticsPeriod> {
  @override
  AnalyticsPeriod build() => AnalyticsPeriod.monthly;

  void setPeriod(AnalyticsPeriod period) {
    state = period;
  }
}

final analyticsPeriodProvider =
    NotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>(
  AnalyticsPeriodNotifier.new,
);

class AnalyticsReferenceDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();

  void stepPrevious(AnalyticsPeriod period) {
    switch (period) {
      case AnalyticsPeriod.weekly:
        state = state.subtract(const Duration(days: 7));
      case AnalyticsPeriod.monthly:
        state = DateTime(state.year, state.month - 1, 1);
      case AnalyticsPeriod.yearly:
        state = DateTime(state.year - 1, state.month, 1);
    }
  }

  void stepNext(AnalyticsPeriod period) {
    final now = DateTime.now();
    late final DateTime candidate;
    switch (period) {
      case AnalyticsPeriod.weekly:
        candidate = state.add(const Duration(days: 7));
        if (candidate.isAfter(now)) {
          state = now;
        } else {
          state = candidate;
        }
      case AnalyticsPeriod.monthly:
        candidate = DateTime(state.year, state.month + 1, 1);
        final currentMonth = DateTime(now.year, now.month, 1);
        state = candidate.isAfter(currentMonth) ? currentMonth : candidate;
      case AnalyticsPeriod.yearly:
        final nextYear = state.year + 1;
        state = DateTime(nextYear > now.year ? now.year : nextYear, 1, 1);
    }
  }

  void selectDate(DateTime date) {
    final now = DateTime.now();
    state = date.isAfter(now) ? now : date;
  }

  void resetToToday() {
    state = DateTime.now();
  }

  bool canStepNext(AnalyticsPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case AnalyticsPeriod.weekly:
        final today = DateTime(now.year, now.month, now.day);
        final refDay = DateTime(state.year, state.month, state.day);
        return refDay.isBefore(today);
      case AnalyticsPeriod.monthly:
        return state.year < now.year ||
            (state.year == now.year && state.month < now.month);
      case AnalyticsPeriod.yearly:
        return state.year < now.year;
    }
  }
}

final analyticsReferenceDateProvider =
    NotifierProvider<AnalyticsReferenceDateNotifier, DateTime>(
  AnalyticsReferenceDateNotifier.new,
);

class AnalyticsBreakdownModeNotifier extends Notifier<AnalyticsBreakdownMode> {
  @override
  AnalyticsBreakdownMode build() => AnalyticsBreakdownMode.byCategory;

  void setMode(AnalyticsBreakdownMode mode) {
    state = mode;
  }
}

final analyticsBreakdownModeProvider =
    NotifierProvider<AnalyticsBreakdownModeNotifier, AnalyticsBreakdownMode>(
  AnalyticsBreakdownModeNotifier.new,
);

class AnalyticsBreakdownTypeNotifier extends Notifier<TransactionType> {
  @override
  TransactionType build() => TransactionType.cashOut;

  void setType(TransactionType type) {
    state = type;
  }
}

final analyticsBreakdownTypeProvider =
    NotifierProvider<AnalyticsBreakdownTypeNotifier, TransactionType>(
  AnalyticsBreakdownTypeNotifier.new,
);

final analyticsDataProvider = Provider<AnalyticsData>((ref) {
  final transactions = ref.watch(allTransactionsProvider).value ?? const [];
  final categories = ref.watch(allCategoriesProvider).value ?? const [];
  final period = ref.watch(analyticsPeriodProvider);
  final referenceDate = ref.watch(analyticsReferenceDateProvider);

  return FinancialCalculator.computeAnalytics(
    transactions: transactions,
    categories: categories,
    period: period,
    now: referenceDate,
  );
});
