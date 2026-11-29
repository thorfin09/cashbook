import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_constants.dart';

/// Seeded category definition used on initial database creation and data reset.
class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorValue;
  final int sortOrder;
}

class CategoryIconRegistry {
  CategoryIconRegistry._();

  static const Map<String, IconData> icons = {
    'wallet': LucideIcons.wallet,
    'briefcase': LucideIcons.briefcase,
    'laptop': LucideIcons.laptop,
    'percent': LucideIcons.percent,
    'gift': LucideIcons.gift,
    'coins': LucideIcons.coins,
    'utensils': LucideIcons.utensils,
    'shopping_bag': LucideIcons.shoppingBag,
    'car': LucideIcons.car,
    'receipt': LucideIcons.receipt,
    'house': LucideIcons.house,
    'film': LucideIcons.film,
    'heart_pulse': LucideIcons.heartPulse,
    'graduation_cap': LucideIcons.graduationCap,
    'tag': LucideIcons.tag,
    'coffee': LucideIcons.coffee,
    'fuel': LucideIcons.fuel,
    'wifi': LucideIcons.wifi,
    'plane': LucideIcons.plane,
    'wrench': LucideIcons.wrench,
    'smartphone': LucideIcons.smartphone,
    'book_open': LucideIcons.bookOpen,
    'piggy_bank': LucideIcons.piggyBank,
    'sparkles': LucideIcons.sparkles,
  };

  static const List<int> paletteColors = [
    0xFF10B981, // Emerald
    0xFF0EA5E9, // Sky
    0xFF6366F1, // Indigo
    0xFF8B5CF6, // Violet
    0xFFEC4899, // Pink
    0xFFF59E0B, // Amber
    0xFFF97316, // Orange
    0xFFEF4444, // Red
    0xFF14B8A6, // Teal
    0xFF64748B, // Slate
  ];

  static IconData resolve(String key) {
    return icons[key] ?? LucideIcons.tag;
  }
}

class DefaultCategories {
  DefaultCategories._();

  static const String fallbackInId = 'cat_in_other';
  static const String fallbackOutId = 'cat_out_other';

  static const List<DefaultCategorySeed> all = [
    // Cash In
    DefaultCategorySeed(
      id: 'cat_in_salary',
      name: 'Salary',
      type: TransactionType.cashIn,
      iconKey: 'wallet',
      colorValue: 0xFF10B981,
      sortOrder: 0,
    ),
    DefaultCategorySeed(
      id: 'cat_in_business',
      name: 'Business Income',
      type: TransactionType.cashIn,
      iconKey: 'briefcase',
      colorValue: 0xFF0EA5E9,
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: 'cat_in_freelance',
      name: 'Freelancing',
      type: TransactionType.cashIn,
      iconKey: 'laptop',
      colorValue: 0xFF6366F1,
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: 'cat_in_interest',
      name: 'Interest',
      type: TransactionType.cashIn,
      iconKey: 'percent',
      colorValue: 0xFF14B8A6,
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: 'cat_in_gift',
      name: 'Gift',
      type: TransactionType.cashIn,
      iconKey: 'gift',
      colorValue: 0xFFEC4899,
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: fallbackInId,
      name: 'Other Income',
      type: TransactionType.cashIn,
      iconKey: 'coins',
      colorValue: 0xFF64748B,
      sortOrder: 5,
    ),

    // Cash Out
    DefaultCategorySeed(
      id: 'cat_out_food',
      name: 'Food',
      type: TransactionType.cashOut,
      iconKey: 'utensils',
      colorValue: 0xFFF97316,
      sortOrder: 0,
    ),
    DefaultCategorySeed(
      id: 'cat_out_shopping',
      name: 'Shopping',
      type: TransactionType.cashOut,
      iconKey: 'shopping_bag',
      colorValue: 0xFFEC4899,
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: 'cat_out_transport',
      name: 'Transport',
      type: TransactionType.cashOut,
      iconKey: 'car',
      colorValue: 0xFF0EA5E9,
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: 'cat_out_bills',
      name: 'Bills',
      type: TransactionType.cashOut,
      iconKey: 'receipt',
      colorValue: 0xFFF59E0B,
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: 'cat_out_rent',
      name: 'Rent',
      type: TransactionType.cashOut,
      iconKey: 'house',
      colorValue: 0xFF6366F1,
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: 'cat_out_entertainment',
      name: 'Entertainment',
      type: TransactionType.cashOut,
      iconKey: 'film',
      colorValue: 0xFF8B5CF6,
      sortOrder: 5,
    ),
    DefaultCategorySeed(
      id: 'cat_out_health',
      name: 'Health',
      type: TransactionType.cashOut,
      iconKey: 'heart_pulse',
      colorValue: 0xFFEF4444,
      sortOrder: 6,
    ),
    DefaultCategorySeed(
      id: 'cat_out_education',
      name: 'Education',
      type: TransactionType.cashOut,
      iconKey: 'graduation_cap',
      colorValue: 0xFF14B8A6,
      sortOrder: 7,
    ),
    DefaultCategorySeed(
      id: fallbackOutId,
      name: 'Other Expenses',
      type: TransactionType.cashOut,
      iconKey: 'tag',
      colorValue: 0xFF64748B,
      sortOrder: 8,
    ),
  ];
}
