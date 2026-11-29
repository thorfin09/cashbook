import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum TripExpenseCategory {
  transport('Transport', LucideIcons.car, Color(0xFF3B82F6)),
  stay('Stay', LucideIcons.bedDouble, Color(0xFF8B5CF6)),
  food('Food & Dining', LucideIcons.utensils, Color(0xFFF59E0B)),
  activities('Activities', LucideIcons.ticket, Color(0xFF10B981)),
  shopping('Shopping', LucideIcons.shoppingBag, Color(0xFFEC4899)),
  other('Other', LucideIcons.receipt, Color(0xFF64748B));

  const TripExpenseCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static TripExpenseCategory fromName(String? raw) {
    return values.firstWhere(
      (e) => e.name == raw,
      orElse: () => TripExpenseCategory.other,
    );
  }
}

class TripParticipant {
  const TripParticipant({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory TripParticipant.fromJson(Map<String, dynamic> json) {
    return TripParticipant(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Member',
    );
  }
}

class TripExpense {
  const TripExpense({
    required this.id,
    required this.title,
    required this.amountMinorUnits,
    required this.paidById,
    required this.splitAmongIds,
    required this.category,
    required this.date,
    this.notes,
  });

  final String id;
  final String title;
  final int amountMinorUnits;
  final String paidById;
  final List<String> splitAmongIds;
  final TripExpenseCategory category;
  final DateTime date;
  final String? notes;

  TripExpense copyWith({
    String? title,
    int? amountMinorUnits,
    String? paidById,
    List<String>? splitAmongIds,
    TripExpenseCategory? category,
    DateTime? date,
    String? notes,
  }) {
    return TripExpense(
      id: id,
      title: title ?? this.title,
      amountMinorUnits: amountMinorUnits ?? this.amountMinorUnits,
      paidById: paidById ?? this.paidById,
      splitAmongIds: splitAmongIds ?? this.splitAmongIds,
      category: category ?? this.category,
      date: date ?? this.date,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amountMinorUnits': amountMinorUnits,
        'paidById': paidById,
        'splitAmongIds': splitAmongIds,
        'category': category.name,
        'date': date.toIso8601String(),
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };

  factory TripExpense.fromJson(Map<String, dynamic> json) {
    final splitList = (json['splitAmongIds'] as List?)
            ?.map((e) => e.toString())
            .toList(growable: false) ??
        const <String>[];
    return TripExpense(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Expense',
      amountMinorUnits: (json['amountMinorUnits'] as num?)?.toInt() ?? 0,
      paidById: (json['paidById'] as String?) ?? '',
      splitAmongIds: splitList,
      category: TripExpenseCategory.fromName(json['category'] as String?),
      date: DateTime.tryParse((json['date'] as String?) ?? '') ??
          DateTime.now(),
      notes: json['notes'] as String?,
    );
  }
}

class TripPlan {
  const TripPlan({
    required this.id,
    required this.name,
    this.destination = '',
    this.budgetMinorUnits,
    required this.participants,
    required this.expenses,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String destination;
  final int? budgetMinorUnits;
  final List<TripParticipant> participants;
  final List<TripExpense> expenses;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get totalMinorUnits =>
      expenses.fold<int>(0, (sum, e) => sum + e.amountMinorUnits);

  int get perPersonAverageMinorUnits {
    if (participants.isEmpty) return totalMinorUnits;
    return totalMinorUnits ~/ participants.length;
  }

  int? get remainingBudgetMinorUnits =>
      budgetMinorUnits == null ? null : budgetMinorUnits! - totalMinorUnits;

  TripPlan copyWith({
    String? name,
    String? destination,
    int? budgetMinorUnits,
    bool clearBudget = false,
    List<TripParticipant>? participants,
    List<TripExpense>? expenses,
    DateTime? updatedAt,
  }) {
    return TripPlan(
      id: id,
      name: name ?? this.name,
      destination: destination ?? this.destination,
      budgetMinorUnits: clearBudget
          ? null
          : (budgetMinorUnits ?? this.budgetMinorUnits),
      participants: participants ?? this.participants,
      expenses: expenses ?? this.expenses,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'destination': destination,
        if (budgetMinorUnits != null) 'budgetMinorUnits': budgetMinorUnits,
        'participants': participants.map((p) => p.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TripPlan.fromJson(Map<String, dynamic> json) {
    final participants = (json['participants'] as List?)
            ?.whereType<Map>()
            .map((e) => TripParticipant.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false) ??
        const [TripParticipant(id: 'me', name: 'Me')];
    final expenses = (json['expenses'] as List?)
            ?.whereType<Map>()
            .map((e) => TripExpense.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false) ??
        const <TripExpense>[];
    return TripPlan(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Trip',
      destination: (json['destination'] as String?) ?? '',
      budgetMinorUnits: (json['budgetMinorUnits'] as num?)?.toInt(),
      participants: participants.isEmpty
          ? const [TripParticipant(id: 'me', name: 'Me')]
          : participants,
      expenses: expenses,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class TripParticipantBalance {
  const TripParticipantBalance({
    required this.participant,
    required this.paidMinorUnits,
    required this.owedShareMinorUnits,
  });

  final TripParticipant participant;
  final int paidMinorUnits;
  final int owedShareMinorUnits;

  /// Positive means this person should receive money back; negative means owes.
  int get netMinorUnits => paidMinorUnits - owedShareMinorUnits;
}

class TripSettlementTransfer {
  const TripSettlementTransfer({
    required this.from,
    required this.to,
    required this.amountMinorUnits,
  });

  final TripParticipant from;
  final TripParticipant to;
  final int amountMinorUnits;
}

class TripCategoryBreakdown {
  const TripCategoryBreakdown({
    required this.category,
    required this.amountMinorUnits,
    required this.sharePercent,
  });

  final TripExpenseCategory category;
  final int amountMinorUnits;
  final double sharePercent;
}

class TripSummaryComputation {
  const TripSummaryComputation({
    required this.balances,
    required this.settlements,
    required this.categoryBreakdown,
  });

  final List<TripParticipantBalance> balances;
  final List<TripSettlementTransfer> settlements;
  final List<TripCategoryBreakdown> categoryBreakdown;
}

/// Exact integer-minor-unit trip split & debt minimization engine.
class TripCalculatorEngine {
  TripCalculatorEngine._();

  static TripSummaryComputation compute(TripPlan trip) {
    final participants = trip.participants;
    final paidByMap = <String, int>{
      for (final p in participants) p.id: 0,
    };
    final owedMap = <String, int>{
      for (final p in participants) p.id: 0,
    };
    final catMap = <TripExpenseCategory, int>{};

    final validParticipantIds = participants.map((p) => p.id).toSet();

    for (final expense in trip.expenses) {
      if (expense.amountMinorUnits <= 0) continue;

      catMap[expense.category] =
          (catMap[expense.category] ?? 0) + expense.amountMinorUnits;

      if (validParticipantIds.contains(expense.paidById)) {
        paidByMap[expense.paidById] =
            (paidByMap[expense.paidById] ?? 0) + expense.amountMinorUnits;
      }

      // Filter split recipients to valid participants; fallback to all participants.
      var recipients = expense.splitAmongIds
          .where(validParticipantIds.contains)
          .toList(growable: false);
      if (recipients.isEmpty) {
        recipients = participants.map((p) => p.id).toList(growable: false);
      }
      if (recipients.isEmpty) continue;

      // Exact integer split: distribute remainder 1 minor unit at a time.
      final count = recipients.length;
      final baseShare = expense.amountMinorUnits ~/ count;
      final remainder = expense.amountMinorUnits % count;
      for (var i = 0; i < count; i++) {
        final pid = recipients[i];
        final extra = i < remainder ? 1 : 0;
        owedMap[pid] = (owedMap[pid] ?? 0) + baseShare + extra;
      }
    }

    final balances = participants
        .map(
          (p) => TripParticipantBalance(
            participant: p,
            paidMinorUnits: paidByMap[p.id] ?? 0,
            owedShareMinorUnits: owedMap[p.id] ?? 0,
          ),
        )
        .toList(growable: false);

    final settlements = _computeMinimalTransfers(balances);

    final total = trip.totalMinorUnits;
    final categoryBreakdown = catMap.entries
        .map(
          (entry) => TripCategoryBreakdown(
            category: entry.key,
            amountMinorUnits: entry.value,
            sharePercent: total > 0 ? (entry.value / total) * 100 : 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.amountMinorUnits.compareTo(a.amountMinorUnits));

    return TripSummaryComputation(
      balances: balances,
      settlements: settlements,
      categoryBreakdown: categoryBreakdown,
    );
  }

  static List<TripSettlementTransfer> _computeMinimalTransfers(
    List<TripParticipantBalance> balances,
  ) {
    final debtors = <MapEntry<TripParticipant, int>>[];
    final creditors = <MapEntry<TripParticipant, int>>[];

    for (final bal in balances) {
      if (bal.netMinorUnits < 0) {
        debtors.add(MapEntry(bal.participant, -bal.netMinorUnits));
      } else if (bal.netMinorUnits > 0) {
        creditors.add(MapEntry(bal.participant, bal.netMinorUnits));
      }
    }

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <TripSettlementTransfer>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final amount =
          debtor.value < creditor.value ? debtor.value : creditor.value;

      if (amount > 0) {
        transfers.add(
          TripSettlementTransfer(
            from: debtor.key,
            to: creditor.key,
            amountMinorUnits: amount,
          ),
        );
      }

      final remDebtor = debtor.value - amount;
      final remCreditor = creditor.value - amount;

      if (remDebtor == 0) {
        i++;
      } else {
        debtors[i] = MapEntry(debtor.key, remDebtor);
      }

      if (remCreditor == 0) {
        j++;
      } else {
        creditors[j] = MapEntry(creditor.key, remCreditor);
      }
    }

    return transfers;
  }
}
