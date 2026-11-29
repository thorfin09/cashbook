import 'category_model.dart';

enum AnalyticsPeriod {
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  const AnalyticsPeriod(this.label);
  final String label;
}

enum AnalyticsBreakdownMode {
  byCategory('By Category'),
  byDescription('By Description');

  const AnalyticsBreakdownMode(this.label);
  final String label;
}

class PeriodBucketPoint {
  const PeriodBucketPoint({
    required this.label,
    required this.cashInMinorUnits,
    required this.cashOutMinorUnits,
  });

  final String label;
  final int cashInMinorUnits;
  final int cashOutMinorUnits;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.amountMinorUnits,
    required this.transactionCount,
    required this.percentage,
  });

  final CashCategory category;
  final int amountMinorUnits;
  final int transactionCount;
  final double percentage;
}

class DescriptionBreakdownItem {
  const DescriptionBreakdownItem({
    required this.description,
    required this.amountMinorUnits,
    required this.transactionCount,
    required this.percentage,
    required this.colorValue,
    required this.iconKey,
  });

  final String description;
  final int amountMinorUnits;
  final int transactionCount;
  final double percentage;
  final int colorValue;
  final String iconKey;
}

class AnalyticsData {
  const AnalyticsData({
    required this.period,
    required this.periodTitle,
    required this.totalIncomeMinorUnits,
    required this.totalExpenseMinorUnits,
    required this.buckets,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
    required this.weeklySpendingMinorUnits,
    this.expenseDescriptionBreakdown = const [],
    this.incomeDescriptionBreakdown = const [],
  });

  final AnalyticsPeriod period;
  final String periodTitle;
  final int totalIncomeMinorUnits;
  final int totalExpenseMinorUnits;
  final List<PeriodBucketPoint> buckets;
  final List<CategoryBreakdownItem> expenseBreakdown;
  final List<CategoryBreakdownItem> incomeBreakdown;
  final int weeklySpendingMinorUnits;
  final List<DescriptionBreakdownItem> expenseDescriptionBreakdown;
  final List<DescriptionBreakdownItem> incomeDescriptionBreakdown;

  int get netSavingsMinorUnits =>
      totalIncomeMinorUnits - totalExpenseMinorUnits;
}
