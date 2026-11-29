import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/confirmation_dialog.dart';
import '../../domain/trip_models.dart';
import '../providers/trip_calculator_provider.dart';
import '../widgets/trip_expense_sheet.dart';
import '../widgets/trip_form_sheet.dart';

class TripCalculatorScreen extends ConsumerStatefulWidget {
  const TripCalculatorScreen({super.key});

  @override
  ConsumerState<TripCalculatorScreen> createState() =>
      _TripCalculatorScreenState();
}

class _TripCalculatorScreenState extends ConsumerState<TripCalculatorScreen> {
  int _selectedSection = 0; // 0 = Expenses, 1 = Balances & Split, 2 = Categories

  Future<void> _copySummary(TripPlan trip, CurrencyConfig currency) async {
    final text = TripCalculatorNotifier.buildShareSummary(trip, currency);
    await Clipboard.setData(ClipboardData(text: text));
    await AppHaptics.light();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Trip summary & settlements copied to clipboard'),
      ),
    );
  }

  Future<void> _logToCashBook(TripPlan trip, CurrencyConfig currency) async {
    final summary = TripCalculatorEngine.compute(trip);
    final meBalance = summary.balances.isNotEmpty
        ? summary.balances.firstWhere(
            (b) => b.participant.name.toLowerCase() == 'me',
            orElse: () => summary.balances.first,
          )
        : null;
    final amount =
        (meBalance != null && meBalance.owedShareMinorUnits > 0)
            ? meBalance.owedShareMinorUnits
            : trip.perPersonAverageMinorUnits;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add trip expenses before logging.')),
      );
      return;
    }

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Log Share to CashBook?',
      message:
          'Record ${CurrencyFormatter.format(amount, currency)} as a Cash Out entry for "${trip.name}" in your active account?',
      confirmLabel: 'Log Cash Out',
    );
    if (!confirmed || !mounted) return;

    final activeAccount = ref.read(activeAccountProvider);
    await ref.read(transactionRepositoryProvider).create(
          accountId: activeAccount.id,
          amountMinorUnits: amount,
          type: TransactionType.cashOut,
          description: 'Trip: ${trip.name}',
          categoryId: 'cat_out_other',
          dateTime: DateTime.now(),
          paymentMethod: PaymentMethod.upi,
          notes: trip.destination.isNotEmpty
              ? 'Destination: ${trip.destination}'
              : 'Logged from Trip Expense Calculator',
        );
    await AppHaptics.medium();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Logged ${CurrencyFormatter.format(amount, currency)} to ${activeAccount.name}',
        ),
      ),
    );
  }

  Future<void> _deleteTrip(TripPlan trip) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete "${trip.name}"?',
      message: 'This removes this trip calculator plan and its trip expenses.',
      confirmLabel: 'Delete Trip',
    );
    if (!confirmed || !mounted) return;
    await ref.read(tripCalculatorProvider.notifier).deleteTrip(trip.id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final activeAccount = ref.watch(activeAccountProvider);
    final currency = activeAccount.currency;
    final calcState = ref.watch(tripCalculatorProvider);
    final trip = calcState.selectedTrip;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Expense Calculator'),
        actions: [
          IconButton(
            tooltip: 'New Trip',
            onPressed: () => showTripFormSheet(context, currency: currency),
            icon: const Icon(LucideIcons.plus, size: 20),
          ),
          if (trip != null) ...[
            IconButton(
              tooltip: 'Copy Split Summary',
              onPressed: () => _copySummary(trip, currency),
              icon: const Icon(LucideIcons.copy, size: 19),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  showTripFormSheet(
                    context,
                    currency: currency,
                    existing: trip,
                  );
                } else if (value == 'log') {
                  _logToCashBook(trip, currency);
                } else if (value == 'delete') {
                  _deleteTrip(trip);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit Trip & Members'),
                ),
                PopupMenuItem(
                  value: 'log',
                  child: Text('Log My Share to CashBook'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete Trip'),
                ),
              ],
            ),
          ],
        ],
      ),
      floatingActionButton: trip == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showTripExpenseSheet(
                context,
                trip: trip,
                currency: currency,
              ),
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Add Expense'),
            ),
      body: SafeArea(
        child: trip == null
            ? _EmptyTripState(
                onCreate: () => showTripFormSheet(context, currency: currency),
              )
            : _TripBody(
                trips: calcState.trips,
                trip: trip,
                currency: currency,
                selectedSection: _selectedSection,
                onSelectTrip: (id) =>
                    ref.read(tripCalculatorProvider.notifier).selectTrip(id),
                onSelectSection: (idx) =>
                    setState(() => _selectedSection = idx),
                onLogToLedger: () => _logToCashBook(trip, currency),
                onCopySummary: () => _copySummary(trip, currency),
                onEditExpense: (expense) => showTripExpenseSheet(
                  context,
                  trip: trip,
                  currency: currency,
                  existing: expense,
                ),
                onDeleteExpense: (expense) async {
                  await ref
                      .read(tripCalculatorProvider.notifier)
                      .deleteExpense(tripId: trip.id, expenseId: expense.id);
                },
              ),
      ),
    );
  }
}

