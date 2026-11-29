import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/constants/default_categories.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/account_model.dart';
import '../../../../services/financial_calculator.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/confirmation_dialog.dart';

Future<void> showAccountSwitcherSheet(BuildContext context) {
  AppHaptics.light();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const _AccountSwitcherSheet(),
  );
}

Future<void> showAccountEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  CashAccount? existing,
}) async {
  final accounts = ref.read(allAccountsProvider).value ?? const [];
  final active = ref.read(activeAccountProvider);
  final nameController = TextEditingController(text: existing?.name ?? '');
  var currencyCode = existing?.currencyCode ?? active.currencyCode;
  final currency = CurrencyConfig.fromCode(currencyCode);
  final openingController = TextEditingController(
    text: existing == null || existing.openingBalanceMinorUnits == 0
        ? '0'
        : CurrencyFormatter.formatForInput(
            existing.openingBalanceMinorUnits,
            currency,
          ),
  );
  var colorValue = existing?.colorValue ??
      CategoryIconRegistry.paletteColors[
          accounts.length % CategoryIconRegistry.paletteColors.length];
  String? error;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final colors = ctx.cashFlowColors;
        final activeCurrency = CurrencyConfig.fromCode(currencyCode);
        return AlertDialog(
          title: Text(existing == null ? 'New Account' : 'Edit Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Account Name',
                    hintText: 'e.g. Shop Cashbook, Savings',
                    errorText: error,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: currencyCode,
                  decoration: const InputDecoration(labelText: 'Currency'),
                  items: CurrencyConfig.supported
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.code,
                          child: Text('${c.symbol} ${c.code} · ${c.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => currencyCode = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: openingController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Opening Balance',
                    prefixText: '${activeCurrency.symbol} ',
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CategoryIconRegistry.paletteColors.take(6).map((c) {
                    final selected = c == colorValue;
                    return GestureDetector(
                      onTap: () => setState(() => colorValue = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: colors.textPrimary, width: 2.5)
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                LucideIcons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  setState(() => error = 'Enter an account name');
                  return;
                }
                final openingUnits = CurrencyFormatter.parseToMinorUnits(
                      openingController.text,
                      activeCurrency,
                      allowZero: true,
                      allowNegative: true,
                    ) ??
                    0;

                final accountRepo = ref.read(accountRepositoryProvider);
                final prefsRepo = ref.read(preferencesRepositoryProvider);

                if (existing == null) {
                  final created = await accountRepo.create(
                    name: name,
                    currencyCode: currencyCode,
                    openingBalanceMinorUnits: openingUnits,
                    colorValue: colorValue,
                  );
                  await prefsRepo.updateActiveAccountId(created.id);
                } else {
                  await accountRepo.update(
                    existing.copyWith(
                      name: name,
                      currencyCode: currencyCode,
                      openingBalanceMinorUnits: openingUnits,
                      colorValue: colorValue,
                    ),
                  );
                  if (existing.id == active.id) {
                    await prefsRepo.updateAccountName(name);
                    await prefsRepo.updateCurrency(currencyCode);
                    await prefsRepo.updateOpeningBalance(openingUnits);
                  }
                }
                AppHaptics.medium();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        );
      },
    ),
  );

  nameController.dispose();
  openingController.dispose();
}

class _AccountSwitcherSheet extends ConsumerWidget {
  const _AccountSwitcherSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final accounts = ref.watch(allAccountsProvider).value ?? const [];
    final active = ref.watch(activeAccountProvider);
    final allRawTxs = ref.watch(allTransactionsRawProvider).value ?? const [];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
          Row(
            children: [
              Text('Accounts', style: textTheme.titleLarge),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: () => showAccountEditorDialog(context, ref),
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('Add Account'),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accentSurface,
                  foregroundColor: colors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: accounts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, index) {
                final acc = accounts[index];
                final isSelected = acc.id == active.id;
                final accTxs =
                    allRawTxs.where((t) => t.accountId == acc.id).toList();
                final summary = FinancialCalculator.computeSummary(
                  transactions: accTxs,
                  openingBalanceMinorUnits: acc.openingBalanceMinorUnits,
                );
                final accColor = Color(acc.colorValue);

                return InkWell(
                  onTap: () async {
                    AppHaptics.selection();
                    await ref
                        .read(preferencesRepositoryProvider)
                        .updateActiveAccountId(acc.id);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accentSurface.withValues(alpha: 0.45)
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.cardBorder,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            LucideIcons.wallet,
                            size: 20,
                            color: accColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc.name,
                                style: textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${CurrencyFormatter.format(summary.netBalanceMinorUnits, acc.currency, trimTrailingZeroDecimals: true)} · ${accTxs.length} entries',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Account',
                          icon: Icon(
                            LucideIcons.pencil,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          onPressed: () => showAccountEditorDialog(
                            context,
                            ref,
                            existing: acc,
                          ),
                        ),
                        if (accounts.length > 1)
                          IconButton(
                            tooltip: 'Delete Account',
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 16,
                              color: colors.cashOut,
                            ),
                            onPressed: () async {
                              final ok = await showConfirmationDialog(
                                context: context,
                                title: 'Delete "${acc.name}"?',
                                message:
                                    'This will permanently delete this account and its ${accTxs.length} entries.',
                              );
                              if (!ok) return;
                              await ref
                                  .read(accountRepositoryProvider)
                                  .delete(acc);
                              if (isSelected) {
                                final remaining = accounts
                                    .where((a) => a.id != acc.id)
                                    .toList();
                                if (remaining.isNotEmpty) {
                                  await ref
                                      .read(preferencesRepositoryProvider)
                                      .updateActiveAccountId(
                                          remaining.first.id);
                                }
                              }
                            },
                          ),
                        if (isSelected)
                          Icon(
                            LucideIcons.circleCheck,
                            size: 20,
                            color: colors.accent,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
