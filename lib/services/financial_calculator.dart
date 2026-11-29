import '../core/constants/app_constants.dart';
import '../core/constants/default_categories.dart';
import '../core/utils/date_formatter.dart';
import '../models/analytics_data.dart';
import '../models/category_model.dart';
import '../models/financial_summary.dart';
import '../models/transaction_model.dart';

class FinancialCalculator {
  FinancialCalculator._();

  static FinancialSummary computeSummary({
    required List<CashTransaction> transactions,
    required int openingBalanceMinorUnits,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    var totalCashIn = 0;
    var totalCashOut = 0;
    var monthlyCashIn = 0;
    var monthlyCashOut = 0;
    var monthlyCount = 0;

    for (final tx in transactions) {
      final inCurrentMonth =
          tx.dateTime.year == reference.year &&
          tx.dateTime.month == reference.month;

      if (tx.type == TransactionType.cashIn) {
        totalCashIn += tx.amountMinorUnits;
        if (inCurrentMonth) {
          monthlyCashIn += tx.amountMinorUnits;
          monthlyCount++;
        }
      } else {
        totalCashOut += tx.amountMinorUnits;
        if (inCurrentMonth) {
          monthlyCashOut += tx.amountMinorUnits;
          monthlyCount++;
        }
      }
    }

    return FinancialSummary(
      openingBalanceMinorUnits: openingBalanceMinorUnits,
      totalCashInMinorUnits: totalCashIn,
      totalCashOutMinorUnits: totalCashOut,
      monthlyCashInMinorUnits: monthlyCashIn,
      monthlyCashOutMinorUnits: monthlyCashOut,
      totalTransactionCount: transactions.length,
      monthlyTransactionCount: monthlyCount,
    );
  }

  static AnalyticsData computeAnalytics({
    required List<CashTransaction> transactions,
    required List<CashCategory> categories,
    required AnalyticsPeriod period,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final categoryMap = {for (final c in categories) c.id: c};

    late final DateTime rangeStart;
    late final DateTime rangeEnd;
    late final String periodTitle;
    late final List<PeriodBucketPoint> buckets;

    switch (period) {
      case AnalyticsPeriod.weekly:
        rangeStart = today.subtract(const Duration(days: 6));
        rangeEnd = today.add(const Duration(days: 1));
        periodTitle =
            '${DateFormatter.dayMonth(rangeStart)} – ${DateFormatter.dayMonth(today)}';
        buckets = _buildWeeklyBuckets(transactions, rangeStart);
      case AnalyticsPeriod.monthly:
        rangeStart = DateTime(reference.year, reference.month, 1);
        rangeEnd = DateTime(reference.year, reference.month + 1, 1);
        periodTitle = DateFormatter.monthYear(reference);
        buckets = _buildMonthlyBuckets(transactions, reference);
      case AnalyticsPeriod.yearly:
        rangeStart = DateTime(reference.year, 1, 1);
        rangeEnd = DateTime(reference.year + 1, 1, 1);
        periodTitle = '${reference.year}';
        buckets = _buildYearlyBuckets(transactions, reference.year);
    }

    final scoped = transactions
        .where(
          (tx) =>
              !tx.dateTime.isBefore(rangeStart) && tx.dateTime.isBefore(rangeEnd),
        )
        .toList();

    var totalIncome = 0;
    var totalExpense = 0;
    for (final tx in scoped) {
      if (tx.isCashIn) {
        totalIncome += tx.amountMinorUnits;
      } else {
        totalExpense += tx.amountMinorUnits;
      }
    }

    final weekStart = today.subtract(const Duration(days: 6));
    final weekEnd = today.add(const Duration(days: 1));
    var weeklySpending = 0;
    for (final tx in transactions) {
      if (tx.isCashOut &&
          !tx.dateTime.isBefore(weekStart) &&
          tx.dateTime.isBefore(weekEnd)) {
        weeklySpending += tx.amountMinorUnits;
      }
    }

    return AnalyticsData(
      period: period,
      periodTitle: periodTitle,
      totalIncomeMinorUnits: totalIncome,
      totalExpenseMinorUnits: totalExpense,
      buckets: buckets,
      expenseBreakdown: _buildCategoryBreakdown(
        scoped,
        TransactionType.cashOut,
        totalExpense,
        categoryMap,
      ),
      incomeBreakdown: _buildCategoryBreakdown(
        scoped,
        TransactionType.cashIn,
        totalIncome,
        categoryMap,
      ),
      weeklySpendingMinorUnits: weeklySpending,
      expenseDescriptionBreakdown: _buildDescriptionBreakdown(
        scoped,
        TransactionType.cashOut,
        totalExpense,
        categoryMap,
      ),
      incomeDescriptionBreakdown: _buildDescriptionBreakdown(
        scoped,
        TransactionType.cashIn,
        totalIncome,
        categoryMap,
      ),
    );
  }

  static List<PeriodBucketPoint> _buildWeeklyBuckets(
    List<CashTransaction> transactions,
    DateTime rangeStart,
  ) {
    final buckets = <PeriodBucketPoint>[];
    for (var i = 0; i < 7; i++) {
      final day = rangeStart.add(Duration(days: i));
      var cashIn = 0;
      var cashOut = 0;
      for (final tx in transactions) {
        if (DateFormatter.isSameDay(tx.dateTime, day)) {
          if (tx.isCashIn) {
            cashIn += tx.amountMinorUnits;
          } else {
            cashOut += tx.amountMinorUnits;
          }
        }
      }
      buckets.add(
        PeriodBucketPoint(
          label: DateFormatter.weekday(day),
          cashInMinorUnits: cashIn,
          cashOutMinorUnits: cashOut,
        ),
      );
    }
    return buckets;
  }

  static List<PeriodBucketPoint> _buildMonthlyBuckets(
    List<CashTransaction> transactions,
    DateTime reference,
  ) {
    final daysInMonth = DateTime(reference.year, reference.month + 1, 0).day;
    final ranges = <(String, int, int)>[
      ('1–7', 1, 7),
      ('8–14', 8, 14),
      ('15–21', 15, 21),
      ('22–$daysInMonth', 22, daysInMonth),
    ];

    return ranges.map((range) {
      var cashIn = 0;
      var cashOut = 0;
      for (final tx in transactions) {
        if (tx.dateTime.year == reference.year &&
            tx.dateTime.month == reference.month &&
            tx.dateTime.day >= range.$2 &&
            tx.dateTime.day <= range.$3) {
          if (tx.isCashIn) {
            cashIn += tx.amountMinorUnits;
          } else {
            cashOut += tx.amountMinorUnits;
          }
        }
      }
      return PeriodBucketPoint(
        label: range.$1,
        cashInMinorUnits: cashIn,
        cashOutMinorUnits: cashOut,
      );
    }).toList();
  }

  static List<PeriodBucketPoint> _buildYearlyBuckets(
    List<CashTransaction> transactions,
    int year,
  ) {
    return List.generate(12, (index) {
      final month = index + 1;
      var cashIn = 0;
      var cashOut = 0;
      for (final tx in transactions) {
        if (tx.dateTime.year == year && tx.dateTime.month == month) {
          if (tx.isCashIn) {
            cashIn += tx.amountMinorUnits;
          } else {
            cashOut += tx.amountMinorUnits;
          }
        }
      }
      return PeriodBucketPoint(
        label: DateFormatter.shortMonth(DateTime(year, month, 1)),
        cashInMinorUnits: cashIn,
        cashOutMinorUnits: cashOut,
      );
    });
  }

  static List<CategoryBreakdownItem> _buildCategoryBreakdown(
    List<CashTransaction> scoped,
    TransactionType type,
    int totalMinorUnits,
    Map<String, CashCategory> categoryMap,
  ) {
    final totalsByCategory = <String, int>{};
    final countsByCategory = <String, int>{};

    for (final tx in scoped) {
      if (tx.type != type) continue;
      totalsByCategory.update(
        tx.categoryId,
        (prev) => prev + tx.amountMinorUnits,
        ifAbsent: () => tx.amountMinorUnits,
      );
      countsByCategory.update(
        tx.categoryId,
        (prev) => prev + 1,
        ifAbsent: () => 1,
      );
    }

    final items = <CategoryBreakdownItem>[];
    for (final entry in totalsByCategory.entries) {
      final category = categoryMap[entry.key] ??
          CashCategory(
            id: entry.key,
            name: 'Other',
            type: type,
            iconKey: 'tag',
            colorValue: 0xFF64748B,
            isDefault: true,
            sortOrder: 99,
            createdAt: DateTime.now(),
          );
      final percentage =
          totalMinorUnits > 0 ? (entry.value / totalMinorUnits) * 100.0 : 0.0;
      items.add(
        CategoryBreakdownItem(
          category: category,
          amountMinorUnits: entry.value,
          transactionCount: countsByCategory[entry.key] ?? 0,
          percentage: percentage,
        ),
      );
    }

    items.sort((a, b) => b.amountMinorUnits.compareTo(a.amountMinorUnits));
    return items;
  }

  static List<DescriptionBreakdownItem> _buildDescriptionBreakdown(
    List<CashTransaction> scoped,
    TransactionType type,
    int totalMinorUnits,
    Map<String, CashCategory> categoryMap,
  ) {
    final totalsByKey = <String, int>{};
    final countsByKey = <String, int>{};
    final displayByKey = <String, String>{};
    final catIdByKey = <String, String>{};

    for (final tx in scoped) {
      if (tx.type != type) continue;
      final trimmed = tx.description.trim();
      final display = trimmed.isEmpty ? '(No description)' : trimmed;
      final key = display.toLowerCase();

      displayByKey.putIfAbsent(key, () => display);
      catIdByKey.putIfAbsent(key, () => tx.categoryId);
      totalsByKey.update(
        key,
        (prev) => prev + tx.amountMinorUnits,
        ifAbsent: () => tx.amountMinorUnits,
      );
      countsByKey.update(key, (prev) => prev + 1, ifAbsent: () => 1);
    }

    final palette = CategoryIconRegistry.paletteColors;
    final items = <DescriptionBreakdownItem>[];
    var colorIdx = 0;

    for (final entry in totalsByKey.entries) {
      final key = entry.key;
      final cat = categoryMap[catIdByKey[key]];
      final fallbackColor = palette[colorIdx % palette.length];
      colorIdx++;
      final percentage =
          totalMinorUnits > 0 ? (entry.value / totalMinorUnits) * 100.0 : 0.0;

      items.add(
        DescriptionBreakdownItem(
          description: displayByKey[key]!,
          amountMinorUnits: entry.value,
          transactionCount: countsByKey[key] ?? 0,
          percentage: percentage,
          colorValue: cat?.colorValue ?? fallbackColor,
          iconKey: cat?.iconKey ?? 'file_text',
        ),
      );
    }

    items.sort((a, b) => b.amountMinorUnits.compareTo(a.amountMinorUnits));
    for (var i = 0; i < items.length; i++) {
      final current = items[i];
      items[i] = DescriptionBreakdownItem(
        description: current.description,
        amountMinorUnits: current.amountMinorUnits,
        transactionCount: current.transactionCount,
        percentage: current.percentage,
        colorValue: palette[i % palette.length],
        iconKey: current.iconKey,
      );
    }
    return items;
  }
}
