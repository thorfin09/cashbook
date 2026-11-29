import 'package:cashflow/core/constants/app_constants.dart';
import 'package:cashflow/core/constants/currency_config.dart';
import 'package:cashflow/core/utils/currency_formatter.dart';
import 'package:cashflow/models/analytics_data.dart';
import 'package:cashflow/models/category_model.dart';
import 'package:cashflow/models/transaction_model.dart';
import 'package:cashflow/services/financial_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter exact minor units', () {
    test('parses INR decimal inputs without floating-point rounding drift', () {
      expect(
        CurrencyFormatter.parseToMinorUnits('19.99', CurrencyConfig.inr),
        1999,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('1.01', CurrencyConfig.inr),
        101,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('2500', CurrencyConfig.inr),
        250000,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('0.5', CurrencyConfig.inr),
        50,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('1,23,456.78', CurrencyConfig.inr),
        12345678,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('0', CurrencyConfig.inr),
        isNull,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits(
          '0',
          CurrencyConfig.inr,
          allowZero: true,
        ),
        0,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits(
          '-500.25',
          CurrencyConfig.inr,
          allowNegative: true,
        ),
        -50025,
      );
      expect(
        CurrencyFormatter.parseToMinorUnits('12.345', CurrencyConfig.inr),
        isNull,
      );
    });

    test('formats INR Indian grouping and zero-decimal JPY correctly', () {
      expect(
        CurrencyFormatter.format(12345678, CurrencyConfig.inr),
        '₹1,23,456.78',
      );
      expect(
        CurrencyFormatter.format(
          250000,
          CurrencyConfig.inr,
          showSign: true,
          trimTrailingZeroDecimals: true,
        ),
        '+₹2,500',
      );
      expect(
        CurrencyFormatter.format(-15050, CurrencyConfig.inr, showSign: true),
        '-₹150.50',
      );
      expect(CurrencyFormatter.format(12500, CurrencyConfig.jpy), '¥12,500');
      expect(
        CurrencyFormatter.parseToMinorUnits('12.5', CurrencyConfig.jpy),
        isNull,
      );
    });
  });

  group('FinancialCalculator', () {
    final now = DateTime(2026, 11, 29, 10, 0);
    final transactions = [
      CashTransaction(
        id: 'tx1',
        amountMinorUnits: 5000000, // ₹50,000
        type: TransactionType.cashIn,
        description: 'Monthly Salary',
        categoryId: 'cat_in_salary',
        dateTime: DateTime(2026, 11, 28, 9, 0),
        paymentMethod: PaymentMethod.bankTransfer,
        notes: null,
        createdAt: now,
        updatedAt: now,
      ),
      CashTransaction(
        id: 'tx2',
        amountMinorUnits: 125050, // ₹1,250.50
        type: TransactionType.cashOut,
        description: 'Grocery Run',
        categoryId: 'cat_out_food',
        dateTime: DateTime(2026, 11, 29, 8, 30),
        paymentMethod: PaymentMethod.upi,
        notes: 'Fresh produce',
        createdAt: now,
        updatedAt: now,
      ),
      CashTransaction(
        id: 'tx3',
        amountMinorUnits: 1000000, // ₹10,000 (previous month)
        type: TransactionType.cashIn,
        description: 'Freelance UI Project',
        categoryId: 'cat_in_freelance',
        dateTime: DateTime(2026, 10, 15, 14, 0),
        paymentMethod: PaymentMethod.bankTransfer,
        notes: null,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    test('computes exact totals, opening balance, and monthly net', () {
      final summary = FinancialCalculator.computeSummary(
        transactions: transactions,
        openingBalanceMinorUnits: 200000, // ₹2,000
        now: now,
      );

      expect(summary.totalCashInMinorUnits, 6000000);
      expect(summary.totalCashOutMinorUnits, 125050);
      expect(summary.netBalanceMinorUnits, 200000 + 6000000 - 125050);
      expect(summary.monthlyCashInMinorUnits, 5000000);
      expect(summary.monthlyCashOutMinorUnits, 125050);
      expect(summary.monthlyNetMinorUnits, 5000000 - 125050);
      expect(summary.totalTransactionCount, 3);
      expect(summary.monthlyTransactionCount, 2);
    });

    test('computes weekly, monthly, and yearly analytics accurately', () {
      final categories = [
        CashCategory(
          id: 'cat_in_salary',
          name: 'Salary',
          type: TransactionType.cashIn,
          iconKey: 'wallet',
          colorValue: 0xFF10B981,
          isDefault: true,
          sortOrder: 0,
          createdAt: now,
        ),
        CashCategory(
          id: 'cat_out_food',
          name: 'Food',
          type: TransactionType.cashOut,
          iconKey: 'utensils',
          colorValue: 0xFFF97316,
          isDefault: true,
          sortOrder: 0,
          createdAt: now,
        ),
      ];

      final weekly = FinancialCalculator.computeAnalytics(
        transactions: transactions,
        categories: categories,
        period: AnalyticsPeriod.weekly,
        now: now,
      );
      expect(weekly.buckets.length, 7);
      expect(weekly.totalIncomeMinorUnits, 5000000);
      expect(weekly.totalExpenseMinorUnits, 125050);
      expect(weekly.weeklySpendingMinorUnits, 125050);

      final monthly = FinancialCalculator.computeAnalytics(
        transactions: transactions,
        categories: categories,
        period: AnalyticsPeriod.monthly,
        now: now,
      );
      expect(monthly.totalIncomeMinorUnits, 5000000);
      expect(monthly.totalExpenseMinorUnits, 125050);
      expect(monthly.netSavingsMinorUnits, 5000000 - 125050);
      expect(monthly.expenseBreakdown.length, 1);
      expect(monthly.expenseBreakdown.first.percentage, closeTo(100.0, 0.01));

      final yearly = FinancialCalculator.computeAnalytics(
        transactions: transactions,
        categories: categories,
        period: AnalyticsPeriod.yearly,
        now: now,
      );
      expect(yearly.buckets.length, 12);
      expect(yearly.totalIncomeMinorUnits, 6000000);
      expect(yearly.totalExpenseMinorUnits, 125050);
    });
  });
}
