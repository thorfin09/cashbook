import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/default_categories.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/category_model.dart';
import '../../../../themes/app_colors.dart';

Future<CategoryFormResult?> showCategoryFormSheet({
  required BuildContext context,
  required TransactionType initialType,
  CashCategory? existing,
}) {
  return showModalBottomSheet<CategoryFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CategoryFormSheet(
      initialType: existing?.type ?? initialType,
      existing: existing,
    ),
  );
}

class CategoryFormResult {
  const CategoryFormResult({
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
  });

  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorValue;
}

class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({
    required this.initialType,
    this.existing,
  });

  final TransactionType initialType;
  final CashCategory? existing;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _nameController = TextEditingController();
  late TransactionType _type;
  late String _iconKey;
  late int _colorValue;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _type = widget.existing?.type ?? widget.initialType;
    _iconKey = widget.existing?.iconKey ?? 'tag';
    _colorValue = widget.existing?.colorValue ??
        CategoryIconRegistry.paletteColors.first;
    if (widget.existing != null) {
      _nameController.text = widget.existing!.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a category name');
      return;
    }
    AppHaptics.medium();
    Navigator.of(context).pop(
      CategoryFormResult(
        name: name,
        type: _type,
        iconKey: _iconKey,
        colorValue: _colorValue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.cardBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isEditing ? 'Edit Category' : 'New Category',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (!_isEditing) ...[
              Row(
                children: TransactionType.values.map((t) {
                  final selected = _type == t;
                  final color = t == TransactionType.cashIn
                      ? colors.cashIn
                      : colors.cashOut;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: t == TransactionType.cashIn ? 6 : 0,
                        left: t == TransactionType.cashOut ? 6 : 0,
                      ),
                      child: InkWell(
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _type = t);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? color : colors.subtleSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? color : colors.cardBorder,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  selected ? Colors.white : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g. Groceries, Rent, Bonus',
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 18),
            Text('Color', style: textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: CategoryIconRegistry.paletteColors.map((colorVal) {
                final selected = colorVal == _colorValue;
                return GestureDetector(
                  onTap: () {
                    AppHaptics.selection();
                    setState(() => _colorValue = colorVal);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(colorVal),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: colors.textPrimary, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            LucideIcons.check,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text('Icon', style: textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: CategoryIconRegistry.icons.entries.map((entry) {
                final selected = entry.key == _iconKey;
                final activeColor = Color(_colorValue);
                return GestureDetector(
                  onTap: () {
                    AppHaptics.selection();
                    setState(() => _iconKey = entry.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected
                          ? activeColor.withValues(alpha: 0.18)
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? activeColor : colors.cardBorder,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      size: 20,
                      color: selected ? activeColor : colors.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _save,
                child: Text(
                  _isEditing ? 'Save Changes' : 'Create Category',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
