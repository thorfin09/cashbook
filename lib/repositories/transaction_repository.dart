import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  TransactionRepository(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  Stream<List<CashTransaction>> watchAll() {
    return _db.transactionsDao.watchAllTransactions().map(
          (rows) => rows.map(_mapRow).toList(),
        );
  }

  Future<List<CashTransaction>> getAll() async {
    final rows = await _db.transactionsDao.getAllTransactions();
    return rows.map(_mapRow).toList();
  }

  Future<CashTransaction> create({
    String accountId = AppConstants.defaultAccountId,
    required int amountMinorUnits,
    required TransactionType type,
    required String description,
    required String categoryId,
    required DateTime dateTime,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    if (amountMinorUnits <= 0) {
      throw ArgumentError.value(
        amountMinorUnits,
        'amountMinorUnits',
        'Transaction amount must be positive',
      );
    }

    final now = DateTime.now();
    final id = _uuid.v4();
    final cleanedNotes =
        (notes == null || notes.trim().isEmpty) ? null : notes.trim();
    final cleanedDescription = description.trim();

    await _db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        accountId: Value(accountId),
        amountMinorUnits: amountMinorUnits,
        type: type.dbValue,
        description: Value(cleanedDescription),
        categoryId: categoryId,
        occurredAt: dateTime,
        paymentMethod: paymentMethod.label,
        notes: Value(cleanedNotes),
        createdAt: now,
        updatedAt: now,
      ),
    );

    return CashTransaction(
      id: id,
      accountId: accountId,
      amountMinorUnits: amountMinorUnits,
      type: type,
      description: cleanedDescription,
      categoryId: categoryId,
      dateTime: dateTime,
      paymentMethod: paymentMethod,
      notes: cleanedNotes,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<CashTransaction> update(CashTransaction transaction) async {
    if (transaction.amountMinorUnits <= 0) {
      throw ArgumentError.value(
        transaction.amountMinorUnits,
        'amountMinorUnits',
        'Transaction amount must be positive',
      );
    }

    final now = DateTime.now();
    final cleanedNotes =
        (transaction.notes == null || transaction.notes!.trim().isEmpty)
            ? null
            : transaction.notes!.trim();
    final updated = transaction.copyWith(
      description: transaction.description.trim(),
      notes: () => cleanedNotes,
      updatedAt: now,
    );

    await _db.transactionsDao.updateTransaction(
      TransactionsCompanion(
        id: Value(updated.id),
        accountId: Value(updated.accountId),
        amountMinorUnits: Value(updated.amountMinorUnits),
        type: Value(updated.type.dbValue),
        description: Value(updated.description),
        categoryId: Value(updated.categoryId),
        occurredAt: Value(updated.dateTime),
        paymentMethod: Value(updated.paymentMethod.label),
        notes: Value(updated.notes),
        updatedAt: Value(updated.updatedAt),
      ),
    );

    return updated;
  }

  Future<void> delete(String id) async {
    await _db.transactionsDao.deleteTransactionById(id);
  }

  CashTransaction _mapRow(Transaction row) {
    return CashTransaction(
      id: row.id,
      accountId: row.accountId,
      amountMinorUnits: row.amountMinorUnits,
      type: TransactionType.fromDb(row.type),
      description: row.description,
      categoryId: row.categoryId,
      dateTime: row.occurredAt,
      paymentMethod: PaymentMethod.fromDb(row.paymentMethod),
      notes: row.notes,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
