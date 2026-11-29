import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/category_model.dart';

class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  Stream<List<CashCategory>> watchAll() {
    return _db.categoriesDao.watchAllCategories().map(
          (rows) => rows.map(_mapRow).toList(),
        );
  }

  Future<List<CashCategory>> getAll() async {
    final rows = await _db.categoriesDao.getAllCategories();
    return rows.map(_mapRow).toList();
  }

  Future<CashCategory> create({
    required String name,
    required TransactionType type,
    required String iconKey,
    required int colorValue,
  }) async {
    final existing = await getAll();
    final sameTypeCount = existing.where((c) => c.type == type).length;
    final now = DateTime.now();
    final id = 'cat_${_uuid.v4()}';
    final trimmedName = name.trim();

    await _db.categoriesDao.upsertCategory(
      CategoriesCompanion.insert(
        id: id,
        name: trimmedName,
        type: type.dbValue,
        iconKey: iconKey,
        colorValue: colorValue,
        isDefault: const Value(false),
        sortOrder: Value(sameTypeCount),
        createdAt: now,
      ),
    );

    return CashCategory(
      id: id,
      name: trimmedName,
      type: type,
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
      sortOrder: sameTypeCount,
      createdAt: now,
    );
  }

  Future<void> update(CashCategory category) async {
    await _db.categoriesDao.upsertCategory(
      CategoriesCompanion(
        id: Value(category.id),
        name: Value(category.name.trim()),
        type: Value(category.type.dbValue),
        iconKey: Value(category.iconKey),
        colorValue: Value(category.colorValue),
        isDefault: Value(category.isDefault),
        sortOrder: Value(category.sortOrder),
        createdAt: Value(category.createdAt),
      ),
    );
  }

  Future<int> countTransactions(String categoryId) {
    return _db.categoriesDao.countTransactionsInCategory(categoryId);
  }

  Future<void> deleteAndReassign(CashCategory category) async {
    await _db.categoriesDao.deleteCategoryAndReassign(
      category.id,
      category.type,
    );
  }

  CashCategory _mapRow(Category row) {
    return CashCategory(
      id: row.id,
      name: row.name,
      type: TransactionType.fromDb(row.type),
      iconKey: row.iconKey,
      colorValue: row.colorValue,
      isDefault: row.isDefault,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
    );
  }
}