class _EmptyTripState extends StatelessWidget {
  const _EmptyTripState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.cardSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.accentSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.compass,
                  size: 30,
                  color: colors.accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Plan & Split Any Trip',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Track travel, hotel, food & activity costs, compare against a trip budget, and auto-calculate who owes whom.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Create Trip'),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(180, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripBody extends StatelessWidget {
  const _TripBody({
    required this.trips,
    required this.trip,
    required this.currency,
    required this.selectedSection,
    required this.onSelectTrip,
    required this.onSelectSection,
    required this.onLogToLedger,
    required this.onCopySummary,
    required this.onEditExpense,
    required this.onDeleteExpense,
  });

  final List<TripPlan> trips;
  final TripPlan trip;
  final CurrencyConfig currency;
  final int selectedSection;
  final ValueChanged<String> onSelectTrip;
  final ValueChanged<int> onSelectSection;
  final VoidCallback onLogToLedger;
  final VoidCallback onCopySummary;
  final ValueChanged<TripExpense> onEditExpense;
  final ValueChanged<TripExpense> onDeleteExpense;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final computed = TripCalculatorEngine.compute(trip);
    final participantById = {
      for (final p in trip.participants) p.id: p,
    };

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      children: [
        if (trips.length > 1) ...[
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: trips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final item = trips[idx];
                final selected = item.id == trip.id;
                return ChoiceChip(
                  selected: selected,
                  onSelected: (_) => onSelectTrip(item.id),
                  label: Text(item.name),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        _TripHeroCard(
          trip: trip,
          currency: currency,
          onLogToLedger: onLogToLedger,
        ),
        const SizedBox(height: 16),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(
              value: 0,
              icon: Icon(LucideIcons.list, size: 15),
              label: Text('Expenses'),
            ),
            ButtonSegment(
              value: 1,
              icon: Icon(LucideIcons.users, size: 15),
              label: Text('Split'),
            ),
            ButtonSegment(
              value: 2,
              icon: Icon(LucideIcons.chartPie, size: 15),
              label: Text('Categories'),
            ),
          ],
          selected: {selectedSection},
          onSelectionChanged: (set) => onSelectSection(set.first),
        ),
        const SizedBox(height: 16),
        if (selectedSection == 0) ...[
          if (trip.expenses.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.cardBorder),
              ),
              child: Text(
                'No expenses added to "${trip.name}" yet. Tap "+ Add Expense" below.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary),
              ),
            )
          else
            ...trip.expenses.map((expense) {
              final payer = participantById[expense.paidById]?.name ?? 'Member';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: colors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onEditExpense(expense),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: expense.category.color.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              expense.category.icon,
                              size: 20,
                              color: expense.category.color,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  expense.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Paid by $payer · Split ${expense.splitAmongIds.length} · ${DateFormatter.shortDate(expense.date)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: colors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(
                                  expense.amountMinorUnits,
                                  currency,
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: colors.textPrimary,
                                    ),
                              ),
                              IconButton(
                                tooltip: 'Delete Expense',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 15,
                                  color: colors.textMuted,
                                ),
                                onPressed: () => onDeleteExpense(expense),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ] else if (selectedSection == 1) ...[
          _BalancesCard(balances: computed.balances, currency: currency),
          const SizedBox(height: 14),
          _SettlementsCard(
            settlements: computed.settlements,
            currency: currency,
            onCopy: onCopySummary,
          ),
        ] else ...[
          _CategoryBreakdownCard(
            items: computed.categoryBreakdown,
            currency: currency,
          ),
        ],
      ],
    );
  }
}

