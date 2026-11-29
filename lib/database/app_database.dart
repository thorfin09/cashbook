import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/default_categories.dart';
import 'daos/accounts_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/preferences_dao.dart';
import 'daos/transactions_dao.dart';
import 'tables/accounts_table.dart';
import 'tables/categories_table.dart';
import 'tables/preferences_table.dart';
import 'tables/transactions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Transactions, Categories, UserPreferences, Accounts],
  daos: [TransactionsDao, CategoriesDao, PreferencesDao, AccountsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => AppConstants.databaseSchemaVersion;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'cashflow_ledger');
  }

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedInitialData();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.createTable(accounts);
          await m.addColumn(transactions, transactions.accountId);
          await m.addColumn(userPreferences, userPreferences.activeAccountId);

          // Preserve the existing v1 account profile into acc_default
          final existingPrefs = await customSelect(
            'SELECT account_name, currency_code, opening_balance_minor_units FROM user_preferences WHERE id = 1',
          ).getSingleOrNull();

          final now = DateTime.now();
          final accName =
              existingPrefs?.read<String>('account_name') ??
              AppConstants.defaultAccountName;
          final currCode =
              existingPrefs?.read<String>('currency_code') ??
              AppConstants.defaultCurrencyCode;
          final openingBal =
              existingPrefs?.read<int>('opening_balance_minor_units') ?? 0;

          await into(accounts).insert(
            AccountsCompanion.insert(
              id: AppConstants.defaultAccountId,
              name: accName,
              currencyCode: Value(currCode),
              openingBalanceMinorUnits: Value(openingBal),
              colorValue: const Value(0xFF2563EB),
              iconKey: const Value('wallet'),
              isDefault: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        if (!details.wasCreated) {
          await ensureDefaultsExist();
        }
      },
    );
  }

  Future<void> _seedInitialData() async {
    final now = DateTime.now();
    await batch((b) {
      b.insertAll(
        categories,
        DefaultCategories.all
            .map(
              (seed) => CategoriesCompanion.insert(
                id: seed.id,
                name: seed.name,
                type: seed.type.dbValue,
                iconKey: seed.iconKey,
                colorValue: seed.colorValue,
                isDefault: const Value(true),
                sortOrder: Value(seed.sortOrder),
                createdAt: now,
              ),
            )
            .toList(),
        mode: InsertMode.insertOrIgnore,
      );

      b.insert(
        accounts,
        AccountsCompanion.insert(
          id: AppConstants.defaultAccountId,
          name: AppConstants.defaultAccountName,
          currencyCode: const Value(AppConstants.defaultCurrencyCode),
          openingBalanceMinorUnits: const Value(0),
          colorValue: const Value(0xFF2563EB),
          iconKey: const Value('wallet'),
          isDefault: const Value(true),
          createdAt: now,
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );

      b.insert(
        userPreferences,
        UserPreferencesCompanion.insert(
          id: const Value(1),
          themePreference: const Value('system'),
          currencyCode: const Value(AppConstants.defaultCurrencyCode),
          accountName: const Value(AppConstants.defaultAccountName),
          openingBalanceMinorUnits: const Value(0),
          activeAccountId: const Value(AppConstants.defaultAccountId),
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  Future<void> ensureDefaultsExist() async {
    final existingPrefs = await preferencesDao.getPreferences();
    final existingCategories = await categoriesDao.getAllCategories();
    final existingAccounts = await accountsDao.getAllAccounts();
    if (existingPrefs == null ||
        existingCategories.isEmpty ||
        existingAccounts.isEmpty) {
      await _seedInitialData();
    }
  }

  /// Replaces all transactions, categories, accounts, and preferences atomically.
  Future<void> restoreBackupData({
    required List<CategoriesCompanion> categoryRows,
    required List<TransactionsCompanion> transactionRows,
    required UserPreferencesCompanion preferenceRow,
    List<AccountsCompanion> accountRows = const [],
  }) async {
    await transaction(() async {
      await delete(transactions).go();
      await delete(categories).go();
      await delete(accounts).go();
      await delete(userPreferences).go();

      await batch((b) {
        b.insertAll(categories, categoryRows);
        if (accountRows.isNotEmpty) {
          b.insertAll(accounts, accountRows);
        }
        b.insertAll(transactions, transactionRows);
        b.insert(userPreferences, preferenceRow);
      });

      if (accountRows.isEmpty) {
        await ensureDefaultsExist();
      }
    });
  }

  /// Clears all user transactions, custom categories, and extra accounts while preserving defaults.
  Future<void> clearAllLedgerData() async {
    await transaction(() async {
      await delete(transactions).go();
      await (delete(categories)..where((c) => c.isDefault.equals(false))).go();
      await delete(accounts).go();
      await _seedInitialData();
      await (update(userPreferences)..where((p) => p.id.equals(1))).write(
        UserPreferencesCompanion(
          openingBalanceMinorUnits: const Value(0),
          activeAccountId: const Value(AppConstants.defaultAccountId),
          accountName: const Value(AppConstants.defaultAccountName),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }
}
