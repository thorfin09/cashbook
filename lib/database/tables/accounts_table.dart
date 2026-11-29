import 'package:drift/drift.dart';

/// Drift table for multiple cashbook accounts (Personal, Business, Petty Cash, etc.).
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  IntColumn get openingBalanceMinorUnits =>
      integer().withDefault(const Constant(0))();
  IntColumn get colorValue =>
      integer().withDefault(const Constant(0xFF2563EB))();
  TextColumn get iconKey => text().withDefault(const Constant('wallet'))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
