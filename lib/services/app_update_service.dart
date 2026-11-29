import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../themes/theme_provider.dart';

enum UpdateEnforcementStatus {
  none,
  optionalNotice,
  snoozed,
  mandatoryBlocked,
}

class ParsedReleaseInfo {
  const ParsedReleaseInfo({
    required this.version,
    this.notes,
    this.downloadUrl,
  });

  final String version;
  final String? notes;
  final String? downloadUrl;
}

class AppUpdateState {
  const AppUpdateState({
    required this.status,
    required this.currentVersion,
    this.availableVersion,
    this.releaseNotes,
    this.downloadUrl,
    this.firstSeenAt,
    this.daysRemaining = 0,
  });

  final UpdateEnforcementStatus status;
  final String currentVersion;
  final String? availableVersion;
  final String? releaseNotes;
  final String? downloadUrl;
  final DateTime? firstSeenAt;
  final int daysRemaining;

  bool get isMandatory => status == UpdateEnforcementStatus.mandatoryBlocked;
  bool get shouldPromptOptional =>
      status == UpdateEnforcementStatus.optionalNotice;

  static const AppUpdateState upToDate = AppUpdateState(
    status: UpdateEnforcementStatus.none,
    currentVersion: AppConstants.appVersion,
  );
}

class AppUpdateService {
  AppUpdateService(this._prefs);

  final SharedPreferences _prefs;

  static const MethodChannel _launcherChannel = MethodChannel(
    'com.cashflow.app/launcher',
  );
  static const MethodChannel _updaterChannel = MethodChannel(
    'com.cashflow.app/updater',
  );

  /// Returns the app cache directory dedicated to downloaded APK updates.
  static Future<String?> getUpdatesCacheDir() async {
    try {
      return await _updaterChannel.invokeMethod<String>('getUpdatesCacheDir');
    } catch (_) {
      return null;
    }
  }

  /// Opens Android's "Install unknown apps" permission page for CashFlow.
  static Future<bool> openInstallPermissionSettings() async {
    try {
      final opened = await _updaterChannel.invokeMethod<bool>(
        'openInstallPermissionSettings',
      );
      return opened == true;
    } catch (_) {
      return false;
    }
  }

  /// Triggers Android's package installer for a locally downloaded APK file.
  /// Returns `'launched'`, `'permission_required'`, or `'error:<reason>'`.
  static Future<String> installDownloadedApk(String path) async {
    try {
      final result = await _updaterChannel.invokeMethod<String>(
        'installApk',
        {'path': path},
      );
      return result ?? 'error:unknown';
    } catch (e) {
      return 'error:$e';
    }
  }

  /// Opens the APK download or GitHub Release page in Android's browser/downloader.
  /// Returns true if launched, or copies the URL to clipboard as a fallback.
  static Future<bool> openUpdateDownload(String? url) async {
    final target = (url != null && url.trim().isNotEmpty)
        ? url.trim()
        : AppConstants.githubReleasesPageUrl;
    try {
      final launched = await _launcherChannel.invokeMethod<bool>(
        'openUrl',
        {'url': target},
      );
      if (launched == true) return true;
    } catch (_) {
      // Fall through to clipboard fallback on non-Android/test environments.
    }
    await Clipboard.setData(ClipboardData(text: target));
    return false;
  }

  /// Parses either GitHub Releases API JSON (`tag_name`, `assets`, `body`, `html_url`)
  /// or a custom manifest (`latestVersion`, `notes`, `downloadUrl`).
  static ParsedReleaseInfo? parseReleasePayload(Map<String, dynamic> json) {
    // GitHub Releases API format
    if (json.containsKey('tag_name')) {
      if (json['draft'] == true || json['prerelease'] == true) {
        return null;
      }
      final rawTag = (json['tag_name'] as String?)?.trim() ?? '';
      final normalizedVersion = rawTag.replaceFirst(RegExp(r'^[vV]'), '').trim();
      if (normalizedVersion.isEmpty) return null;

      String? apkDownloadUrl;
      final assets = json['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is! Map) continue;
          final name = (asset['name'] as String?)?.toLowerCase() ?? '';
          final dl = asset['browser_download_url'] as String?;
          if (dl == null || !name.endsWith('.apk')) continue;
          if (name.contains('arm64') || name.contains('v8a')) {
            apkDownloadUrl = dl;
            break;
          }
          apkDownloadUrl ??= dl;
        }
      }

      final htmlUrl = json['html_url'] as String?;
      final notes = (json['body'] as String?)?.trim();
      return ParsedReleaseInfo(
        version: normalizedVersion,
        notes: (notes == null || notes.isEmpty) ? null : notes,
        downloadUrl: apkDownloadUrl ?? htmlUrl ?? AppConstants.githubReleasesPageUrl,
      );
    }

