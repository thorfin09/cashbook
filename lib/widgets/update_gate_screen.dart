import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/constants/app_constants.dart';
import '../services/app_update_service.dart';
import '../services/in_app_update_controller.dart';
import '../themes/app_colors.dart';

/// Full-screen blocking gate shown once the 1-month (30-day) daily-skip
/// window has expired. No skip option remains; user must update to proceed.
class UpdateGateScreen extends ConsumerStatefulWidget {
  const UpdateGateScreen({
    super.key,
    required this.state,
  });

  final AppUpdateState state;

  @override
  ConsumerState<UpdateGateScreen> createState() => _UpdateGateScreenState();
}

class _UpdateGateScreenState extends ConsumerState<UpdateGateScreen> {
  bool _compactMode = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final downloadState = ref.watch(inAppUpdateProvider);
    final controller = ref.read(inAppUpdateProvider.notifier);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: SingleChildScrollView(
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
                        '${AppConstants.appName} ${widget.state.availableVersion ?? ''} is required to continue. The 1-month daily skip window has ended.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      if (widget.state.releaseNotes != null &&
                          widget.state.releaseNotes!.trim().isNotEmpty &&
                          !_compactMode) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.subtleSurface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            widget.state.releaseNotes!,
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
                                'Your ledger data is safely preserved and stays intact after updating.',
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
                      if (downloadState.isActive) ...[
                        _InAppDownloadProgressCard(
                          downloadState: downloadState,
                          onRetry: () => controller.startDownload(widget.state),
                          onInstall: controller.triggerInstall,
                          onCancel: controller.cancelDownload,
                          onToggleHide: () =>
                              setState(() => _compactMode = !_compactMode),
                          hideLabel: _compactMode ? 'Show Details' : 'Hide',
                          onOpenBrowser: () =>
                              AppUpdateService.openUpdateDownload(
                            widget.state.downloadUrl,
                          ),
                        ),
                      ] else ...[
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: () =>
                                controller.startDownload(widget.state),
                            icon: const Icon(LucideIcons.download, size: 18),
                            label: Text(
                              'Download & Install ${widget.state.availableVersion ?? 'Latest'}',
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
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () async {
                            final opened =
                                await AppUpdateService.openUpdateDownload(
                              widget.state.downloadUrl,
                            );
                            if (!context.mounted || opened) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Update link copied: ${widget.state.downloadUrl ?? AppConstants.githubReleasesPageUrl}',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(LucideIcons.externalLink, size: 15),
                          label: const Text('Open in Browser Instead'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive in-app update dialog that handles:
/// 1) Initial prompt with daily "Skip Today (X days left)" + "Update Now"
/// 2) Live APK download progress bar + percentage + MB progress + "Hide" mode.
Future<void> showOptionalUpdateDialog(
  BuildContext context, {
  required AppUpdateState state,
  required VoidCallback onSkipToday,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _OptionalAndProgressUpdateDialog(
      updateState: state,
      onSkipToday: onSkipToday,
    ),
  );
}

Future<void> showInAppUpdateProgressDialog(
  BuildContext context, {
  required AppUpdateState updateState,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _OptionalAndProgressUpdateDialog(
      updateState: updateState,
      onSkipToday: null,
    ),
  );
}

class _OptionalAndProgressUpdateDialog extends ConsumerWidget {
  const _OptionalAndProgressUpdateDialog({
    required this.updateState,
    required this.onSkipToday,
  });

  final AppUpdateState updateState;
  final VoidCallback? onSkipToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.cashFlowColors;
    final downloadState = ref.watch(inAppUpdateProvider);
    final controller = ref.read(inAppUpdateProvider.notifier);

    if (downloadState.isActive && !downloadState.isHidden) {
      return AlertDialog(
        title: Row(
          children: [
            Icon(LucideIcons.download, size: 20, color: colors.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Updating to ${downloadState.targetVersion ?? updateState.availableVersion ?? 'Latest'}',
              ),
            ),
          ],
        ),
        content: _InAppDownloadProgressCard(
          downloadState: downloadState,
          onRetry: () => controller.startDownload(updateState),
          onInstall: controller.triggerInstall,
          onCancel: () async {
            await controller.cancelDownload();
            if (context.mounted) Navigator.of(context).pop();
          },
          onToggleHide: () {
            controller.hideProgressModal();
            Navigator.of(context).pop();
          },
          hideLabel: 'Hide',
          onOpenBrowser: () =>
              AppUpdateService.openUpdateDownload(updateState.downloadUrl),
        ),
      );
    }

    final remainingText = updateState.daysRemaining <= 1
        ? 'final day of grace period'
        : '${updateState.daysRemaining} days left in grace period';

    return AlertDialog(
      title: Row(
        children: [
          Icon(LucideIcons.sparkles, size: 20, color: colors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Update Available (${updateState.availableVersion ?? ''})',
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A newer version of ${AppConstants.appName} is ready. '
              'You can skip daily for up to 1 month ($remainingText); after 1 month, updating is required to load the app.',
            ),
            const SizedBox(height: 10),
            Text(
              'Your accounts and transactions stay safely preserved across updates.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.cashIn,
              ),
            ),
            if (updateState.releaseNotes != null &&
                updateState.releaseNotes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  updateState.releaseNotes!,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (onSkipToday != null)
          TextButton(
            onPressed: () {
              onSkipToday!();
              Navigator.of(context).pop();
            },
            child: Text('Skip Today (${updateState.daysRemaining}d)'),
          ),
        FilledButton.icon(
          onPressed: () {
            controller.startDownload(updateState);
          },
          icon: const Icon(LucideIcons.download, size: 16),
          label: const Text('Update Now'),
        ),
      ],
    );
  }
}

class _InAppDownloadProgressCard extends StatelessWidget {
  const _InAppDownloadProgressCard({
    required this.downloadState,
    required this.onRetry,
    required this.onInstall,
    required this.onCancel,
    required this.onToggleHide,
    required this.hideLabel,
    required this.onOpenBrowser,
  });

  final InAppUpdateDownloadState downloadState;
  final VoidCallback onRetry;
  final VoidCallback onInstall;
  final VoidCallback onCancel;
  final VoidCallback onToggleHide;
  final String hideLabel;
  final VoidCallback onOpenBrowser;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final pct = downloadState.percent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (downloadState.stage == InAppDownloadStage.downloading) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Downloading APK...',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              Text(
                pct != null ? '$pct%' : '...',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: colors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: downloadState.progress,
              minHeight: 8,
              backgroundColor: colors.subtleSurface,
              valueColor: AlwaysStoppedAnimation(colors.accent),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            downloadState.formattedSizeProgress,
            style: TextStyle(fontSize: 12, color: colors.textMuted),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(LucideIcons.x, size: 15),
                  label: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: onToggleHide,
                  icon: const Icon(LucideIcons.minimize2, size: 15),
                  label: Text(hideLabel),
                ),
              ),
            ],
          ),
        ] else if (downloadState.stage ==
            InAppDownloadStage.permissionRequired) ...[
          Text(
            'Allow "Install unknown apps" for CashFlow in Android Settings, then tap Install Now.',
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: AppUpdateService.openInstallPermissionSettings,
            icon: const Icon(LucideIcons.settings, size: 16),
            label: const Text('Open Install Permission'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onInstall,
            icon: const Icon(LucideIcons.packageCheck, size: 16),
            label: const Text('Install Now'),
          ),
        ] else if (downloadState.stage ==
            InAppDownloadStage.readyToInstall) ...[
          Row(
            children: [
              Icon(LucideIcons.packageCheck, size: 18, color: colors.cashIn),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'APK ready (${downloadState.formattedSizeProgress}). Tap Install Now if installer did not open automatically.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onInstall,
            icon: const Icon(LucideIcons.packageCheck, size: 16),
            label: const Text('Install Now'),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: onToggleHide,
            child: Text(hideLabel),
          ),
        ] else if (downloadState.stage == InAppDownloadStage.failed) ...[
          Text(
            downloadState.errorMessage ?? 'Update download failed.',
            style: TextStyle(color: colors.cashOut, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onOpenBrowser,
                  child: const Text('Browser'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Compact banner shown inside MainShell when download is running/ready in Hide Mode.
class HiddenUpdateBanner extends ConsumerWidget {
  const HiddenUpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.cashFlowColors;
    final downloadState = ref.watch(inAppUpdateProvider);
    final updateState = ref.watch(appUpdateStateProvider);
    final controller = ref.read(inAppUpdateProvider.notifier);

    if (!downloadState.isActive || !downloadState.isHidden) {
      return const SizedBox.shrink();
    }

    final isReady =
        downloadState.stage == InAppDownloadStage.readyToInstall;
    final pct = downloadState.percent;

    return Material(
      color: colors.accentSurface,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: () {
            if (isReady) {
              controller.triggerInstall();
            } else {
              controller.showProgressModal();
              showInAppUpdateProgressDialog(
                context,
                updateState: updateState,
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      isReady
                          ? LucideIcons.packageCheck
                          : LucideIcons.download,
                      size: 16,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isReady
                            ? 'CashFlow ${downloadState.targetVersion ?? ''} ready · Tap to Install'
                            : 'Downloading CashFlow ${downloadState.targetVersion ?? ''} ${pct != null ? '· $pct%' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      isReady ? 'Install' : 'Show',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: colors.accent,
                      ),
                    ),
                  ],
                ),
                if (downloadState.isDownloading) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: downloadState.progress,
                      minHeight: 4,
                      backgroundColor: colors.cardSurface,
                      valueColor: AlwaysStoppedAnimation(colors.accent),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
