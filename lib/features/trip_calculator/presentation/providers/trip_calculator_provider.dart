import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../themes/theme_provider.dart';
import '../../domain/trip_models.dart';

class TripCalculatorState {
  const TripCalculatorState({
    required this.trips,
    this.selectedTripId,
  });

  final List<TripPlan> trips;
  final String? selectedTripId;

  TripPlan? get selectedTrip {
    if (trips.isEmpty) return null;
    if (selectedTripId != null) {
      for (final t in trips) {
        if (t.id == selectedTripId) return t;
      }
    }
    return trips.first;
  }

  TripCalculatorState copyWith({
    List<TripPlan>? trips,
    String? selectedTripId,
    bool clearSelectedTrip = false,
  }) {
    return TripCalculatorState(
      trips: trips ?? this.trips,
      selectedTripId: clearSelectedTrip
          ? null
          : (selectedTripId ?? this.selectedTripId),
    );
  }
}

class TripCalculatorNotifier extends Notifier<TripCalculatorState> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  TripCalculatorState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(AppConstants.prefTripCalculatorJson);
    if (raw == null || raw.trim().isEmpty) {
      return const TripCalculatorState(trips: []);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final trips = (decoded['trips'] as List?)
                ?.whereType<Map>()
                .map((e) => TripPlan.fromJson(Map<String, dynamic>.from(e)))
                .toList(growable: false) ??
            const <TripPlan>[];
        final selectedId = decoded['selectedTripId'] as String?;
        return TripCalculatorState(
          trips: trips,
          selectedTripId: selectedId,
        );
      }
    } catch (_) {
      // Corrupt cache fallback
    }
    return const TripCalculatorState(trips: []);
  }

  Future<void> _persist(TripCalculatorState next) async {
    state = next;
    final payload = jsonEncode({
      'selectedTripId': next.selectedTripId,
      'trips': next.trips.map((t) => t.toJson()).toList(),
    });
    await _prefs.setString(AppConstants.prefTripCalculatorJson, payload);
  }

  void selectTrip(String tripId) {
    _persist(state.copyWith(selectedTripId: tripId));
  }

  Future<TripPlan> createTrip({
    required String name,
    String destination = '',
    int? budgetMinorUnits,
    required List<String> participantNames,
  }) async {
    final now = DateTime.now();
    final uniqueNames = <String>[];
    for (final raw in participantNames) {
      final cleaned = raw.trim();
      if (cleaned.isNotEmpty &&
          !uniqueNames.any((n) => n.toLowerCase() == cleaned.toLowerCase())) {
        uniqueNames.add(cleaned);
      }
    }
    if (uniqueNames.isEmpty) {
      uniqueNames.add('Me');
    }

    final participants = <TripParticipant>[];
    for (var i = 0; i < uniqueNames.length; i++) {
      participants.add(
        TripParticipant(
          id: 'p_${now.microsecondsSinceEpoch}_$i',
          name: uniqueNames[i],
        ),
      );
    }

    final trip = TripPlan(
      id: 'trip_${now.microsecondsSinceEpoch}',
      name: name.trim(),
      destination: destination.trim(),
      budgetMinorUnits: budgetMinorUnits,
      participants: participants,
      expenses: const [],
      createdAt: now,
      updatedAt: now,
    );

    final updated = [trip, ...state.trips];
    await _persist(
      state.copyWith(trips: updated, selectedTripId: trip.id),
    );
    return trip;
  }

  Future<void> updateTripDetails({
    required String tripId,
    required String name,
    String destination = '',
    int? budgetMinorUnits,
    bool clearBudget = false,
    List<TripParticipant>? participants,
  }) async {
    final nextTrips = state.trips.map((trip) {
      if (trip.id != tripId) return trip;
      return trip.copyWith(
        name: name.trim(),
        destination: destination.trim(),
        budgetMinorUnits: budgetMinorUnits,
        clearBudget: clearBudget,
        participants: participants ?? trip.participants,
        updatedAt: DateTime.now(),
      );
    }).toList(growable: false);

    await _persist(state.copyWith(trips: nextTrips));
  }

  Future<void> deleteTrip(String tripId) async {
    final remaining = state.trips
        .where((t) => t.id != tripId)
        .toList(growable: false);
    final nextSelected = remaining.isEmpty
        ? null
        : (state.selectedTripId == tripId
              ? remaining.first.id
              : state.selectedTripId);
    await _persist(
      TripCalculatorState(trips: remaining, selectedTripId: nextSelected),
    );
  }

  Future<void> saveExpense({
    required String tripId,
    TripExpense? existing,
    required String title,
    required int amountMinorUnits,
    required String paidById,
    required List<String> splitAmongIds,
    required TripExpenseCategory category,
    required DateTime date,
    String? notes,
  }) async {
    final now = DateTime.now();
    final nextTrips = state.trips.map((trip) {
      if (trip.id != tripId) return trip;
      final normalizedSplit = splitAmongIds.isEmpty
          ? trip.participants.map((p) => p.id).toList(growable: false)
          : splitAmongIds;

      final List<TripExpense> nextExpenses;
      if (existing != null) {
        nextExpenses = trip.expenses
            .map(
              (exp) => exp.id == existing.id
                  ? exp.copyWith(
                      title: title.trim(),
                      amountMinorUnits: amountMinorUnits,
                      paidById: paidById,
                      splitAmongIds: normalizedSplit,
                      category: category,
                      date: date,
                      notes: notes?.trim(),
                    )
                  : exp,
            )
            .toList(growable: false);
      } else {
        final created = TripExpense(
          id: 'texp_${now.microsecondsSinceEpoch}',
          title: title.trim(),
          amountMinorUnits: amountMinorUnits,
          paidById: paidById,
          splitAmongIds: normalizedSplit,
          category: category,
          date: date,
          notes: notes?.trim(),
        );
        nextExpenses = [created, ...trip.expenses];
      }

      nextExpenses.sort((a, b) => b.date.compareTo(a.date));
      return trip.copyWith(
        expenses: nextExpenses,
        updatedAt: now,
      );
    }).toList(growable: false);

    await _persist(state.copyWith(trips: nextTrips));
  }

  Future<void> deleteExpense({
    required String tripId,
    required String expenseId,
  }) async {
    final nextTrips = state.trips.map((trip) {
      if (trip.id != tripId) return trip;
      final remaining = trip.expenses
          .where((e) => e.id != expenseId)
          .toList(growable: false);
      return trip.copyWith(
        expenses: remaining,
        updatedAt: DateTime.now(),
      );
    }).toList(growable: false);

    await _persist(state.copyWith(trips: nextTrips));
  }

  /// Generates a clean plain-text settlement & cost summary for clipboard/share.
  static String buildShareSummary(TripPlan trip, CurrencyConfig currency) {
    final summary = TripCalculatorEngine.compute(trip);
    final buf = StringBuffer();
    buf.writeln('Trip: ${trip.name}');
    if (trip.destination.isNotEmpty) {
      buf.writeln('Destination: ${trip.destination}');
    }
    buf.writeln(
      'Total Spent: ${CurrencyFormatter.format(trip.totalMinorUnits, currency)}',
    );
    buf.writeln(
      'Avg / Person (${trip.participants.length}): '
      '${CurrencyFormatter.format(trip.perPersonAverageMinorUnits, currency)}',
    );
    if (trip.budgetMinorUnits != null) {
      final rem = trip.remainingBudgetMinorUnits!;
      buf.writeln(
        'Budget: ${CurrencyFormatter.format(trip.budgetMinorUnits!, currency)} '
        '(${rem >= 0 ? 'Left: ' : 'Over by: '}'
        '${CurrencyFormatter.format(rem.abs(), currency)})',
      );
    }

    if (summary.balances.isNotEmpty) {
      buf.writeln('\nBalances:');
      for (final b in summary.balances) {
        final netLabel = b.netMinorUnits == 0
            ? 'Settled'
            : (b.netMinorUnits > 0
                  ? '+${CurrencyFormatter.format(b.netMinorUnits, currency)} gets back'
                  : '-${CurrencyFormatter.format(b.netMinorUnits.abs(), currency)} owes');
        buf.writeln(
          '• ${b.participant.name}: Paid ${CurrencyFormatter.format(b.paidMinorUnits, currency)} | '
          'Share ${CurrencyFormatter.format(b.owedShareMinorUnits, currency)} ($netLabel)',
        );
      }
    }

    if (summary.settlements.isNotEmpty) {
      buf.writeln('\nSettlements:');
      for (final s in summary.settlements) {
        buf.writeln(
          '• ${s.from.name} -> ${s.to.name}: '
          '${CurrencyFormatter.format(s.amountMinorUnits, currency)}',
        );
      }
    }

    return buf.toString().trim();
  }
}

final tripCalculatorProvider =
    NotifierProvider<TripCalculatorNotifier, TripCalculatorState>(
  TripCalculatorNotifier.new,
);
