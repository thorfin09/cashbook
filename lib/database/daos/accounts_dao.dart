import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/accounts_table.dart';
import '../tables/transactions_table.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [Accounts, Transactions])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.db);

  Stream<List<Account>> watchAllAccounts() {
    return (select(accounts)
          ..orderBy([
            (a) => OrderingTerm.desc(a.isDefault),
            (a) => OrderingTerm.asc(a.createdAt),
          ]))
        .watch();
  }

  Future<List<Account>> getAllAccounts() {
    return (select(accounts)
          ..orderBy([
            (a) => OrderingTerm.desc(a.isDefault),
            (a) => OrderingTerm.asc(a.createdAt),
          ]))
        .get();
  }

  Future<Account?> getAccountById(String id) {
    return (select(accounts)..where((a) => a.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertAccount(AccountsCompanion entry) async {
    await into(accounts).insertOnConflictUpdate(entry);
  }

  Future<void> deleteAccountAndTransactions(String accountId) async {
    await transaction(() async {
      await (delete(transactions)..where((t) => t.accountId.equals(accountId)))
          .go();
      await (delete(accounts)..where((a) => a.id.equals(accountId))).go();
    });
  }
}
