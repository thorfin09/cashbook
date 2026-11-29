import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../database/app_database.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/user_preferences_model.dart';

class BackupDataPayload {
  const BackupDataPayload({
    required this.version,
    required this.exportedAt,
    required this.preferences,
    required this.categories,
    required this.transactions,
    this.accounts = const [],
  });

  final int version;
  final DateTime exportedAt;
  final UserPreferencesModel preferences;
  final List<CashCategory> categories;
  final List<CashTransaction> transactions;
  final List<CashAccount> accounts;

  Map<String, dynamic> toJson() => {
        'app': AppConstants.appName,
        'version': version,
        'exportedAt': exportedAt.toIso8601String(),
        'preferences': preferences.toJson(),
        'accounts': accounts.map((a) => a.toJson()).toList(),
        'categories': categories.map((c) => c.toJson()).toList(),
        'transactions': transactions.map((t) => t.toJson()).toList(),
      };

  factory BackupDataPayload.fromJson(Map<String, dynamic> json) {
    if (json['app'] != AppConstants.appName ||
        json['categories'] is! List ||
        json['transactions'] is! List ||
        json['preferences'] is! Map) {
      throw const AppException('Invalid CashFlow backup file format.');
    }

    final categoriesList = (json['categories'] as List)
        .map((e) => CashCategory.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final transactionsList = (json['transactions'] as List)
        .map(
          (e) => CashTransaction.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final prefs = UserPreferencesModel.fromJson(
      Map<String, dynamic>.from(json['preferences'] as Map),
    );
    final rawAccounts = json['accounts'];
    final accountsList = rawAccounts is List
        ? rawAccounts
            .map(
              (e) => CashAccount.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList()
        : <CashAccount>[
            CashAccount(
              id: AppConstants.defaultAccountId,
              name: prefs.accountName,
              currencyCode: prefs.currencyCode,
              openingBalanceMinorUnits: prefs.openingBalanceMinorUnits,
              colorValue: 0xFF2563EB,
              iconKey: 'wallet',
              isDefault: true,
              createdAt: prefs.updatedAt,
              updatedAt: prefs.updatedAt,
            ),
          ];

    return BackupDataPayload(
      version: (json['version'] as num?)?.toInt() ?? 1,
      exportedAt: DateTime.parse(json['exportedAt'] as String),
      preferences: prefs,
      categories: categoriesList,
      transactions: transactionsList,
      accounts: accountsList,
    );
  }
}

class BackupSaveResult {
  const BackupSaveResult({
    required this.localFile,
    this.downloadsLocation,
  });

  final File localFile;
  final String? downloadsLocation;
}

class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const MethodChannel _storageChannel = MethodChannel(
    'com.cashflow.app/storage',
  );

  Future<String> buildBackupJson({
    required UserPreferencesModel preferences,
    required List<CashCategory> categories,
    required List<CashTransaction> transactions,
    List<CashAccount> accounts = const [],
  }) async {
    final payload = BackupDataPayload(
      version: AppConstants.backupFormatVersion,
      exportedAt: DateTime.now(),
      preferences: preferences,
      categories: categories,
      transactions: transactions,
      accounts: accounts,
    );
    return const JsonEncoder.withIndent('  ').convert(payload.toJson());
  }

  Future<BackupSaveResult> writeBackupToDeviceAndDownloads({
    required UserPreferencesModel preferences,
    required List<CashCategory> categories,
    required List<CashTransaction> transactions,
    List<CashAccount> accounts = const [],
  }) async {
    final jsonString = await buildBackupJson(
      preferences: preferences,
      categories: categories,
      transactions: transactions,
      accounts: accounts,
    );
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'cashflow_backup_$timestamp.json';

    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final localFile = await File(
      p.join(backupDir.path, fileName),
    ).writeAsString(jsonString);

    String? downloadsLocation;
    try {
      downloadsLocation = await _storageChannel.invokeMethod<String>(
        'saveToDownloadsCashFlow',
        {
          'fileName': fileName,
          'content': jsonString,
          'mimeType': 'application/json',
        },
      );
    } catch (_) {
      // Fallback: also attempt direct Downloads/CashFlow folder on desktop/legacy Android.
      try {
        final extDir = await getDownloadsDirectory();
        if (extDir != null) {
          final cfDir = Directory(p.join(extDir.path, 'CashFlow'));
          if (!await cfDir.exists()) {
            await cfDir.create(recursive: true);
          }
          final copy = await File(
            p.join(cfDir.path, fileName),
          ).writeAsString(jsonString);
          downloadsLocation = copy.path;
        }
      } catch (_) {}
    }

    return BackupSaveResult(
      localFile: localFile,
      downloadsLocation: downloadsLocation,
    );
  }

  Future<File> writeLocalBackupFile({
    required UserPreferencesModel preferences,
    required List<CashCategory> categories,
    required List<CashTransaction> transactions,
    List<CashAccount> accounts = const [],
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(
      p.join(backupDir.path, 'cashflow_backup_$timestamp.json'),
    );
    final jsonString = await buildBackupJson(
      preferences: preferences,
      categories: categories,
      transactions: transactions,
      accounts: accounts,
    );
    return file.writeAsString(jsonString);
  }

  Future<List<File>> listLocalBackups() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) return [];
    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<BackupDataPayload> parseAndValidateBackup(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const AppException('Backup file is corrupted or unreadable.');
      }
      final payload = BackupDataPayload.fromJson(decoded);
      if (payload.categories.isEmpty) {
        throw const AppException('Backup contains no categories.');
      }
      return payload;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('Could not read backup file: $e', e);
    }
  }

