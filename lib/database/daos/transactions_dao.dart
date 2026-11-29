import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/transactions_table.dart';

part 'transactions_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  Stream<List<Transaction>> watchAllTransactions() {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm.desc(t.occurredAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  Future<List<Transaction>> getAllTransactions() {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm.desc(t.occurredAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .get();
  }

  Future<void> insertTransaction(TransactionsCompanion entry) async {
    await into(transactions).insert(entry);
  }

  Future<void> updateTransaction(TransactionsCompanion entry) async {
    await (update(transactions)..where((t) => t.id.equals(entry.id.value)))
        .write(entry);
  }

  Future<int> deleteTransactionById(String id) async {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  Future<int> deleteAllTransactions() async {
    return delete(transactions).go();
  }
}
