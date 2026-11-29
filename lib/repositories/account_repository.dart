import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../database/app_database.dart';
import '../models/account_model.dart';

class AccountRepository {
  AccountRepository(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  Stream<List<CashAccount>> watchAll() {
    return _db.accountsDao.watchAllAccounts().map(
          (rows) => rows.map(_mapRow).toList(growable: false),
        );
  }

  Future<List<CashAccount>> getAll() async {
    final rows = await _db.accountsDao.getAllAccounts();
    return rows.map(_mapRow).toList(growable: false);
  }

  Future<CashAccount> create({
    required String name,
    required String currencyCode,
    int openingBalanceMinorUnits = 0,
    int colorValue = 0xFF2563EB,
    String iconKey = 'wallet',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException('Account name cannot be empty.');
    }

    final now = DateTime.now();
    final id = 'acc_${_uuid.v4()}';
    await _db.accountsDao.upsertAccount(
      AccountsCompanion.insert(
        id: id,
        name: trimmed,
        currencyCode: Value(currencyCode),
        openingBalanceMinorUnits: Value(openingBalanceMinorUnits),
        colorValue: Value(colorValue),
        iconKey: Value(iconKey),
        isDefault: const Value(false),
        createdAt: now,
        updatedAt: now,
      ),
    );

    return CashAccount(
      id: id,
      name: trimmed,
      currencyCode: currencyCode,
      openingBalanceMinorUnits: openingBalanceMinorUnits,
      colorValue: colorValue,
      iconKey: iconKey,
      isDefault: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<CashAccount> update(CashAccount account) async {
    final trimmed = account.name.trim();
    if (trimmed.isEmpty) {
      throw const AppException('Account name cannot be empty.');
    }

    final updated = account.copyWith(
      name: trimmed,
      updatedAt: DateTime.now(),
    );

    await _db.accountsDao.upsertAccount(
      AccountsCompanion(
        id: Value(updated.id),
        name: Value(updated.name),
        currencyCode: Value(updated.currencyCode),
        openingBalanceMinorUnits: Value(updated.openingBalanceMinorUnits),
        colorValue: Value(updated.colorValue),
        iconKey: Value(updated.iconKey),
        isDefault: Value(updated.isDefault),
        createdAt: Value(updated.createdAt),
        updatedAt: Value(updated.updatedAt),
      ),
    );
    return updated;
  }

  Future<void> delete(CashAccount account) async {
    final all = await getAll();
    if (all.length <= 1) {
      throw const AppException('You must keep at least one account.');
    }
    if (account.id == AppConstants.defaultAccountId && all.length <= 1) {
      throw const AppException('Cannot delete the only account.');
    }
    await _db.accountsDao.deleteAccountAndTransactions(account.id);
  }

  CashAccount _mapRow(Account row) {
    return CashAccount(
      id: row.id,
      name: row.name,
      currencyCode: row.currencyCode,
      openingBalanceMinorUnits: row.openingBalanceMinorUnits,
      colorValue: row.colorValue,
      iconKey: row.iconKey,
      isDefault: row.isDefault,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