  Future<UserPreferencesModel> restoreFromJsonString(String rawJson) async {
    final payload = await parseAndValidateBackup(rawJson);

    final categoryRows = payload.categories
        .map(
          (c) => CategoriesCompanion.insert(
            id: c.id,
            name: c.name,
            type: c.type.dbValue,
            iconKey: c.iconKey,
            colorValue: c.colorValue,
            isDefault: Value(c.isDefault),
            sortOrder: Value(c.sortOrder),
            createdAt: c.createdAt,
          ),
        )
        .toList();

    final accountRows = payload.accounts
        .map(
          (a) => AccountsCompanion.insert(
            id: a.id,
            name: a.name,
            currencyCode: Value(a.currencyCode),
            openingBalanceMinorUnits: Value(a.openingBalanceMinorUnits),
            colorValue: Value(a.colorValue),
            iconKey: Value(a.iconKey),
            isDefault: Value(a.isDefault),
            createdAt: a.createdAt,
            updatedAt: a.updatedAt,
          ),
        )
        .toList();

    final validAccountIds = payload.accounts.map((a) => a.id).toSet();
    final fallbackAccountId = payload.accounts.isNotEmpty
        ? payload.accounts.first.id
        : AppConstants.defaultAccountId;

    final validCategoryIds = payload.categories.map((c) => c.id).toSet();
    final transactionRows = payload.transactions.map((t) {
      final safeCategoryId = validCategoryIds.contains(t.categoryId)
          ? t.categoryId
          : payload.categories.firstWhere((c) => c.type == t.type).id;
      final safeAccountId = validAccountIds.contains(t.accountId)
          ? t.accountId
          : fallbackAccountId;
      return TransactionsCompanion.insert(
        id: t.id,
        accountId: Value(safeAccountId),
        amountMinorUnits: t.amountMinorUnits,
        type: t.type.dbValue,
        description: Value(t.description),
        categoryId: safeCategoryId,
        occurredAt: t.dateTime,
        paymentMethod: t.paymentMethod.label,
        notes: Value(t.notes),
        createdAt: t.createdAt,
        updatedAt: t.updatedAt,
      );
    }).toList();

    final safeActiveAccId =
        validAccountIds.contains(payload.preferences.activeAccountId)
            ? payload.preferences.activeAccountId
            : fallbackAccountId;

    final prefRow = UserPreferencesCompanion.insert(
      id: const Value(1),
      themePreference: Value(payload.preferences.themePreference.dbValue),
      currencyCode: Value(payload.preferences.currencyCode),
      accountName: Value(payload.preferences.accountName),
      openingBalanceMinorUnits: Value(
        payload.preferences.openingBalanceMinorUnits,
      ),
      activeAccountId: Value(safeActiveAccId),
      updatedAt: DateTime.now(),
    );

    await _db.restoreBackupData(
      categoryRows: categoryRows,
      transactionRows: transactionRows,
      preferenceRow: prefRow,
      accountRows: accountRows,
    );

    return payload.preferences.copyWith(activeAccountId: safeActiveAccId);
  }
}
