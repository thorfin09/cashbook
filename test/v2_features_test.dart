import 'dart:io';

import 'package:cashflow/core/constants/app_constants.dart';
import 'package:cashflow/core/constants/currency_config.dart';
import 'package:cashflow/core/utils/math_expression_evaluator.dart';
import 'package:cashflow/database/app_database.dart';
import 'package:cashflow/models/analytics_data.dart';
import 'package:cashflow/models/category_model.dart';
import 'package:cashflow/models/transaction_model.dart';
import 'package:cashflow/repositories/account_repository.dart';
import 'package:cashflow/repositories/transaction_repository.dart';
import 'package:cashflow/services/app_update_service.dart';
import 'package:cashflow/services/financial_calculator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  group('MathExpressionEvaluator calculator keypad math', () {
    test('evaluates +, -, *, / with standard precedence', () {
      expect(
        MathExpressionEvaluator.evaluateToMinorUnits('100+50', CurrencyConfig.inr),
        15000,
      );
      expect(
        MathExpressionEvaluator.evaluateToMinorUnits('100+25×2', CurrencyConfig.inr),
        15000,
      );
      expect(
        MathExpressionEvaluator.evaluateToMinorUnits('500−125.5', CurrencyConfig.inr),
        37450,
      );
      expect(
        MathExpressionEvaluator.evaluateToMinorUnits('100÷4', CurrencyConfig.inr),
        2500,
      );
      expect(
        MathExpressionEvaluator.evaluateToMinorUnits('100÷0', CurrencyConfig.inr),
        isNull,
      );
    });
  });

  group('Multi-account & v1->v2 SQLite migration', () {
    test('preserves all v1 user data when upgrading database to v2', () async {
      final tempDir = await Directory.systemTemp.createTemp('cashflow_mig_');
      final dbFile = File(p.join(tempDir.path, 'legacy_v1.sqlite'));

      // Create an authentic v1 database manually
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      raw.execute('''
        CREATE TABLE categories (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          icon_key TEXT NOT NULL,
          color_value INTEGER NOT NULL,
          is_default INTEGER NOT NULL DEFAULT 0,
          sort_order INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE user_preferences (
          id INTEGER NOT NULL PRIMARY KEY DEFAULT 1,
          theme_preference TEXT NOT NULL DEFAULT 'system',
          currency_code TEXT NOT NULL DEFAULT 'INR',
          account_name TEXT NOT NULL DEFAULT 'Personal Cashbook',
          opening_balance_minor_units INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE transactions (
          id TEXT NOT NULL PRIMARY KEY,
          amount_minor_units INTEGER NOT NULL,
          type TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          category_id TEXT NOT NULL REFERENCES categories(id) ON UPDATE CASCADE,
          occurred_at INTEGER NOT NULL,
          payment_method TEXT NOT NULL,
          notes TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');
      final ts = DateTime(2026, 10, 10).millisecondsSinceEpoch ~/ 1000;
      raw.execute(
        "INSERT INTO categories (id, name, type, icon_key, color_value, is_default, sort_order, created_at) VALUES ('cat_out_other', 'Other Expenses', 'OUT', 'tag', 4284769419, 1, 8, $ts);",
      );
      raw.execute(
        "INSERT INTO user_preferences (id, theme_preference, currency_code, account_name, opening_balance_minor_units, updated_at) VALUES (1, 'dark', 'USD', 'Legacy Store', 50000, $ts);",
      );
      raw.execute(
        "INSERT INTO transactions (id, amount_minor_units, type, description, category_id, occurred_at, payment_method, notes, created_at, updated_at) VALUES ('tx_v1_1', 12500, 'OUT', 'Coffee Beans', 'cat_out_other', $ts, 'Cash', 'v1 note', $ts, $ts);",
      );
      raw.execute('PRAGMA user_version = 1;');
      raw.close();

      // Open with AppDatabase v2 and verify zero data loss
      final db = AppDatabase(NativeDatabase(dbFile));
      final accRepo = AccountRepository(db);
      final txRepo = TransactionRepository(db);

      final accounts = await accRepo.getAll();
      expect(accounts.length, 1);
      expect(accounts.first.name, 'Legacy Store');
      expect(accounts.first.currencyCode, 'USD');
      expect(accounts.first.openingBalanceMinorUnits, 50000);

      final txs = await txRepo.getAll();
      expect(txs.length, 1);
      expect(txs.first.id, 'tx_v1_1');
      expect(txs.first.accountId, AppConstants.defaultAccountId);
      expect(txs.first.amountMinorUnits, 12500);
      expect(txs.first.description, 'Coffee Beans');

      // Add a second account and verify account isolation
      final secondAcc = await accRepo.create(
        name: 'Petty Cash',
        currencyCode: 'INR',
        openingBalanceMinorUnits: 10000,
      );
      await txRepo.create(
        accountId: secondAcc.id,
        amountMinorUnits: 2500,
        type: TransactionType.cashIn,
        description: 'Top-up',
        categoryId: 'cat_out_other',
        dateTime: DateTime(2026, 11, 29),
        paymentMethod: PaymentMethod.cash,
      );

      final allTxs = await txRepo.getAll();
      expect(allTxs.where((t) => t.accountId == AppConstants.defaultAccountId).length, 1);
      expect(allTxs.where((t) => t.accountId == secondAcc.id).length, 1);

      await db.close();
      await tempDir.delete(recursive: true);
    });
  });

  group('Historical & Description-based Analytics', () {
    test('computes previous month/year spending and groups by description', () {
      final now = DateTime(2026, 11, 29);
      final categories = [
        CashCategory(
          id: 'cat_out_other',
          name: 'Other Expenses',
          type: TransactionType.cashOut,
          iconKey: 'tag',
          colorValue: 0xFF64748B,
          isDefault: true,
          sortOrder: 8,
          createdAt: now,
        ),
      ];
      final txs = [
        CashTransaction(
          id: '1',
          amountMinorUnits: 5000,
          type: TransactionType.cashOut,
          description: 'Coffee',
          categoryId: 'cat_out_other',
          dateTime: DateTime(2025, 8, 12),
          paymentMethod: PaymentMethod.upi,
          notes: null,
          createdAt: now,
          updatedAt: now,
        ),
        CashTransaction(
          id: '2',
          amountMinorUnits: 15000,
          type: TransactionType.cashOut,
          description: 'coffee',
          categoryId: 'cat_out_other',
          dateTime: DateTime(2025, 8, 19),
          paymentMethod: PaymentMethod.cash,
          notes: null,
          createdAt: now,
          updatedAt: now,
        ),
        CashTransaction(
          id: '3',
          amountMinorUnits: 30000,
          type: TransactionType.cashOut,
          description: 'Internet Bill',
          categoryId: 'cat_out_other',
          dateTime: DateTime(2025, 8, 20),
          paymentMethod: PaymentMethod.bankTransfer,
          notes: null,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final aug2025 = FinancialCalculator.computeAnalytics(
        transactions: txs,
        categories: categories,
        period: AnalyticsPeriod.monthly,
        now: DateTime(2025, 8, 1),
      );
      expect(aug2025.periodTitle, 'August 2025');
      expect(aug2025.totalExpenseMinorUnits, 50000);
      expect(aug2025.expenseDescriptionBreakdown.length, 2);
      expect(aug2025.expenseDescriptionBreakdown.first.description, 'Internet Bill');
      expect(aug2025.expenseDescriptionBreakdown.first.amountMinorUnits, 30000);
      expect(aug2025.expenseDescriptionBreakdown[1].description, 'Coffee');
      expect(aug2025.expenseDescriptionBreakdown[1].amountMinorUnits, 20000);
      expect(aug2025.expenseDescriptionBreakdown[1].transactionCount, 2);

      final year2025 = FinancialCalculator.computeAnalytics(
        transactions: txs,
        categories: categories,
        period: AnalyticsPeriod.yearly,
        now: DateTime(2025, 1, 1),
      );
      expect(year2025.periodTitle, '2025');
      expect(year2025.buckets[7].cashOutMinorUnits, 50000); // August
    });
  });

  group('AppUpdateService daily skip for 1 month then mandatory enforcement', () {
    test('allows daily skip during 30 days then locks app until updated', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppUpdateService(prefs);

      final day0 = DateTime(2026, 11, 1, 9, 0);
      final initial = await service.recordAvailableUpdate(
        availableVersion: '3.1.0',
        currentVersion: '3.0.0',
        now: day0,
      );
      expect(initial.status, UpdateEnforcementStatus.optionalNotice);
      expect(initial.daysRemaining, 30);

      // Skipping on Day 2 suppresses for the rest of Day 2
      final day2Morning = DateTime(2026, 11, 3, 10, 0);
      final snoozed = await service.snoozeForToday(
        currentVersion: '3.0.0',
        now: day2Morning,
      );
      expect(snoozed.status, UpdateEnforcementStatus.snoozed);
      expect(snoozed.isMandatory, isFalse);

      // Same day evening is still snoozed
      final day2Evening = service.evaluateState(
        currentVersion: '3.0.0',
        now: DateTime(2026, 11, 3, 21, 0),
      );
      expect(day2Evening.status, UpdateEnforcementStatus.snoozed);

      // Next morning (Day 3) pops up again automatically!
      final day3Morning = service.evaluateState(
        currentVersion: '3.0.0',
        now: DateTime(2026, 11, 4, 8, 0),
      );
      expect(day3Morning.status, UpdateEnforcementStatus.optionalNotice);
      expect(day3Morning.daysRemaining, 28);

      // Skipping on Day 29 allows only until Day 30 hard deadline
      await service.snoozeForToday(
        currentVersion: '3.0.0',
        now: day0.add(const Duration(days: 29)),
      );
      final day29 = service.evaluateState(
        currentVersion: '3.0.0',
        now: day0.add(const Duration(days: 29, hours: 6)),
      );
      expect(day29.isMandatory, isFalse);

      // Day 30 becomes mandatory even without waiting more
      final day30 = service.evaluateState(
        currentVersion: '3.0.0',
        now: day0.add(const Duration(days: 30)),
      );
      expect(day30.status, UpdateEnforcementStatus.mandatoryBlocked);
      expect(day30.isMandatory, isTrue);

      // Updating app clears the gate
      await service.clearIfCurrentVersionSatisfies(currentVersion: '3.1.0');
      final afterUpdate = service.evaluateState(currentVersion: '3.1.0');
      expect(afterUpdate.status, UpdateEnforcementStatus.none);
    });

    test('parses GitHub Releases API JSON and selects arm64-v8a APK asset', () {
      final parsed = AppUpdateService.parseReleasePayload({
        'tag_name': 'v2.1.0',
        'draft': false,
        'prerelease': false,
        'body': 'Performance improvements and bug fixes.',
        'html_url': 'https://github.com/thorfin09/cashbook/releases/tag/v2.1.0',
        'assets': [
          {
            'name': 'app-armeabi-v7a-release.apk',
            'browser_download_url':
                'https://github.com/thorfin09/cashbook/releases/download/v2.1.0/app-armeabi-v7a-release.apk',
          },
          {
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url':
                'https://github.com/thorfin09/cashbook/releases/download/v2.1.0/app-arm64-v8a-release.apk',
          },
        ],
      });

      expect(parsed, isNotNull);
      expect(parsed!.version, '2.1.0');
      expect(parsed.notes, 'Performance improvements and bug fixes.');
      expect(
        parsed.downloadUrl,
        'https://github.com/thorfin09/cashbook/releases/download/v2.1.0/app-arm64-v8a-release.apk',
      );

      final draft = AppUpdateService.parseReleasePayload({
        'tag_name': 'v2.2.0',
        'draft': true,
        'prerelease': false,
      });
      expect(draft, isNull);
    });
  });
}
