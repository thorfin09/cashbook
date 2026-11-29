import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/user_preferences_model.dart';

class PreferencesRepository {
  PreferencesRepository(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;

  Stream<UserPreferencesModel> watch() {
    return _db.preferencesDao.watchPreferences().map((row) {
      if (row == null) return _readFromSharedPrefsFallback();
      return _mapRow(row);
    });
  }

  Future<UserPreferencesModel> get() async {
    final row = await _db.preferencesDao.getPreferences();
    if (row == null) return _readFromSharedPrefsFallback();
    return _mapRow(row);
  }

  Future<void> updateTheme(AppThemePreference theme) async {
    await _prefs.setString(AppConstants.prefThemeMode, theme.dbValue);
    final current = await get();
    await _saveToDb(current.copyWith(themePreference: theme));
  }

  Future<void> updateCurrency(String currencyCode) async {
    await _prefs.setString(AppConstants.prefCurrencyCode, currencyCode);
    final current = await get();
    await _saveToDb(current.copyWith(currencyCode: currencyCode));
  }

  Future<void> updateAccountName(String accountName) async {
    final cleaned = accountName.trim().isEmpty
        ? AppConstants.defaultAccountName
        : accountName.trim();
    await _prefs.setString(AppConstants.prefAccountName, cleaned);
    final current = await get();
    await _saveToDb(current.copyWith(accountName: cleaned));
  }

  Future<void> updateOpeningBalance(int openingBalanceMinorUnits) async {
    final current = await get();
    await _saveToDb(
      current.copyWith(openingBalanceMinorUnits: openingBalanceMinorUnits),
    );
  }

  Future<void> updateActiveAccountId(String accountId) async {
    await _prefs.setString(AppConstants.prefActiveAccountId, accountId);
    final current = await get();
    await _saveToDb(current.copyWith(activeAccountId: accountId));
  }

  Future<void> syncSharedPrefsFromModel(UserPreferencesModel model) async {
    await _prefs.setString(
      AppConstants.prefThemeMode,
      model.themePreference.dbValue,
    );
    await _prefs.setString(AppConstants.prefCurrencyCode, model.currencyCode);
    await _prefs.setString(AppConstants.prefAccountName, model.accountName);
    await _prefs.setString(
      AppConstants.prefActiveAccountId,
      model.activeAccountId,
    );
  }

  Future<void> _saveToDb(UserPreferencesModel model) async {
    final now = DateTime.now();
    await _db.preferencesDao.upsertPreferences(
      UserPreferencesCompanion(
        id: const Value(1),
        themePreference: Value(model.themePreference.dbValue),
        currencyCode: Value(model.currencyCode),
        accountName: Value(model.accountName),
        openingBalanceMinorUnits: Value(model.openingBalanceMinorUnits),
        activeAccountId: Value(model.activeAccountId),
        updatedAt: Value(now),
      ),
    );
  }

  UserPreferencesModel _mapRow(UserPreference row) {
    return UserPreferencesModel(
      themePreference: AppThemePreference.fromDb(row.themePreference),
      currencyCode: row.currencyCode,
      accountName: row.accountName,
      openingBalanceMinorUnits: row.openingBalanceMinorUnits,
      activeAccountId: row.activeAccountId,
      updatedAt: row.updatedAt,
    );
  }

  UserPreferencesModel _readFromSharedPrefsFallback() {
    return UserPreferencesModel(
      themePreference: AppThemePreference.fromDb(
        _prefs.getString(AppConstants.prefThemeMode),
      ),
      currencyCode:
          _prefs.getString(AppConstants.prefCurrencyCode) ??
          AppConstants.defaultCurrencyCode,
      accountName:
          _prefs.getString(AppConstants.prefAccountName) ??
          AppConstants.defaultAccountName,
      openingBalanceMinorUnits: 0,
      activeAccountId:
          _prefs.getString(AppConstants.prefActiveAccountId) ??
          AppConstants.defaultAccountId,
      updatedAt: DateTime.now(),
    );
  }
}
