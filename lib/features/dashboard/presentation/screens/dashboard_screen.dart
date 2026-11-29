import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/transaction_model.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/cash_entry_sheet.dart';
import '../../../../widgets/confirmation_dialog.dart';
import '../../../../widgets/transaction_detail_sheet.dart';
import '../../../accounts/presentation/widgets/account_switcher_sheet.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/balance_card.dart';
import '../widgets/cash_action_buttons.dart';
import '../widgets/monthly_overview_card.dart';
import '../widgets/recent_transactions_section.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _openEntrySheet(
    BuildContext context,
    TransactionType type, {
    CashTransaction? existing,
  }) async {
    AppHaptics.light();
    await showCashEntrySheet(
      context: context,
      initialType: type,
      existingTransaction: existing,
    );
  }

  Future<bool> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    CashTransaction tx,
  ) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete Transaction?',
      message:
          'This will permanently remove this entry and update your ledger balance.',
    );
    if (!confirmed) return false;
    await ref.read(transactionRepositoryProvider).delete(tx.id);
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final transactionsAsync = ref.watch(allTransactionsProvider);
    final activeAccount = ref.watch(activeAccountProvider);
    final currency = activeAccount.currency;
    final accountName = activeAccount.name;
    final summary = ref.watch(financialSummaryProvider);
    final recentTransactions = ref.watch(recentTransactionsProvider);
    final categoriesById = ref.watch(categoriesByIdProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.accent,
          onRefresh: () async {
            ref.invalidate(allTransactionsRawProvider);
            ref.invalidate(allAccountsProvider);
            ref.invalidate(allCategoriesProvider);
            ref.invalidate(userPreferencesProvider);
            await Future<void>.delayed(const Duration(milliseconds: 250));
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: colors.accentSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.cardBorder),
                          ),
                          child: Icon(
                            LucideIcons.wallet,
                            size: 20,
                            color: colors.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.appName,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              InkWell(
                                onTap: () => showAccountSwitcherSheet(context),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          accountName,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: colors.accent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        LucideIcons.chevronDown,
                                        size: 13,
                                        color: colors.accent,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Trip Expense Calculator',
                          onPressed: () {
                            AppHaptics.selection();
                            context.push('/trip-calculator');
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: colors.cardSurface,
                            side: BorderSide(color: colors.cardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            LucideIcons.compass,
                            size: 18,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Switch Account',
                          onPressed: () => showAccountSwitcherSheet(context),
                          style: IconButton.styleFrom(
                            backgroundColor: colors.cardSurface,
                            side: BorderSide(color: colors.cardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            LucideIcons.layers,
                            size: 18,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Settings & Profile',
                          onPressed: () {
                            AppHaptics.selection();
                            context.go('/settings');
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: colors.cardSurface,
                            side: BorderSide(color: colors.cardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            LucideIcons.settings,
                            size: 20,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (transactionsAsync.isLoading &&
                        transactionsAsync.value == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      BalanceCard(summary: summary, currency: currency),
                      const SizedBox(height: 16),
                      CashActionButtons(
                        onCashIn: () => _openEntrySheet(
                          context,
                          TransactionType.cashIn,
                        ),
                        onCashOut: () => _openEntrySheet(
                          context,
                          TransactionType.cashOut,
                        ),
                      ),
                      const SizedBox(height: 18),
                      MonthlyOverviewCard(summary: summary, currency: currency),
                      const SizedBox(height: 22),
                      RecentTransactionsSection(
                        transactions: recentTransactions,
                        categoriesById: categoriesById,
                        currency: currency,
                        onViewAll: () {
                          AppHaptics.selection();
                          context.go('/transactions');
                        },
                        onTapTransaction: (tx) {
                          showTransactionDetailSheet(
                            context: context,
                            transaction: tx,
                            category: categoriesById[tx.categoryId],
                            currency: currency,
                            onEdit: () => _openEntrySheet(
                              context,
                              tx.type,
                              existing: tx,
                            ),
                            onDelete: () => ref
                                .read(transactionRepositoryProvider)
                                .delete(tx.id),
                          );
                        },
                        onEditTransaction: (tx) => _openEntrySheet(
                          context,
                          tx.type,
                          existing: tx,
                        ),
                        onDeleteTransaction: (tx) =>
                            _confirmAndDelete(context, ref, tx),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
