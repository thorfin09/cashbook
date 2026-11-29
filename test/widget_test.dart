import 'package:cashflow/app.dart';
import 'package:cashflow/core/constants/app_constants.dart';
import 'package:cashflow/database/app_database.dart';
import 'package:cashflow/themes/theme_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Privacy policy gate flows into Dashboard and Cash Out defaults to Other Expenses',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const CashFlowApp(),
        ),
      );

      await tester.pumpAndSettle();

      // First launch requires Privacy Policy acceptance
      expect(find.text('Accept & Continue'), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept & Continue'));
      await tester.pumpAndSettle();

      // Dashboard renders after acceptance
      expect(find.text('CashFlow'), findsOneWidget);
      expect(find.text('Total Available Balance'), findsOneWidget);
      expect(find.text('CASH IN'), findsOneWidget);
      expect(find.text('CASH OUT'), findsOneWidget);

      // Open Cash Out sheet and verify Calculator + Save & Continue + Other Expenses
      await tester.tap(find.text('CASH OUT'));
      await tester.pumpAndSettle();

      expect(find.text('Save & Continue'), findsOneWidget);
      expect(find.text('Save Transaction'), findsOneWidget);
      expect(find.text('Other Expenses'), findsOneWidget);

      // Verify calculator keypad buttons exist
      expect(find.text('+'), findsOneWidget);
      expect(find.text('×'), findsOneWidget);
      expect(find.text('÷'), findsOneWidget);

      await db.close();
    },
  );

  testWidgets('App blocks loading when 1-month update grace period expires', (
    tester,
  ) async {
    final expiredDate = DateTime.now().subtract(const Duration(days: 31));
    SharedPreferences.setMockInitialValues({
      AppConstants.prefPrivacyAcceptedVersion: '2.0',
      AppConstants.prefUpdateAvailableVersion: '2.1.0',
      AppConstants.prefUpdateFirstSeenAt: expiredDate.toIso8601String(),
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const CashFlowApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Update Required'), findsOneWidget);
    expect(find.text('CASH IN'), findsNothing);

    await db.close();
  });
}
