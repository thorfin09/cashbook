/// Computed ledger totals in integer minor units (never floating point).
class FinancialSummary {
  const FinancialSummary({
    required this.openingBalanceMinorUnits,
    required this.totalCashInMinorUnits,
    required this.totalCashOutMinorUnits,
    required this.monthlyCashInMinorUnits,
    required this.monthlyCashOutMinorUnits,
    required this.totalTransactionCount,
    required this.monthlyTransactionCount,
  });

  final int openingBalanceMinorUnits;
  final int totalCashInMinorUnits;
  final int totalCashOutMinorUnits;
  final int monthlyCashInMinorUnits;
  final int monthlyCashOutMinorUnits;
  final int totalTransactionCount;
  final int monthlyTransactionCount;

  /// Net Balance = Opening Balance + Total Cash In - Total Cash Out.
  int get netBalanceMinorUnits =>
      openingBalanceMinorUnits + totalCashInMinorUnits - totalCashOutMinorUnits;

  int get monthlyNetMinorUnits =>
      monthlyCashInMinorUnits - monthlyCashOutMinorUnits;

  static const FinancialSummary empty = FinancialSummary(
    openingBalanceMinorUnits: 0,
    totalCashInMinorUnits: 0,
    totalCashOutMinorUnits: 0,
    monthlyCashInMinorUnits: 0,
    monthlyCashOutMinorUnits: 0,
    totalTransactionCount: 0,
    monthlyTransactionCount: 0,
  );
}
