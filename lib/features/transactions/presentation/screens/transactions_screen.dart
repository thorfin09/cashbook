import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/category_model.dart';
import '../../../../models/transaction_model.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/cash_entry_sheet.dart';
import '../../../../widgets/category_icon_badge.dart';
import '../../../../widgets/confirmation_dialog.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/transaction_detail_sheet.dart';
import '../../../../widgets/transaction_tile.dart';
import '../providers/transactions_provider.dart';
import '../widgets/date_section_header.dart';
import '../widgets/transaction_filter_bar.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateFilter() async {
    final current = ref.read(transactionFilterProvider);
    final colors = context.cashFlowColors;

    final selected = await showModalBottomSheet<DateFilterPreset>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.cardBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Filter by Date',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...DateFilterPreset.values.map((preset) {
                final isSelected = preset == current.datePreset;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(preset.label),
                  trailing: isSelected
                      ? Icon(LucideIcons.check, color: colors.accent, size: 18)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(preset),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;

    if (selected == DateFilterPreset.specificDate) {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: current.specificDate ?? now,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked != null) {
        ref
            .read(transactionFilterProvider.notifier)
            .setDatePreset(DateFilterPreset.specificDate, specificDate: picked);
      }
    } else if (selected == DateFilterPreset.custom) {
      final now = DateTime.now();
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        initialDateRange: current.customDateRange ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now,
            ),
      );
      if (range != null) {
        ref
            .read(transactionFilterProvider.notifier)
            .setDatePreset(DateFilterPreset.custom, customRange: range);
      }
    } else {
      ref.read(transactionFilterProvider.notifier).setDatePreset(selected);
    }
  }

  Future<void> _pickCategoryFilter(List<CashCategory> categories) async {
    final current = ref.read(transactionFilterProvider);
    final colors = context.cashFlowColors;

    final filteredCats = current.typeFilter == null
        ? categories
        : categories.where((c) => c.type == current.typeFilter).toList();

    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        minChildSize: 0.35,
        builder: (ctx, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.cardBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Filter by Category',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: CategoryIconBadge(
                        iconKey: 'tags',
                        colorValue: colors.accent.toARGB32(),
                        size: 38,
                        iconSize: 18,
                      ),
                      title: const Text('All Categories'),
                      trailing: current.categoryId == null
                          ? Icon(LucideIcons.check, color: colors.accent, size: 18)
                          : null,
                      onTap: () => Navigator.of(ctx).pop('__ALL__'),
                    ),
                    const SizedBox(height: 4),
                    ...filteredCats.map((cat) {
                      final selected = cat.id == current.categoryId;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: CategoryIconBadge.fromCategory(
                          cat,
                          size: 38,
                          iconSize: 18,
                        ),
                        title: Text(cat.name),
                        subtitle: Text(cat.type.label),
                        trailing: selected
                            ? Icon(
                                LucideIcons.check,
                                color: colors.accent,
                                size: 18,
                              )
                            : null,
                        onTap: () => Navigator.of(ctx).pop(cat.id),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked == null) return;
    ref.read(transactionFilterProvider.notifier).setCategoryId(
          picked == '__ALL__' ? null : picked,
        );
  }

  Future<bool> _confirmAndDelete(CashTransaction tx) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete Transaction?',
      message:
          'This will permanently remove this entry and recalculate your balance.',
    );
    if (!confirmed) return false;
    await ref.read(transactionRepositoryProvider).delete(tx.id);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final filter = ref.watch(transactionFilterProvider);
    final groups = ref.watch(groupedTransactionsProvider);
    final categories = ref.watch(allCategoriesProvider).value ?? const [];
    final categoriesById = ref.watch(categoriesByIdProvider);
    final activeAccount = ref.watch(activeAccountProvider);
    final currency = activeAccount.currency;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: 'Quick Add Entry',
            icon: const Icon(LucideIcons.plus),
            onPressed: () {
              AppHaptics.light();
              showCashEntrySheet(
                context: context,
                initialType: filter.typeFilter ?? TransactionType.cashOut,
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.accent,
          onRefresh: () async {
            ref.invalidate(allTransactionsRawProvider);
            await Future<void>.delayed(const Duration(milliseconds: 250));
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: TransactionFilterBar(
                    filter: filter,
                    categories: categories,
                    searchController: _searchController,
                    onSearchChanged: (q) => ref
                        .read(transactionFilterProvider.notifier)
                        .setSearchQuery(q),
                    onTypeChanged: (type) => ref
                        .read(transactionFilterProvider.notifier)
                        .setTypeFilter(type),
                    onPickDateFilter: _pickDateFilter,
                    onPickCategoryFilter: () => _pickCategoryFilter(categories),
                    onClearFilters: () =>
                        ref.read(transactionFilterProvider.notifier).clearAll(),
                  ),
                ),
              ),
              if (groups.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateWidget(
                    icon: filter.hasActiveFilters
                        ? LucideIcons.searchX
                        : LucideIcons.receipt,
                    title: filter.hasActiveFilters
                        ? 'No matching transactions'
                        : 'Your ledger is empty',
                    subtitle: filter.hasActiveFilters
                        ? 'Try adjusting your search or clearing the active filters.'
                        : 'Recorded Cash In and Cash Out entries will appear here grouped by date.',
                    action: filter.hasActiveFilters
                        ? OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(transactionFilterProvider.notifier)
                                  .clearAll();
                            },
                            child: const Text('Clear Filters'),
                          )
                        : null,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  sliver: SliverList.builder(
                    itemCount: groups.length,
                    itemBuilder: (context, groupIndex) {
                      final group = groups[groupIndex];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DateSectionHeader(
                            date: group.date,
                            netMinorUnits: group.netMinorUnits,
                            currency: currency,
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: colors.cardSurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.cardBorder),
                            ),
                            child: Column(
                              children: List.generate(
                                group.transactions.length,
                                (idx) {
                                  final tx = group.transactions[idx];
                                  return Column(
                                    key: ValueKey('group_tx_${tx.id}'),
                                    children: [
                                      TransactionTile(
                                        transaction: tx,
                                        category: categoriesById[tx.categoryId],
                                        currency: currency,
                                        onTap: () {
                                          showTransactionDetailSheet(
                                            context: context,
                                            transaction: tx,
                                            category:
                                                categoriesById[tx.categoryId],
                                            currency: currency,
                                            onEdit: () => showCashEntrySheet(
                                              context: context,
                                              initialType: tx.type,
                                              existingTransaction: tx,
                                            ),
                                            onDelete: () => ref
                                                .read(
                                                  transactionRepositoryProvider,
                                                )
                                                .delete(tx.id),
                                          );
                                        },
                                        onEdit: () => showCashEntrySheet(
                                          context: context,
                                          initialType: tx.type,
                                          existingTransaction: tx,
                                        ),
                                        onDeleteConfirm: () =>
                                            _confirmAndDelete(tx),
                                      ),
                                      if (idx < group.transactions.length - 1)
                                        const Divider(
                                          indent: 68,
                                          endIndent: 14,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
