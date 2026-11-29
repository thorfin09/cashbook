import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'features/onboarding/presentation/screens/privacy_policy_screen.dart';
import 'navigation/app_router.dart';
import 'services/app_update_service.dart';
import 'services/in_app_update_controller.dart';
import 'themes/app_theme.dart';
import 'themes/theme_provider.dart';
import 'widgets/update_gate_screen.dart';

class CashFlowApp extends ConsumerStatefulWidget {
  const CashFlowApp({super.key});

  @override
  ConsumerState<CashFlowApp> createState() => _CashFlowAppState();
}

class _CashFlowAppState extends ConsumerState<CashFlowApp>
    with WidgetsBindingObserver {
  bool _checkedUpdateOnBoot = false;
  bool _promptScheduledOrOpen = false;
  String? _promptedVersion;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_checkedUpdateOnBoot && mounted) {
        _checkedUpdateOnBoot = true;
        ref.read(appUpdateStateProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(appUpdateStateProvider.notifier).checkIfStale();
    }
  }

  void _scheduleOptionalPopup(AppUpdateState updateState) {
    final version = updateState.availableVersion;
    if (_promptScheduledOrOpen && _promptedVersion == version) return;

    final downloadState = ref.read(inAppUpdateProvider);
    if (downloadState.isActive) return;

    _promptScheduledOrOpen = true;
    _promptedVersion = version;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final navContext = rootNavigatorKey.currentContext;
      if (navContext == null || !navContext.mounted) {
        _promptScheduledOrOpen = false;
        return;
      }
      final latestState = ref.read(appUpdateStateProvider);
      if (!latestState.shouldPromptOptional ||
          latestState.isMandatory ||
          !ref.read(privacyAcceptedProvider)) {
        return;
      }
      await showOptionalUpdateDialog(
        navContext,
        state: latestState,
        onSkipToday: () {
          ref.read(appUpdateStateProvider.notifier).snoozeToday();
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);
    final updateState = ref.watch(appUpdateStateProvider);
    final privacyAccepted = ref.watch(privacyAcceptedProvider);

    ref.listen(userPreferencesProvider, (_, next) {
      final pref = next.value?.themePreference;
      if (pref != null) {
        ref.read(themeModeProvider.notifier).syncFromPreference(pref);
      }
    });

    ref.listen<AppUpdateState>(appUpdateStateProvider, (_, next) {
      if (next.shouldPromptOptional &&
          !next.isMandatory &&
          ref.read(privacyAcceptedProvider)) {
        _scheduleOptionalPopup(next);
      }
    });

    if (privacyAccepted &&
        !updateState.isMandatory &&
        updateState.shouldPromptOptional) {
      _scheduleOptionalPopup(updateState);
    }

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 160),
      themeAnimationCurve: Curves.easeOutCubic,
      routerConfig: router,
      builder: (context, child) {
        if (updateState.isMandatory) {
          return UpdateGateScreen(state: updateState);
        }
        if (!privacyAccepted) {
          return const PrivacyPolicyScreen();
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