class _TripHeroCard extends StatelessWidget {
  const _TripHeroCard({
    required this.trip,
    required this.currency,
    required this.onLogToLedger,
  });

  final TripPlan trip;
  final CurrencyConfig currency;
  final VoidCallback onLogToLedger;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final budget = trip.budgetMinorUnits;
    final spent = trip.totalMinorUnits;
    final ratio = (budget != null && budget > 0)
        ? (spent / budget).clamp(0.0, 1.0)
        : null;
    final overBudget = budget != null && spent > budget;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (trip.destination.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.mapPin,
                              size: 13,
                              color: colors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              trip.destination,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onLogToLedger,
                icon: const Icon(LucideIcons.bookmarkCheck, size: 15),
                label: const Text('Log Share'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total Spent',
                  value: CurrencyFormatter.format(spent, currency),
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Per Person (${trip.participants.length})',
                  value: CurrencyFormatter.format(
                    trip.perPersonAverageMinorUnits,
                    currency,
                  ),
                  color: colors.accent,
                ),
              ),
            ],
          ),
          if (budget != null && budget > 0) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Budget: ${CurrencyFormatter.format(budget, currency)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  overBudget
                      ? 'Over by ${CurrencyFormatter.format(spent - budget, currency)}'
                      : '${CurrencyFormatter.format(budget - spent, currency)} left',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: overBudget ? colors.cashOut : colors.cashIn,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: colors.subtleSurface,
                valueColor: AlwaysStoppedAnimation(
                  overBudget ? colors.cashOut : colors.cashIn,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: colors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _BalancesCard extends StatelessWidget {
  const _BalancesCard({
    required this.balances,
    required this.currency,
  });

  final List<TripParticipantBalance> balances;
  final CurrencyConfig currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Member Balances',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          ...balances.map((b) {
            final net = b.netMinorUnits;
            final netColor = net > 0
                ? colors.cashIn
                : (net < 0 ? colors.cashOut : colors.textMuted);
            final netText = net == 0
                ? 'Settled'
                : (net > 0
                      ? '+${CurrencyFormatter.format(net, currency)}'
                      : '-${CurrencyFormatter.format(net.abs(), currency)}');
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.participant.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Paid ${CurrencyFormatter.format(b.paidMinorUnits, currency)} · Share ${CurrencyFormatter.format(b.owedShareMinorUnits, currency)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    netText,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: netColor,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SettlementsCard extends StatelessWidget {
  const _SettlementsCard({
    required this.settlements,
    required this.currency,
    required this.onCopy,
  });

  final List<TripSettlementTransfer> settlements;
  final CurrencyConfig currency;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Who Owes Whom',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              TextButton.icon(
                onPressed: onCopy,
                icon: const Icon(LucideIcons.copy, size: 14),
                label: const Text('Share'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (settlements.isEmpty)
            Text(
              'Everyone is settled up.',
              style: TextStyle(color: colors.textSecondary),
            )
          else
            ...settlements.map((s) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.from.name} pays ${s.to.name}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(s.amountMinorUnits, currency),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: colors.accent,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.items,
    required this.currency,
  });

  final List<TripCategoryBreakdown> items;
  final CurrencyConfig currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: items.isEmpty
          ? Text(
              'No trip category data yet.',
              style: TextStyle(color: colors.textSecondary),
              textAlign: TextAlign.center,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Spending by Category',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                ...items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              item.category.icon,
                              size: 16,
                              color: item.category.color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.category.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${CurrencyFormatter.format(item.amountMinorUnits, currency)} (${item.sharePercent.toStringAsFixed(0)}%)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (item.sharePercent / 100).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: colors.subtleSurface,
                            valueColor: AlwaysStoppedAnimation(
                              item.category.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
