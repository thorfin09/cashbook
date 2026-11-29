import 'package:flutter/material.dart';

import '../core/constants/default_categories.dart';
import '../models/category_model.dart';

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    required this.iconKey,
    required this.colorValue,
    this.size = 44,
    this.iconSize = 20,
    this.borderRadius = 14,
    super.key,
  });

  factory CategoryIconBadge.fromCategory(
    CashCategory? category, {
    double size = 44,
    double iconSize = 20,
    double borderRadius = 14,
    Key? key,
  }) {
    return CategoryIconBadge(
      key: key,
      iconKey: category?.iconKey ?? 'tag',
      colorValue: category?.colorValue ?? 0xFF64748B,
      size: size,
      iconSize: iconSize,
      borderRadius: borderRadius,
    );
  }

  final String iconKey;
  final int colorValue;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final baseColor = Color(colorValue);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: baseColor.withValues(alpha: isDark ? 0.28 : 0.2),
          width: 1,
        ),
      ),
      child: Icon(
        CategoryIconRegistry.resolve(iconKey),
        size: iconSize,
        color: baseColor,
      ),
    );
  }
}
