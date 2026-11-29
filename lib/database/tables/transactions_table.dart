import 'package:drift/drift.dart';

import 'categories_table.dart';

/// Drift table for ledger transactions.
/// Amounts are stored in integer minor units (e.g. paise for INR).
@TableIndex(name: 'idx_transactions_datetime', columns: {#occurredAt})
@TableIndex(name: 'idx_transactions_type', columns: {#type})
@TableIndex(name: 'idx_transactions_category', columns: {#categoryId})
@TableIndex(name: 'idx_transactions_account', columns: {#accountId})
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId =>
      text().withDefault(const Constant('acc_default'))();
  IntColumn get amountMinorUnits => integer()();
  TextColumn get type => text()(); // 'IN' or 'OUT'
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get categoryId =>
      text().references(Categories, #id, onUpdate: KeyAction.cascade)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get paymentMethod => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
