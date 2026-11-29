import '../core/constants/app_constants.dart';

/// Immutable domain model representing a single cashbook entry.
class CashTransaction {
  const CashTransaction({
    required this.id,
    this.accountId = AppConstants.defaultAccountId,
    required this.amountMinorUnits,
    required this.type,
    required this.description,
    required this.categoryId,
    required this.dateTime,
    required this.paymentMethod,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String accountId;
  final int amountMinorUnits;
  final TransactionType type;
  final String description;
  final String categoryId;
  final DateTime dateTime;
  final PaymentMethod paymentMethod;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCashIn => type == TransactionType.cashIn;
  bool get isCashOut => type == TransactionType.cashOut;

  CashTransaction copyWith({
    String? id,
    String? accountId,
    int? amountMinorUnits,
    TransactionType? type,
    String? description,
    String? categoryId,
    DateTime? dateTime,
    PaymentMethod? paymentMethod,
    String? Function()? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CashTransaction(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amountMinorUnits: amountMinorUnits ?? this.amountMinorUnits,
      type: type ?? this.type,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      dateTime: dateTime ?? this.dateTime,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes != null ? notes() : this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'amountMinorUnits': amountMinorUnits,
        'type': type.dbValue,
        'description': description,
        'categoryId': categoryId,
        'dateTime': dateTime.toIso8601String(),
        'paymentMethod': paymentMethod.label,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory CashTransaction.fromJson(Map<String, dynamic> json) {
    return CashTransaction(
      id: json['id'] as String,
      accountId:
          (json['accountId'] as String?) ?? AppConstants.defaultAccountId,
      amountMinorUnits: (json['amountMinorUnits'] as num).toInt(),
      type: TransactionType.fromDb(json['type'] as String),
      description: (json['description'] as String?) ?? '',
      categoryId: json['categoryId'] as String,
      dateTime: DateTime.parse(json['dateTime'] as String),
      paymentMethod: PaymentMethod.fromDb(json['paymentMethod'] as String),
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
