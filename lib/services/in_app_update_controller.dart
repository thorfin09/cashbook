import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import 'app_update_service.dart';

enum InAppDownloadStage {
  idle,
  downloading,
  readyToInstall,
  permissionRequired,
  failed,
}

class InAppUpdateDownloadState {
  const InAppUpdateDownloadState({
    this.stage = InAppDownloadStage.idle,
    this.targetVersion,
    this.downloadUrl,
    this.receivedBytes = 0,
    this.totalBytes = -1,
    this.isHidden = false,
    this.localApkPath,
    this.errorMessage,
  });

  final InAppDownloadStage stage;
  final String? targetVersion;
  final String? downloadUrl;
  final int receivedBytes;
  final int totalBytes;
  final bool isHidden;
  final String? localApkPath;
  final String? errorMessage;

  bool get isDownloading => stage == InAppDownloadStage.downloading;
  bool get isActive => stage != InAppDownloadStage.idle;

  double? get progress {
    if (totalBytes <= 0) return null;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int? get percent {
    final p = progress;
    if (p == null) return null;
    return (p * 100).round().clamp(0, 100);
  }

  String get formattedSizeProgress {
    final recMb = (receivedBytes / (1024 * 1024)).toStringAsFixed(1);
    if (totalBytes <= 0) return '$recMb MB downloaded';
    final totMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
    return '$recMb MB / $totMb MB';
  }

  InAppUpdateDownloadState copyWith({
    InAppDownloadStage? stage,
    String? targetVersion,
    String? downloadUrl,
    int? receivedBytes,
    int? totalBytes,
    bool? isHidden,
    String? localApkPath,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InAppUpdateDownloadState(
      stage: stage ?? this.stage,
      targetVersion: targetVersion ?? this.targetVersion,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      isHidden: isHidden ?? this.isHidden,
      localApkPath: localApkPath ?? this.localApkPath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class InAppUpdateController extends Notifier<InAppUpdateDownloadState> {
  HttpClient? _activeClient;
  int _sessionId = 0;

  @override
  InAppUpdateDownloadState build() {
    ref.onDispose(() {
      _activeClient?.close(force: true);
    });
    return const InAppUpdateDownloadState();
  }

  void hideProgressModal() {
    if (!state.isActive) return;
    state = state.copyWith(isHidden: true);
  }

  void showProgressModal() {
    if (!state.isActive) return;
    state = state.copyWith(isHidden: false);
  }

  void dismissIfIdleOrFinished() {
    if (state.isDownloading) {
      hideProgressModal();
    } else {
      state = const InAppUpdateDownloadState();
    }
  }

  Future<void> cancelDownload() async {
    _sessionId++;
    _activeClient?.close(force: true);
    _activeClient = null;
    final partial = state.localApkPath;
    if (partial != null) {
      try {
        final f = File('$partial.part');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    state = const InAppUpdateDownloadState();
  }

  Future<void> startDownload(
    AppUpdateState updateState, {
    bool hidden = false,
  }) async {
    final targetVersion = updateState.availableVersion ?? 'latest';
    final url = (updateState.downloadUrl ?? '').trim();

    // If URL is already downloading this exact version, just unhide it.
    if (state.isDownloading && state.targetVersion == targetVersion) {
      state = state.copyWith(isHidden: hidden);
      return;
    }

    if (url.isEmpty || !url.toLowerCase().contains('.apk')) {
      // Fallback to browser when no direct .apk release asset exists.
      await AppUpdateService.openUpdateDownload(
        url.isEmpty ? AppConstants.githubReleasesPageUrl : url,
      );
      return;
    }

    _activeClient?.close(force: true);
    final session = ++_sessionId;

    state = InAppUpdateDownloadState(
      stage: InAppDownloadStage.downloading,
      targetVersion: targetVersion,
      downloadUrl: url,
      receivedBytes: 0,
      totalBytes: -1,
      isHidden: hidden,
    );

    IOSink? sink;
    File? partFile;
    try {
      final cacheDirPath = await AppUpdateService.getUpdatesCacheDir();
      final baseDir = cacheDirPath != null
          ? Directory(cacheDirPath)
          : Directory('${Directory.systemTemp.path}/cashflow_updates');
      if (!await baseDir.exists()) {
        await baseDir.create(recursive: true);
      }

      final safeVersion = targetVersion.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
      final finalPath = '${baseDir.path}/cashflow-$safeVersion.apk';
      final finalFile = File(finalPath);

      // Re-use completed APK if already downloaded in cache and non-empty.
      if (await finalFile.exists() && await finalFile.length() > 1024 * 1024) {
        if (session != _sessionId) return;
        state = state.copyWith(
          stage: InAppDownloadStage.readyToInstall,
          localApkPath: finalPath,
          receivedBytes: await finalFile.length(),
          totalBytes: await finalFile.length(),
        );
        await triggerInstall();
        return;
      }

      partFile = File('$finalPath.part');
      if (await partFile.exists()) {
        await partFile.delete();
      }
      sink = partFile.openWrite();

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      _activeClient = client;

      final req = await client.getUrl(Uri.parse(url));
      req.followRedirects = true;
      req.maxRedirects = 8;
      req.headers.set('User-Agent', '${AppConstants.appName}/${AppConstants.appVersion}');

      final res = await req.close().timeout(const Duration(seconds: 25));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Server returned HTTP ${res.statusCode}');
      }

      final total = res.contentLength;
      var received = 0;
      var lastEmit = DateTime.now();

      await for (final chunk in res) {
        if (session != _sessionId) {
          await sink.close();
          if (await partFile.exists()) await partFile.delete();
          return;
        }
        sink.add(chunk);
        received += chunk.length;

        final now = DateTime.now();
        if (now.difference(lastEmit).inMilliseconds >= 100) {
          lastEmit = now;
          state = state.copyWith(
            receivedBytes: received,
            totalBytes: total,
            localApkPath: finalPath,
          );
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (session != _sessionId) return;
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(finalPath);

      state = state.copyWith(
        stage: InAppDownloadStage.readyToInstall,
        receivedBytes: received,
        totalBytes: total > 0 ? total : received,
        localApkPath: finalPath,
      );

      await triggerInstall();
    } catch (e) {
      try {
        await sink?.close();
        if (partFile != null && await partFile.exists()) {
          await partFile.delete();
        }
      } catch (_) {}

      if (session != _sessionId) return;
      state = state.copyWith(
        stage: InAppDownloadStage.failed,
        isHidden: false,
        errorMessage: 'Download failed: $e',
      );
    } finally {
      if (identical(_activeClient, _activeClient)) {
        _activeClient?.close(force: true);
        _activeClient = null;
      }
    }
  }

  Future<void> triggerInstall() async {
    final path = state.localApkPath;
    if (path == null) return;
    final outcome = await AppUpdateService.installDownloadedApk(path);
    if (outcome == 'permission_required') {
      state = state.copyWith(
        stage: InAppDownloadStage.permissionRequired,
        isHidden: false,
      );
    } else if (outcome.startsWith('error:')) {
      state = state.copyWith(
        stage: InAppDownloadStage.failed,
        isHidden: false,
        errorMessage: outcome.substring(6),
      );
    } else {
      state = state.copyWith(
        stage: InAppDownloadStage.readyToInstall,
        clearError: true,
      );
    }
  }
}

final inAppUpdateProvider =
    NotifierProvider<InAppUpdateController, InAppUpdateDownloadState>(
  InAppUpdateController.new,
);
