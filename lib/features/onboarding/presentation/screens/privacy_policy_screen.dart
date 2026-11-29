import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../services/app_update_service.dart';
import '../../../../themes/app_colors.dart';

class PrivacyPolicyScreen extends ConsumerStatefulWidget {
  const PrivacyPolicyScreen({
    super.key,
    this.viewOnly = false,
  });

  final bool viewOnly;

  @override
  ConsumerState<PrivacyPolicyScreen> createState() =>
      _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends ConsumerState<PrivacyPolicyScreen> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: widget.viewOnly
          ? AppBar(title: const Text('Privacy Policy'))
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.viewOnly) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.accentSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        LucideIcons.shieldCheck,
                        size: 22,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome to ${AppConstants.appName} ${AppConstants.appVersion}',
                            style: textTheme.titleLarge,
                          ),
                          Text(
                            'Privacy Policy & Offline Guarantee',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PolicyHighlight(
                          icon: LucideIcons.database,
                          color: colors.cashIn,
                          title: '100% Local & Offline Storage',
                          body:
                              'All transactions, accounts, categories, and preferences are stored strictly inside your device\'s local SQLite database. CashFlow never uploads your financial records to external servers.',
                        ),
                        const SizedBox(height: 16),
                        _PolicyHighlight(
                          icon: LucideIcons.eyeOff,
                          color: colors.accent,
                          title: 'Zero Tracking, Zero Ads',
                          body:
                              'CashFlow does not collect personal analytics, behavioral tracking, advertising IDs, or third-party telemetry.',
                        ),
                        const SizedBox(height: 16),
                        _PolicyHighlight(
                          icon: LucideIcons.hardDriveDownload,
                          color: const Color(0xFFF59E0B),
                          title: 'Backups & Exports Under Your Control',
                          body:
                              'CSV exports and JSON ledger backups are only created when you explicitly tap Export or Backup in Settings, and are saved or shared solely where you choose.',
                        ),
                        const SizedBox(height: 16),
                        _PolicyHighlight(
                          icon: LucideIcons.refreshCw,
                          color: const Color(0xFF14B8A6),
                          title: 'Data Preservation on App Updates',
                          body:
                              'Upgrading CashFlow to newer versions preserves your existing accounts, categories, and transaction history automatically.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!widget.viewOnly) ...[
                const SizedBox(height: 14),
                InkWell(
                  onTap: () {
                    AppHaptics.selection();
                    setState(() => _checked = !_checked);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _checked ? colors.accent : colors.cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _checked,
                          activeColor: colors.accent,
                          onChanged: (val) {
                            AppHaptics.selection();
                            setState(() => _checked = val ?? false);
                          },
                        ),
                        Expanded(
                          child: Text(
                            'I have read and accept the CashFlow Privacy Policy.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _checked
                        ? () async {
                            AppHaptics.medium();
                            await ref
                                .read(privacyAcceptedProvider.notifier)
                                .accept();
                          }
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Accept & Continue',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyHighlight extends StatelessWidget {
  const _PolicyHighlight({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(body, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
