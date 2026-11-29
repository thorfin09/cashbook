import '../core/constants/app_constants.dart';
import '../core/constants/currency_config.dart';

/// Immutable domain model representing a cashbook ledger account.
class CashAccount {
  const CashAccount({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.openingBalanceMinorUnits,
    required this.colorValue,
    required this.iconKey,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String currencyCode;
  final int openingBalanceMinorUnits;
  final int colorValue;
  final String iconKey;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  CurrencyConfig get currency => CurrencyConfig.fromCode(currencyCode);

  CashAccount copyWith({
    String? id,
    String? name,
    String? currencyCode,
    int? openingBalanceMinorUnits,
    int? colorValue,
    String? iconKey,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CashAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      openingBalanceMinorUnits:
          openingBalanceMinorUnits ?? this.openingBalanceMinorUnits,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'currencyCode': currencyCode,
        'openingBalanceMinorUnits': openingBalanceMinorUnits,
        'colorValue': colorValue,
        'iconKey': iconKey,
        'isDefault': isDefault,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory CashAccount.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return CashAccount(
      id: (json['id'] as String?) ?? AppConstants.defaultAccountId,
      name: (json['name'] as String?) ?? AppConstants.defaultAccountName,
      currencyCode:
          (json['currencyCode'] as String?) ?? AppConstants.defaultCurrencyCode,
      openingBalanceMinorUnits:
          (json['openingBalanceMinorUnits'] as num?)?.toInt() ?? 0,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF2563EB,
      iconKey: (json['iconKey'] as String?) ?? 'wallet',
      isDefault: (json['isDefault'] as bool?) ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : now,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : now,
    );
  }
}
