import '../core/constants/app_constants.dart';

/// Immutable domain model representing a transaction category.
class CashCategory {
  const CashCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    required this.isDefault,
    required this.sortOrder,
    required this.createdAt,
  });

  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorValue;
  final bool isDefault;
  final int sortOrder;
  final DateTime createdAt;

  CashCategory copyWith({
    String? id,
    String? name,
    TransactionType? type,
    String? iconKey,
    int? colorValue,
    bool? isDefault,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return CashCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.dbValue,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isDefault': isDefault,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CashCategory.fromJson(Map<String, dynamic> json) {
    return CashCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      type: TransactionType.fromDb(json['type'] as String),
      iconKey: json['iconKey'] as String,
      colorValue: (json['colorValue'] as num).toInt(),
      isDefault: (json['isDefault'] as bool?) ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
