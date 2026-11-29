import 'package:drift/drift.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/default_categories.dart';
import '../app_database.dart';
import '../tables/categories_table.dart';
import '../tables/transactions_table.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories, Transactions])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  Stream<List<Category>> watchAllCategories() {
    return (select(categories)
          ..orderBy([
            (t) => OrderingTerm(expression: t.type),
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  Future<List<Category>> getAllCategories() {
    return (select(categories)
          ..orderBy([
            (t) => OrderingTerm(expression: t.type),
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .get();
  }

  Future<void> upsertCategory(CategoriesCompanion entry) async {
    await into(categories).insertOnConflictUpdate(entry);
  }

  /// Deletes a category and safely reassigns any existing transactions
  /// to the fallback "Other Income" / "Other Expenses" category.
  Future<void> deleteCategoryAndReassign(
    String categoryId,
    TransactionType type,
  ) async {
    final fallbackId = type == TransactionType.cashIn
        ? DefaultCategories.fallbackInId
        : DefaultCategories.fallbackOutId;

    await transaction(() async {
      await (update(transactions)
            ..where((t) => t.categoryId.equals(categoryId)))
          .write(TransactionsCompanion(categoryId: Value(fallbackId)));

      await (delete(categories)..where((c) => c.id.equals(categoryId))).go();
    });
  }

  Future<int> countTransactionsInCategory(String categoryId) async {
    final countExpr = transactions.id.count();
    final query = selectOnly(transactions)
      ..addColumns([countExpr])
      ..where(transactions.categoryId.equals(categoryId));
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }
}
