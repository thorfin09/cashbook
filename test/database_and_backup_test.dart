import 'package:cashflow/core/constants/app_constants.dart';
import 'package:cashflow/core/constants/currency_config.dart';
import 'package:cashflow/core/constants/default_categories.dart';
import 'package:cashflow/database/app_database.dart';
import 'package:cashflow/repositories/category_repository.dart';
import 'package:cashflow/repositories/preferences_repository.dart';
import 'package:cashflow/repositories/transaction_repository.dart';
import 'package:cashflow/services/backup_service.dart';
import 'package:cashflow/services/csv_export_service.dart';
import 'package:cashflow/services/financial_calculator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository txRepo;
  late CategoryRepository catRepo;
  late PreferencesRepository prefsRepo;
  late BackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final sharedPrefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    txRepo = TransactionRepository(db);
    catRepo = CategoryRepository(db);
    prefsRepo = PreferencesRepository(db, sharedPrefs);
    backupService = BackupService(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default categories and preferences on creation', () async {
    final categories = await catRepo.getAll();
    expect(categories.length, DefaultCategories.all.length);
    expect(
      categories.where((c) => c.type == TransactionType.cashIn).length,
      6,
    );
    expect(
      categories.where((c) => c.type == TransactionType.cashOut).length,
      9,
    );

    final prefs = await db.preferencesDao.getPreferences();
    expect(prefs, isNotNull);
    expect(prefs!.currencyCode, 'INR');
    expect(prefs.openingBalanceMinorUnits, 0);
  });

  test('CRUD transactions updates summary and supports CSV export', () async {
    final now = DateTime(2026, 11, 29, 10, 0);

    final inTx = await txRepo.create(
      amountMinorUnits: 250000,
      type: TransactionType.cashIn,
      description: 'Client Retainer',
      categoryId: 'cat_in_business',
      dateTime: now,
      paymentMethod: PaymentMethod.upi,
      notes: 'Invoice #104, paid',
    );

    final outTx = await txRepo.create(
      amountMinorUnits: 45075,
      type: TransactionType.cashOut,
      description: 'Team Lunch',
      categoryId: 'cat_out_food',
      dateTime: now,
      paymentMethod: PaymentMethod.cash,
    );

    var all = await txRepo.getAll();
    var summary = FinancialCalculator.computeSummary(
      transactions: all,
      openingBalanceMinorUnits: 100000,
      now: now,
    );
    expect(summary.totalCashInMinorUnits, 250000);
    expect(summary.totalCashOutMinorUnits, 45075);
    expect(summary.netBalanceMinorUnits, 100000 + 250000 - 45075);

    await txRepo.update(outTx.copyWith(amountMinorUnits: 50000));
    all = await txRepo.getAll();
    summary = FinancialCalculator.computeSummary(
      transactions: all,
      openingBalanceMinorUnits: 100000,
      now: now,
    );
    expect(summary.totalCashOutMinorUnits, 50000);
    expect(summary.netBalanceMinorUnits, 300000);

    final categories = await catRepo.getAll();
    final csv = CsvExportService.buildCsvContent(
      transactions: all,
      categoriesById: {for (final c in categories) c.id: c},
      currency: CurrencyConfig.inr,
    );
    expect(csv, contains('"Invoice #104, paid"'));
    expect(csv, contains('Client Retainer'));

    await txRepo.delete(inTx.id);
    all = await txRepo.getAll();
    expect(all.length, 1);
    summary = FinancialCalculator.computeSummary(
      transactions: all,
      openingBalanceMinorUnits: 100000,
      now: now,
    );
    expect(summary.netBalanceMinorUnits, 50000);
  });

  test('deleting custom category reassigns transactions to fallback', () async {
    final customCat = await catRepo.create(
      name: 'Coffee',
      type: TransactionType.cashOut,
      iconKey: 'coffee',
      colorValue: 0xFFF97316,
    );

    await txRepo.create(
      amountMinorUnits: 15000,
      type: TransactionType.cashOut,
      description: 'Espresso',
      categoryId: customCat.id,
      dateTime: DateTime.now(),
      paymentMethod: PaymentMethod.upi,
    );

    expect(await catRepo.countTransactions(customCat.id), 1);

    await catRepo.deleteAndReassign(customCat);

    final allTx = await txRepo.getAll();
    expect(allTx.length, 1);
    expect(allTx.first.categoryId, DefaultCategories.fallbackOutId);
  });

  test('backup JSON serialization and atomic restore preserves ledger', () async {
    await txRepo.create(
      amountMinorUnits: 75000,
      type: TransactionType.cashIn,
      description: 'Side Gig',
      categoryId: 'cat_in_freelance',
      dateTime: DateTime(2026, 11, 20, 12, 0),
      paymentMethod: PaymentMethod.bankTransfer,
    );

    final categories = await catRepo.getAll();
    final transactions = await txRepo.getAll();
    await prefsRepo.updateAccountName('Acme Studio');
    await prefsRepo.updateOpeningBalance(50000);
    final prefs = await prefsRepo.get();

    final jsonBackup = await backupService.buildBackupJson(
      preferences: prefs,
      categories: categories,
      transactions: transactions,
    );

    await db.clearAllLedgerData();
    expect(await txRepo.getAll(), isEmpty);

    final restoredPrefs = await backupService.restoreFromJsonString(jsonBackup);
    final restoredTx = await txRepo.getAll();
    expect(restoredTx.length, 1);
    expect(restoredTx.first.amountMinorUnits, 75000);
    expect(restoredTx.first.description, 'Side Gig');
    expect(restoredPrefs.accountName, 'Acme Studio');
    expect(restoredPrefs.openingBalanceMinorUnits, 50000);
  });
}
