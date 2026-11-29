/// Application-wide constants for CashFlow.
class AppConstants {
  AppConstants._();

  static const String appName = 'CashFlow';
  static const String appTagline = 'Simple, reliable digital cashbook';
  static const String appVersion = '3.0.0';
  static const int appBuildNumber = 4;
  static const String defaultAccountId = 'acc_default';
  static const String defaultAccountName = 'Personal Cashbook';
  static const String defaultCurrencyCode = 'INR';
  static const int databaseSchemaVersion = 2;
  static const String databaseFileName = 'cashflow.sqlite';
  static const String backupFileExtension = 'json';
  static const int backupFormatVersion = 2;
  static const int recentTransactionsLimit = 8;

  // SharedPreferences keys for instant startup hydration
  static const String prefThemeMode = 'cf_theme_mode';
  static const String prefCurrencyCode = 'cf_currency_code';
  static const String prefAccountName = 'cf_account_name';
  static const String prefActiveAccountId = 'cf_active_account_id';
  static const String prefTripCalculatorJson = 'cf_trip_calculator_plans';

  // Privacy Policy & App Update Gate preferences
  static const String prefPrivacyAcceptedVersion = 'cf_privacy_accepted_version';
  static const String prefPrivacyAcceptedAt = 'cf_privacy_accepted_at';
  static const String prefUpdateAvailableVersion = 'cf_update_available_version';
  static const String prefUpdateFirstSeenAt = 'cf_update_first_seen_at';
  static const String prefUpdateSnoozedUntil = 'cf_update_snoozed_until';
  static const String prefUpdateNotes = 'cf_update_notes';
  static const String prefUpdateUrl = 'cf_update_url';

  static const int updateGraceDays = 30;
  static const String githubRepoOwner = 'thorfin09';
  static const String githubRepoName = 'cashbook';
  static const String githubReleasesApiUrl =
      'https://api.github.com/repos/$githubRepoOwner/$githubRepoName/releases/latest';
  static const String githubReleasesPageUrl =
      'https://github.com/$githubRepoOwner/$githubRepoName/releases/latest';
  static const String updateManifestUrl = githubReleasesApiUrl;
}

enum TransactionType {
  cashIn('IN', 'Cash In'),
  cashOut('OUT', 'Cash Out');

  const TransactionType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static TransactionType fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => TransactionType.cashOut,
    );
  }
}

enum PaymentMethod {
  cash('Cash'),
  upi('UPI'),
  bankTransfer('Bank Transfer'),
  other('Other');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromDb(String value) {
    return values.firstWhere(
      (e) => e.label.toLowerCase() == value.toLowerCase() || e.name == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

enum AppThemePreference {
  system('system', 'System Default'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const AppThemePreference(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static AppThemePreference fromDb(String? value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => AppThemePreference.system,
    );
  }
}
