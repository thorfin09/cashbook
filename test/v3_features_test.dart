import 'package:cashflow/app.dart';
import 'package:cashflow/core/constants/app_constants.dart';
import 'package:cashflow/core/constants/currency_config.dart';
import 'package:cashflow/database/app_database.dart';
import 'package:cashflow/features/trip_calculator/domain/trip_models.dart';
import 'package:cashflow/features/trip_calculator/presentation/providers/trip_calculator_provider.dart';
import 'package:cashflow/features/trip_calculator/presentation/screens/trip_calculator_screen.dart';
import 'package:cashflow/services/in_app_update_controller.dart';
import 'package:cashflow/themes/theme_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TripCalculatorEngine exact splits & settlements', () {
    test('splits uneven totals exact to the paisa and minimizes settlements', () {
      const me = TripParticipant(id: 'me', name: 'Me');
      const rahul = TripParticipant(id: 'rahul', name: 'Rahul');
      const priya = TripParticipant(id: 'priya', name: 'Priya');

      final now = DateTime(2026, 11, 29);
      final trip = TripPlan(
        id: 't1',
        name: 'Goa Trip',
        destination: 'Goa',
        budgetMinorUnits: 100000, // ₹1,000 budget
        participants: const [me, rahul, priya],
        expenses: [
          // ₹100.00 paid by Me, split 3 ways (3334 + 3333 + 3333 = 10000)
          TripExpense(
            id: 'e1',
            title: 'Cab',
            amountMinorUnits: 10000,
            paidById: 'me',
            splitAmongIds: const ['me', 'rahul', 'priya'],
            category: TripExpenseCategory.transport,
            date: now,
          ),
          // ₹200.00 paid by Rahul, split between Me & Rahul (10000 each)
          TripExpense(
            id: 'e2',
            title: 'Dinner',
            amountMinorUnits: 20000,
            paidById: 'rahul',
            splitAmongIds: const ['me', 'rahul'],
            category: TripExpenseCategory.food,
            date: now,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final summary = TripCalculatorEngine.compute(trip);
      expect(trip.totalMinorUnits, 30000);
      expect(trip.remainingBudgetMinorUnits, 70000);

      final meBal = summary.balances.firstWhere((b) => b.participant.id == 'me');
      final rahulBal = summary.balances.firstWhere((b) => b.participant.id == 'rahul');
      final priyaBal = summary.balances.firstWhere((b) => b.participant.id == 'priya');

      // Sum of owed shares strictly equals total expense minor units
      expect(
        meBal.owedShareMinorUnits +
            rahulBal.owedShareMinorUnits +
            priyaBal.owedShareMinorUnits,
        30000,
      );
      expect(meBal.netMinorUnits, -3334);
      expect(rahulBal.netMinorUnits, 6667);
      expect(priyaBal.netMinorUnits, -3333);

      // Priya & Me both pay Rahul, totaling Rahul's 6667 credit
      expect(summary.settlements.length, 2);
      final paidToRahul = summary.settlements
          .where((s) => s.to.id == 'rahul')
          .fold<int>(0, (sum, s) => sum + s.amountMinorUnits);
      expect(paidToRahul, 6667);

      expect(summary.categoryBreakdown.first.category, TripExpenseCategory.food);
      expect(summary.categoryBreakdown.first.amountMinorUnits, 20000);
    });
  });

  group('TripCalculatorNotifier persistence & UI', () {
    test('persists created trips and formatted share summary', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(tripCalculatorProvider.notifier);
      final trip = await notifier.createTrip(
        name: 'Manali',
        destination: 'Himachal',
        budgetMinorUnits: 500000,
        participantNames: const ['Me', 'Aarav'],
      );
      await notifier.saveExpense(
        tripId: trip.id,
        title: 'Bus Tickets',
        amountMinorUnits: 120000,
        paidById: trip.participants.first.id,
        splitAmongIds: trip.participants.map((p) => p.id).toList(),
        category: TripExpenseCategory.transport,
        date: DateTime(2026, 11, 29),
      );

      final state = container.read(tripCalculatorProvider);
      expect(state.trips.length, 1);
      expect(state.selectedTrip?.totalMinorUnits, 120000);

      final summaryText = TripCalculatorNotifier.buildShareSummary(
        state.selectedTrip!,
        CurrencyConfig.inr,
      );
      expect(summaryText, contains('Manali'));
      expect(summaryText, contains('Aarav -> Me'));
    });

    testWidgets('TripCalculatorScreen creates trip and adds expense', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(home: TripCalculatorScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Plan & Split Any Trip'), findsOneWidget);
      await tester.tap(find.text('Create Trip'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Trip Name'),
        'Ooty Drive',
      );
      final createBtn = find.text('Create Trip').last;
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Ooty Drive'), findsOneWidget);
      expect(find.text('Add Expense'), findsOneWidget);

      await tester.tap(find.text('Add Expense'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '500');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Expense Title / Description'),
        'Fuel',
      );
      final saveBtn = find.text('Save Expense');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Fuel'), findsOneWidget);

      await db.close();
    });
  });

  group('Auto update popup, daily skip & hide mode state', () {
    testWidgets('Auto-pops optional update dialog on boot with daily skip', (
      tester,
    ) async {
      final firstSeen = DateTime.now().subtract(const Duration(days: 5));
      SharedPreferences.setMockInitialValues({
        AppConstants.prefPrivacyAcceptedVersion: '2.0',
        AppConstants.prefUpdateAvailableVersion: '9.9.9',
        AppConstants.prefUpdateFirstSeenAt: firstSeen.toIso8601String(),
        AppConstants.prefUpdateNotes: 'Bug fixes & faster startup',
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

      expect(find.text('Update Available (9.9.9)'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.textContaining('Skip Today'), findsOneWidget);

      await tester.tap(find.textContaining('Skip Today'));
      await tester.pumpAndSettle();

      expect(find.text('Update Available (9.9.9)'), findsNothing);
      expect(find.text('CASH IN'), findsOneWidget);

      await db.close();
    });

    test('InAppUpdateDownloadState formats percentage and size progress', () {
      const state = InAppUpdateDownloadState(
        stage: InAppDownloadStage.downloading,
        targetVersion: '3.1.0',
        receivedBytes: 12 * 1024 * 1024,
        totalBytes: 24 * 1024 * 1024,
        isHidden: true,
      );
      expect(state.isDownloading, isTrue);
      expect(state.isHidden, isTrue);
      expect(state.percent, 50);
      expect(state.formattedSizeProgress, '12.0 MB / 24.0 MB');
    });
  });
}
