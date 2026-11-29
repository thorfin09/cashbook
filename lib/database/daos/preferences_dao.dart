import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/preferences_table.dart';

part 'preferences_dao.g.dart';

@DriftAccessor(tables: [UserPreferences])
class PreferencesDao extends DatabaseAccessor<AppDatabase>
    with _$PreferencesDaoMixin {
  PreferencesDao(super.db);

  Stream<UserPreference?> watchPreferences() {
    return (select(userPreferences)..where((p) => p.id.equals(1)))
        .watchSingleOrNull();
  }

  Future<UserPreference?> getPreferences() {
    return (select(userPreferences)..where((p) => p.id.equals(1)))
        .getSingleOrNull();
  }

  Future<void> upsertPreferences(UserPreferencesCompanion entry) async {
    await into(userPreferences).insertOnConflictUpdate(entry);
  }
}
