import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/constants/app_constants.dart';
import '../services/app_update_service.dart';
import '../themes/app_colors.dart';

/// Full-screen blocking gate shown when an available update's 30-day
/// grace period has expired. Prevents loading the ledger until updated.
class UpdateGateScreen extends StatelessWidget {
  const UpdateGateScreen({
    super.key,
    required this.state,
  });

  final AppUpdateState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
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
                        color: colors.cashOutSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.cashOutBorder),
                      ),
                      child: Icon(
                        LucideIcons.circleAlert,
                        size: 30,
                        color: colors.cashOut,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Update Required',
                      style: textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${AppConstants.appName} ${state.availableVersion ?? ''} is required to continue. The 1-month skip period has ended.',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (state.releaseNotes != null &&
                        state.releaseNotes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.subtleSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          state.releaseNotes!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.cashInSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.shieldCheck,
                            size: 16,
                            color: colors.cashIn,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your ledger data is safely preserved and will remain intact after updating.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.cashIn,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final opened =
                              await AppUpdateService.openUpdateDownload(
                            state.downloadUrl,
                          );
                          if (!context.mounted) return;
                          if (!opened) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Update link copied: ${state.downloadUrl ?? AppConstants.githubReleasesPageUrl}',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.download, size: 18),
                        label: Text(
                          'Download ${state.availableVersion ?? 'Latest'} APK',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showOptionalUpdateDialog(
  BuildContext context, {
  required AppUpdateState state,
  required VoidCallback onSkipOneMonth,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      title: Text('Update Available (${state.availableVersion ?? ''})'),
      content: Text(
        'A newer version of ${AppConstants.appName} is available. '
        'You can skip this update for up to 1 month (${state.daysRemaining} days left). '
        'All your accounts and transactions are preserved across updates.'
        '${state.releaseNotes != null && state.releaseNotes!.isNotEmpty ? '\n\n${state.releaseNotes}' : ''}',
      ),
      actions: [
        TextButton(
          onPressed: () {
            onSkipOneMonth();
            Navigator.of(ctx).pop();
          },
          child: const Text('Skip for 1 Month'),
        ),
        FilledButton(
          onPressed: () async {
            Navigator.of(ctx).pop();
            final opened = await AppUpdateService.openUpdateDownload(
              state.downloadUrl,
            );
            if (!context.mounted || opened) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Download link copied: ${state.downloadUrl ?? AppConstants.githubReleasesPageUrl}',
                ),
              ),
            );
          },
          child: const Text('Update Now'),
        ),
      ],
    ),
  );
}
