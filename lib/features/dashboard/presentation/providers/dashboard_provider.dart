import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/financial_summary.dart';
import '../../../../models/transaction_model.dart';
import '../../../../services/financial_calculator.dart';
import '../../../../themes/theme_provider.dart';

final financialSummaryProvider = Provider<FinancialSummary>((ref) {
  final transactions = ref.watch(allTransactionsProvider).value ?? const [];
  final activeAccount = ref.watch(activeAccountProvider);

  return FinancialCalculator.computeSummary(
    transactions: transactions,
    openingBalanceMinorUnits: activeAccount.openingBalanceMinorUnits,
  );
});

final recentTransactionsProvider = Provider<List<CashTransaction>>((ref) {
  final transactions = ref.watch(allTransactionsProvider).value ?? const [];
  return transactions.take(AppConstants.recentTransactionsLimit).toList();
});
