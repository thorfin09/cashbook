import '../core/constants/app_constants.dart';
import '../core/constants/currency_config.dart';

/// Persisted user settings & ledger profile.
class UserPreferencesModel {
  const UserPreferencesModel({
    required this.themePreference,
    required this.currencyCode,
    required this.accountName,
    required this.openingBalanceMinorUnits,
    this.activeAccountId = AppConstants.defaultAccountId,
    required this.updatedAt,
  });

  final AppThemePreference themePreference;
  final String currencyCode;
  final String accountName;
  final int openingBalanceMinorUnits;
  final String activeAccountId;
  final DateTime updatedAt;

  CurrencyConfig get currency => CurrencyConfig.fromCode(currencyCode);

  UserPreferencesModel copyWith({
    AppThemePreference? themePreference,
    String? currencyCode,
    String? accountName,
    int? openingBalanceMinorUnits,
    String? activeAccountId,
    DateTime? updatedAt,
  }) {
    return UserPreferencesModel(
      themePreference: themePreference ?? this.themePreference,
      currencyCode: currencyCode ?? this.currencyCode,
      accountName: accountName ?? this.accountName,
      openingBalanceMinorUnits:
          openingBalanceMinorUnits ?? this.openingBalanceMinorUnits,
      activeAccountId: activeAccountId ?? this.activeAccountId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'themePreference': themePreference.dbValue,
        'currencyCode': currencyCode,
        'accountName': accountName,
        'openingBalanceMinorUnits': openingBalanceMinorUnits,
        'activeAccountId': activeAccountId,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory UserPreferencesModel.fromJson(Map<String, dynamic> json) {
    return UserPreferencesModel(
      themePreference: AppThemePreference.fromDb(
        json['themePreference'] as String?,
      ),
      currencyCode:
          (json['currencyCode'] as String?) ?? AppConstants.defaultCurrencyCode,
      accountName:
          (json['accountName'] as String?) ?? AppConstants.defaultAccountName,
      openingBalanceMinorUnits:
          (json['openingBalanceMinorUnits'] as num?)?.toInt() ?? 0,
      activeAccountId:
          (json['activeAccountId'] as String?) ?? AppConstants.defaultAccountId,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  static UserPreferencesModel defaults() => UserPreferencesModel(
        themePreference: AppThemePreference.system,
        currencyCode: AppConstants.defaultCurrencyCode,
        accountName: AppConstants.defaultAccountName,
        openingBalanceMinorUnits: 0,
        activeAccountId: AppConstants.defaultAccountId,
        updatedAt: DateTime.now(),
      );
}
