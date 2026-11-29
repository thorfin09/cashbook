import 'package:drift/drift.dart';

/// Single-row Drift table storing user preferences and active ledger account.
class UserPreferences extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get themePreference => text().withDefault(const Constant('system'))();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  TextColumn get accountName =>
      text().withDefault(const Constant('Personal Cashbook'))();
  IntColumn get openingBalanceMinorUnits =>
      integer().withDefault(const Constant(0))();
  TextColumn get activeAccountId =>
      text().withDefault(const Constant('acc_default'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
