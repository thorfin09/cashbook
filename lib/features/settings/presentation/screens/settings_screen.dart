import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/user_preferences_model.dart';
import '../../../../services/app_update_service.dart';
import '../../../../services/csv_export_service.dart';
import '../../../../services/in_app_update_controller.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/confirmation_dialog.dart';
import '../../../../widgets/update_gate_screen.dart';
import '../../../accounts/presentation/widgets/account_switcher_sheet.dart';
import '../widgets/about_dialog.dart';
import '../widgets/account_name_dialog.dart';
import '../widgets/currency_picker_sheet.dart';
import '../widgets/opening_balance_dialog.dart';
import '../widgets/theme_picker_sheet.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _exportCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final activeAccount = ref.read(activeAccountProvider);
      final allTxs = await ref.read(transactionRepositoryProvider).getAll();
      final transactions = allTxs
          .where((t) => t.accountId == activeAccount.id)
          .toList(growable: false);
      if (transactions.isEmpty) {
        _showMessage('No transactions in ${activeAccount.name} to export.');
        return;
      }
      final categories = await ref.read(categoryRepositoryProvider).getAll();
      final categoriesById = {for (final c in categories) c.id: c};

      final file = await CsvExportService.writeCsvFile(
        transactions: transactions,
        categoriesById: categoriesById,
        currency: activeAccount.currency,
      );

      await AppHaptics.medium();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'CashFlow (${activeAccount.name}) Export',
        ),
      );
      _showMessage('Exported ${transactions.length} transactions to CSV.');
    } catch (e) {
      _showMessage('CSV export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backupLocally(UserPreferencesModel prefs) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final transactions =
          await ref.read(transactionRepositoryProvider).getAll();
      final categories = await ref.read(categoryRepositoryProvider).getAll();
      final accounts = await ref.read(accountRepositoryProvider).getAll();
      final backupService = ref.read(backupServiceProvider);

      final result = await backupService.writeBackupToDeviceAndDownloads(
        preferences: prefs,
        categories: categories,
        transactions: transactions,
        accounts: accounts,
      );

      await AppHaptics.medium();
      if (!mounted) return;
      _showBackupSavedDialog(
        result.localFile,
        downloadsLocation: result.downloadsLocation,
      );
    } catch (e) {
      _showMessage('Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showBackupSavedDialog(
    File file, {
    String? downloadsLocation,
  }) async {
    final colors = context.cashFlowColors;
    final locationNote = downloadsLocation != null && downloadsLocation.isNotEmpty
        ? 'Saved to $downloadsLocation (and CashFlow internal backups).'
        : 'Saved locally as ${p.basename(file.path)}. You can also share or save a copy outside the app.';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup Saved'),
        content: Text(locationNote),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Done',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(LucideIcons.share2, size: 16),
            label: const Text('Share Copy'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await SharePlus.instance.share(
                ShareParams(
                  files: [XFile(file.path)],
                  subject: 'CashFlow Local Backup',
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _restoreBackup() async {
    if (_busy) return;
    final backupService = ref.read(backupServiceProvider);
    final localBackups = await backupService.listLocalBackups();
    if (!mounted) return;

    final colors = context.cashFlowColors;
    final selectedFile = await showModalBottomSheet<File?>(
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
                'Restore from Backup',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (localBackups.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No local backups saved inside CashFlow yet. You can pick a backup JSON file from your device.',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                )
              else ...[
                Text(
                  'Recent Local Backups',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                ...localBackups.take(5).map((f) {
                  final modified = f.lastModifiedSync();
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(
                      LucideIcons.database,
                      size: 18,
                      color: colors.accent,
                    ),
                    title: Text(p.basename(f.path)),
                    subtitle: Text(DateFormatter.fullDateTime(modified)),
                    onTap: () => Navigator.of(ctx).pop(f),
                  );
                }),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: BorderSide(color: colors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(LucideIcons.folderOpen, size: 18),
                label: const Text('Browse Device Files (.json)'),
                onPressed: () async {
                  final res = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['json'],
                  );
                  if (res.isNotEmpty &&
                      res.first.path != null &&
                      ctx.mounted) {
                    Navigator.of(ctx).pop(File(res.first.path!));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (selectedFile == null || !mounted) return;

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Restore Backup?',
      message:
          'Restoring "${p.basename(selectedFile.path)}" will replace your current accounts, transactions, categories, and settings.',
      confirmLabel: 'Restore',
      isDestructive: false,
    );
    if (!confirmed) return;

    setState(() => _busy = true);
    try {
      final rawJson = await selectedFile.readAsString();
      final restoredPrefs = await backupService.restoreFromJsonString(rawJson);
      await ref
          .read(preferencesRepositoryProvider)
          .syncSharedPrefsFromModel(restoredPrefs);
      ref
          .read(themeModeProvider.notifier)
          .syncFromPreference(restoredPrefs.themePreference);

      await AppHaptics.medium();
      _showMessage('Backup restored successfully.');
    } catch (e) {
      _showMessage('Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAllData() async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Clear All Data?',
      message:
          'This will permanently delete all transactions, custom accounts, custom categories, and reset your opening balance to 0.',
      confirmLabel: 'Clear Everything',
    );
    if (!confirmed) return;

    setState(() => _busy = true);
    try {
      await ref.read(appDatabaseProvider).clearAllLedgerData();
      await AppHaptics.heavy();
      _showMessage('All ledger data cleared.');
    } catch (e) {
      _showMessage('Failed to clear data: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkUpdates() async {
    final downloadState = ref.read(inAppUpdateProvider);
    final currentUpdate = ref.read(appUpdateStateProvider);
    if (downloadState.isActive) {
      ref.read(inAppUpdateProvider.notifier).showProgressModal();
      await showInAppUpdateProgressDialog(
        context,
        updateState: currentUpdate,
      );
      return;
    }

    await ref.read(appUpdateStateProvider.notifier).refresh();
    if (!mounted) return;
    final state = ref.read(appUpdateStateProvider);
    if (state.status == UpdateEnforcementStatus.none) {
      _showMessage(
        '${AppConstants.appName} ${AppConstants.appVersion} is up to date.',
      );
    } else if (!state.isMandatory) {
      await showOptionalUpdateDialog(
        context,
        state: state,
        onSkipToday: () {
          ref.read(appUpdateStateProvider.notifier).snoozeToday();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final prefs =
        ref.watch(userPreferencesProvider).value ??
        UserPreferencesModel.defaults();
    final activeAccount = ref.watch(activeAccountProvider);
    final accounts = ref.watch(allAccountsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const _SectionLabel('Accounts & Ledger'),
            _SettingsGroup(
              children: [
                _SettingsTile(
                  icon: LucideIcons.compass,
                  title: 'Trip Expense Calculator',
                  subtitle: 'Track trip costs, budgets & split bills',
                  onTap: () => context.push('/trip-calculator'),
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.layers,
                  title: 'Manage Accounts',
                  subtitle:
                      '${accounts.isEmpty ? 1 : accounts.length} ${accounts.length == 1 ? 'account' : 'accounts'} · Active: ${activeAccount.name}',
                  onTap: () => showAccountSwitcherSheet(context),
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.user,
                  title: 'Active Account Name',
                  subtitle: activeAccount.name,
                  onTap: () async {
                    final next = await showAccountNameDialog(
                      context: context,
                      currentName: activeAccount.name,
                    );
                    if (next != null) {
                      await ref.read(accountRepositoryProvider).update(
                            activeAccount.copyWith(name: next),
                          );
                      await ref
                          .read(preferencesRepositoryProvider)
                          .updateAccountName(next);
                    }
                  },
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.coins,
                  title: 'Currency',
                  subtitle:
                      '${activeAccount.currency.name} (${activeAccount.currency.symbol})',
                  onTap: () async {
                    final next = await showCurrencyPickerSheet(
                      context: context,
                      currentCode: activeAccount.currencyCode,
                    );
                    if (next != null) {
                      await ref.read(accountRepositoryProvider).update(
                            activeAccount.copyWith(currencyCode: next.code),
                          );
                      await ref
                          .read(preferencesRepositoryProvider)
                          .updateCurrency(next.code);
                    }
                  },
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.wallet,
                  title: 'Opening Balance',
                  subtitle: CurrencyFormatter.format(
                    activeAccount.openingBalanceMinorUnits,
                    activeAccount.currency,
                  ),
                  onTap: () async {
                    final next = await showOpeningBalanceDialog(
                      context: context,
                      currentMinorUnits: activeAccount.openingBalanceMinorUnits,
                      currency: activeAccount.currency,
                    );
                    if (next != null) {
                      await ref.read(accountRepositoryProvider).update(
                            activeAccount.copyWith(
                              openingBalanceMinorUnits: next,
                            ),
                          );
                      await ref
                          .read(preferencesRepositoryProvider)
                          .updateOpeningBalance(next);
                    }
                  },
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.tags,
                  title: 'Manage Categories',
                  subtitle: 'Add, edit, or delete custom categories',
                  onTap: () {
                    AppHaptics.selection();
                    context.push('/categories');
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),
            const _SectionLabel('Appearance'),
            _SettingsGroup(
              children: [
                _SettingsTile(
                  icon: LucideIcons.palette,
                  title: 'Theme',
                  subtitle: prefs.themePreference.label,
                  onTap: () async {
                    final next = await showThemePickerSheet(
                      context: context,
                      current: prefs.themePreference,
                    );
                    if (next != null) {
                      await ref
                          .read(themeModeProvider.notifier)
                          .setThemePreference(next);
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),
            const _SectionLabel('Data & Backup'),
            _SettingsGroup(
              children: [
                _SettingsTile(
                  icon: LucideIcons.fileSpreadsheet,
                  title: 'Export Transactions to CSV',
                  subtitle: 'Export ${activeAccount.name} entries offline',
                  onTap: _busy ? null : _exportCsv,
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.download,
                  title: 'Backup Database Locally',
                  subtitle: 'Save offline backup of all accounts & entries',
                  onTap: _busy ? null : () => _backupLocally(prefs),
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.upload,
                  title: 'Restore from Backup',
                  subtitle: 'Load a saved CashFlow backup file',
                  onTap: _busy ? null : _restoreBackup,
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.trash2,
                  iconColor: colors.cashOut,
                  titleColor: colors.cashOut,
                  title: 'Clear All Data',
                  subtitle: 'Remove all transactions, accounts & custom categories',
                  onTap: _busy ? null : _clearAllData,
                ),
              ],
            ),

            const SizedBox(height: 20),
            const _SectionLabel('Privacy, Updates & About'),
            _SettingsGroup(
              children: [
                _SettingsTile(
                  icon: LucideIcons.shieldCheck,
                  title: 'Privacy Policy',
                  subtitle: '100% offline guarantee · View accepted policy',
                  onTap: () => context.push('/privacy-policy'),
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.refreshCw,
                  title: 'Check for Updates',
                  subtitle: 'Current version ${AppConstants.appVersion}',
                  onTap: _checkUpdates,
                ),
                const Divider(indent: 54),
                _SettingsTile(
                  icon: LucideIcons.info,
                  title: 'About ${AppConstants.appName}',
                  subtitle: 'Version ${AppConstants.appVersion} · Offline Ledger',
                  onTap: () => showAboutCashFlowDialog(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: context.cashFlowColors.textMuted,
            ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    return ListTile(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.selection();
              onTap!();
            },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: (iconColor ?? colors.accent).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: iconColor ?? colors.accent),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: titleColor ?? colors.textPrimary,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
            ),
      ),
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: colors.textMuted,
      ),
    );
  }
}