    // Custom manifest format
    final latest = (json['latestVersion'] as String?)
        ?.replaceFirst(RegExp(r'^[vV]'), '')
        .trim();
    if (latest == null || latest.isEmpty) return null;
    return ParsedReleaseInfo(
      version: latest,
      notes: json['notes'] as String?,
      downloadUrl: json['downloadUrl'] as String?,
    );
  }

  /// Clears stale update prompts once the installed app version catches up.
  Future<void> clearIfCurrentVersionSatisfies({
    String currentVersion = AppConstants.appVersion,
  }) async {
    final available = _prefs.getString(AppConstants.prefUpdateAvailableVersion);
    if (available == null) return;
    if (!isNewerVersion(available, currentVersion)) {
      await clearUpdateNotice();
    }
  }

  /// Evaluates current update state from cached SharedPreferences.
  AppUpdateState evaluateState({
    String currentVersion = AppConstants.appVersion,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final available = _prefs.getString(AppConstants.prefUpdateAvailableVersion);
    if (available == null || !isNewerVersion(available, currentVersion)) {
      return AppUpdateState(
        status: UpdateEnforcementStatus.none,
        currentVersion: currentVersion,
      );
    }

    final firstSeenIso = _prefs.getString(AppConstants.prefUpdateFirstSeenAt);
    final firstSeen = firstSeenIso != null
        ? DateTime.tryParse(firstSeenIso) ?? reference
        : reference;

    final elapsedDays = reference.difference(firstSeen).inDays;
    final remaining = (AppConstants.updateGraceDays - elapsedDays).clamp(
      0,
      AppConstants.updateGraceDays,
    );

    final notes = _prefs.getString(AppConstants.prefUpdateNotes);
    final url = _prefs.getString(AppConstants.prefUpdateUrl);

    if (elapsedDays >= AppConstants.updateGraceDays) {
      return AppUpdateState(
        status: UpdateEnforcementStatus.mandatoryBlocked,
        currentVersion: currentVersion,
        availableVersion: available,
        releaseNotes: notes,
        downloadUrl: url,
        firstSeenAt: firstSeen,
        daysRemaining: 0,
      );
    }

    final snoozedUntilIso = _prefs.getString(AppConstants.prefUpdateSnoozedUntil);
    if (snoozedUntilIso != null) {
      final snoozedUntil = DateTime.tryParse(snoozedUntilIso);
      if (snoozedUntil != null && reference.isBefore(snoozedUntil)) {
        return AppUpdateState(
          status: UpdateEnforcementStatus.snoozed,
          currentVersion: currentVersion,
          availableVersion: available,
          releaseNotes: notes,
          downloadUrl: url,
          firstSeenAt: firstSeen,
          daysRemaining: remaining,
        );
      }
    }

    return AppUpdateState(
      status: UpdateEnforcementStatus.optionalNotice,
      currentVersion: currentVersion,
      availableVersion: available,
      releaseNotes: notes,
      downloadUrl: url,
      firstSeenAt: firstSeen,
      daysRemaining: remaining,
    );
  }

  /// Records an available update version without resetting its first-seen clock.
  Future<AppUpdateState> recordAvailableUpdate({
    required String availableVersion,
    String? releaseNotes,
    String? downloadUrl,
    String currentVersion = AppConstants.appVersion,
    DateTime? now,
  }) async {
    if (!isNewerVersion(availableVersion, currentVersion)) {
      await clearUpdateNotice();
      return evaluateState(currentVersion: currentVersion, now: now);
    }

    final reference = now ?? DateTime.now();
    final previousVersion = _prefs.getString(
      AppConstants.prefUpdateAvailableVersion,
    );

    await _prefs.setString(
      AppConstants.prefUpdateAvailableVersion,
      availableVersion,
    );
    if (releaseNotes != null) {
      await _prefs.setString(AppConstants.prefUpdateNotes, releaseNotes);
    }
    if (downloadUrl != null) {
      await _prefs.setString(AppConstants.prefUpdateUrl, downloadUrl);
    }

    if (previousVersion != availableVersion ||
        _prefs.getString(AppConstants.prefUpdateFirstSeenAt) == null) {
      await _prefs.setString(
        AppConstants.prefUpdateFirstSeenAt,
        reference.toIso8601String(),
      );
      await _prefs.remove(AppConstants.prefUpdateSnoozedUntil);
    }

    return evaluateState(currentVersion: currentVersion, now: reference);
  }

  /// Snoozes the update notice until tomorrow (daily skip during the 30-day window).
  /// After 30 days from first detection, [evaluateState] ignores snoozes and enforces update.
  Future<AppUpdateState> snoozeForToday({
    String currentVersion = AppConstants.appVersion,
    DateTime? now,
  }) async {
    final reference = now ?? DateTime.now();
    final firstSeenIso = _prefs.getString(AppConstants.prefUpdateFirstSeenAt);
    final firstSeen = firstSeenIso != null
        ? DateTime.tryParse(firstSeenIso) ?? reference
        : reference;

    final hardDeadline = firstSeen.add(
      const Duration(days: AppConstants.updateGraceDays),
    );
    final nextDayMidnight = DateTime(
      reference.year,
      reference.month,
      reference.day + 1,
    );
    final clamped = nextDayMidnight.isAfter(hardDeadline)
        ? hardDeadline
        : nextDayMidnight;

    await _prefs.setString(
      AppConstants.prefUpdateSnoozedUntil,
      clamped.toIso8601String(),
    );

    return evaluateState(currentVersion: currentVersion, now: reference);
  }

  /// Legacy alias kept for compatibility; delegates to daily snooze within 30 days.
  Future<AppUpdateState> snoozeForOneMonth({
    String currentVersion = AppConstants.appVersion,
    DateTime? now,
  }) =>
      snoozeForToday(currentVersion: currentVersion, now: now);

  Future<void> clearUpdateNotice() async {
    await _prefs.remove(AppConstants.prefUpdateAvailableVersion);
    await _prefs.remove(AppConstants.prefUpdateFirstSeenAt);
    await _prefs.remove(AppConstants.prefUpdateSnoozedUntil);
    await _prefs.remove(AppConstants.prefUpdateNotes);
    await _prefs.remove(AppConstants.prefUpdateUrl);
  }

  /// Checks GitHub Releases API (`thorfin09/cashbook`); fails silently when offline.
  Future<AppUpdateState> checkForUpdates({
    String? manifestUrl,
    DateTime? now,
  }) async {
    await clearIfCurrentVersionSatisfies();
    final url = (manifestUrl ?? AppConstants.updateManifestUrl).trim();
    if (url.isEmpty) {
      return evaluateState(now: now);
    }

    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set(
        'User-Agent',
        '${AppConstants.appName}/${AppConstants.appVersion}',
      );
      final res = await req.close().timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final release = parseReleasePayload(decoded);
          if (release != null) {
            return recordAvailableUpdate(
              availableVersion: release.version,
              releaseNotes: release.notes,
              downloadUrl: release.downloadUrl,
              now: now,
            );
          }
        }
      }
    } catch (_) {
      // Offline or rate-limited: preserve cached state without blocking the app.
    } finally {
      client?.close(force: true);
    }

    return evaluateState(now: now);
  }

  /// Compares semantic versions like `2.1.0` > `2.0.0`.
  static bool isNewerVersion(String candidate, String current) {
    final a = _parseParts(candidate);
    final b = _parseParts(current);
    final len = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av > bv) return true;
      if (av < bv) return false;
    }
    return false;
  }

  static List<int> _parseParts(String version) {
    final clean = version.split('+').first.split('-').first.trim();
    return clean
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList(growable: false);
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService(ref.watch(sharedPreferencesProvider));
});

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  DateTime? _lastNetworkCheck;

  @override
  AppUpdateState build() {
    final service = ref.watch(appUpdateServiceProvider);
    return service.evaluateState();
  }

  Future<void> refresh({DateTime? now}) async {
    _lastNetworkCheck = now ?? DateTime.now();
    final service = ref.read(appUpdateServiceProvider);
    state = await service.checkForUpdates(now: now);
  }

  Future<void> checkIfStale({
    Duration maxAge = const Duration(minutes: 2),
    DateTime? now,
  }) async {
    final reference = now ?? DateTime.now();
    if (_lastNetworkCheck != null &&
        reference.difference(_lastNetworkCheck!) < maxAge) {
      state = ref.read(appUpdateServiceProvider).evaluateState(now: reference);
      return;
    }
    await refresh(now: reference);
  }

  Future<void> snoozeToday() async {
    final service = ref.read(appUpdateServiceProvider);
    state = await service.snoozeForToday();
  }

  Future<void> snoozeOneMonth() => snoozeToday();
}

final appUpdateStateProvider =
    NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);

class PrivacyPolicyNotifier extends Notifier<bool> {
  static const String _policyVersion = '2.0';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getString(AppConstants.prefPrivacyAcceptedVersion) ==
        _policyVersion;
  }

  Future<void> accept() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(
      AppConstants.prefPrivacyAcceptedVersion,
      _policyVersion,
    );
    await prefs.setString(
      AppConstants.prefPrivacyAcceptedAt,
      DateTime.now().toIso8601String(),
    );
    state = true;
  }
}

final privacyAcceptedProvider =
    NotifierProvider<PrivacyPolicyNotifier, bool>(PrivacyPolicyNotifier.new);
