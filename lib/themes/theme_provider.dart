import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/user_preferences_model.dart';
import '../repositories/account_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/preferences_repository.dart';
import '../repositories/transaction_repository.dart';
import '../services/backup_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(appDatabaseProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(appDatabaseProvider));
});

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(appDatabaseProvider));
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return PreferencesRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});

final allTransactionsRawProvider = StreamProvider<List<CashTransaction>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchAll();
});

final allAccountsProvider = StreamProvider<List<CashAccount>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAll();
});

final activeAccountProvider = Provider<CashAccount>((ref) {
  final accounts = ref.watch(allAccountsProvider).value ?? const [];
  final prefs = ref.watch(userPreferencesProvider).value;
  final targetId = prefs?.activeAccountId ?? AppConstants.defaultAccountId;

  if (accounts.isNotEmpty) {
    return accounts.firstWhere(
      (a) => a.id == targetId,
      orElse: () => accounts.first,
    );
  }

  final now = DateTime.now();
  return CashAccount(
    id: AppConstants.defaultAccountId,
    name: prefs?.accountName ?? AppConstants.defaultAccountName,
    currencyCode: prefs?.currencyCode ?? AppConstants.defaultCurrencyCode,
    openingBalanceMinorUnits: prefs?.openingBalanceMinorUnits ?? 0,
    colorValue: 0xFF2563EB,
    iconKey: 'wallet',
    isDefault: true,
    createdAt: now,
    updatedAt: now,
  );
});

/// Transactions scoped to the currently active cashbook account.
final allTransactionsProvider = Provider<AsyncValue<List<CashTransaction>>>((ref) {
  final rawAsync = ref.watch(allTransactionsRawProvider);
  final activeAccount = ref.watch(activeAccountProvider);
  return rawAsync.whenData(
    (list) => list
        .where((tx) => tx.accountId == activeAccount.id)
        .toList(growable: false),
  );
});

final allCategoriesProvider = StreamProvider<List<CashCategory>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchAll();
});

final categoriesByIdProvider = Provider<Map<String, CashCategory>>((ref) {
  final categories = ref.watch(allCategoriesProvider).value ?? const [];
  return {for (final c in categories) c.id: c};
});

final userPreferencesProvider = StreamProvider<UserPreferencesModel>((ref) {
  return ref.watch(preferencesRepositoryProvider).watch();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = AppThemePreference.fromDb(
      prefs.getString(AppConstants.prefThemeMode),
    );
    return _toThemeMode(saved);
  }

  Future<void> setThemePreference(AppThemePreference pref) async {
    state = _toThemeMode(pref);
    await ref.read(preferencesRepositoryProvider).updateTheme(pref);
  }

  void syncFromPreference(AppThemePreference pref) {
    final next = _toThemeMode(pref);
    if (state != next) {
      state = next;
    }
  }

  static ThemeMode _toThemeMode(AppThemePreference pref) {
    switch (pref) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
