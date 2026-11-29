import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../models/category_model.dart';
import '../../../../themes/app_colors.dart';
import '../../../../themes/theme_provider.dart';
import '../../../../widgets/category_icon_badge.dart';
import '../../../../widgets/confirmation_dialog.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../widgets/category_form_sheet.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TransactionType _activeType = TransactionType.cashOut;

  Future<void> _createCategory() async {
    final result = await showCategoryFormSheet(
      context: context,
      initialType: _activeType,
    );
    if (result == null) return;
    await ref.read(categoryRepositoryProvider).create(
          name: result.name,
          type: result.type,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
        );
    setState(() => _activeType = result.type);
  }

  Future<void> _editCategory(CashCategory category) async {
    final result = await showCategoryFormSheet(
      context: context,
      initialType: category.type,
      existing: category,
    );
    if (result == null) return;
    await ref.read(categoryRepositoryProvider).update(
          category.copyWith(
            name: result.name,
            iconKey: result.iconKey,
            colorValue: result.colorValue,
          ),
        );
  }

  Future<void> _deleteCategory(CashCategory category) async {
    if (category.isDefault) return;
    final repo = ref.read(categoryRepositoryProvider);
    final txCount = await repo.countTransactions(category.id);
    if (!mounted) return;

    final fallbackLabel = category.type == TransactionType.cashIn
        ? 'Other Income'
        : 'Other Expenses';
    final msg = txCount > 0
        ? '$txCount transaction${txCount == 1 ? '' : 's'} use "${category.name}". They will be safely moved to "$fallbackLabel".'
        : 'Permanently delete "${category.name}"?';

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete Category?',
      message: msg,
    );
    if (!confirmed) return;
    await repo.deleteAndReassign(category);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final allCategories = ref.watch(allCategoriesProvider).value ?? const [];
    final visible = allCategories
        .where((c) => c.type == _activeType)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: _createCategory,
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Add'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.cardBorder),
                ),
                child: Row(
                  children: TransactionType.values.map((t) {
                    final selected = t == _activeType;
                    final pillColor = t == TransactionType.cashIn
                        ? colors.cashIn
                        : colors.cashOut;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _activeType = t);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? pillColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const EmptyStateWidget(
                      icon: LucideIcons.tags,
                      title: 'No categories found',
                      subtitle: 'Tap Add above to create a custom category.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final cat = visible[index];
                        return Container(
                          decoration: BoxDecoration(
                            color: colors.cardSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.cardBorder),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: CategoryIconBadge.fromCategory(cat),
                            title: Text(
                              cat.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              cat.isDefault ? 'Default category' : 'Custom',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!cat.isDefault) ...[
                                  IconButton(
                                    tooltip: 'Edit category',
                                    icon: Icon(
                                      LucideIcons.pencil,
                                      size: 18,
                                      color: colors.textSecondary,
                                    ),
                                    onPressed: () => _editCategory(cat),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete category',
                                    icon: Icon(
                                      LucideIcons.trash2,
                                      size: 18,
                                      color: colors.cashOut,
                                    ),
                                    onPressed: () => _deleteCategory(cat),
                                  ),
                                ] else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.subtleSurface,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Built-in',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
