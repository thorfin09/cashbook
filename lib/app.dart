import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'features/onboarding/presentation/screens/privacy_policy_screen.dart';
import 'navigation/app_router.dart';
import 'services/app_update_service.dart';
import 'themes/app_theme.dart';
import 'themes/theme_provider.dart';
import 'widgets/update_gate_screen.dart';

class CashFlowApp extends ConsumerStatefulWidget {
  const CashFlowApp({super.key});

  @override
  ConsumerState<CashFlowApp> createState() => _CashFlowAppState();
}

class _CashFlowAppState extends ConsumerState<CashFlowApp> {
  bool _checkedUpdateOnBoot = false;
  bool _shownOptionalPrompt = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_checkedUpdateOnBoot && mounted) {
        _checkedUpdateOnBoot = true;
        ref.read(appUpdateStateProvider.notifier).refresh();
      }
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
        if (updateState.shouldPromptOptional && !_shownOptionalPrompt) {
          _shownOptionalPrompt = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            showOptionalUpdateDialog(
              context,
              state: updateState,
              onSkipOneMonth: () {
                ref.read(appUpdateStateProvider.notifier).snoozeOneMonth();
              },
            );
          });
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
