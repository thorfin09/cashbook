import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/currency_config.dart';
import '../core/constants/default_categories.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/haptics.dart';
import '../core/utils/math_expression_evaluator.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../themes/app_colors.dart';
import '../themes/theme_provider.dart';
import 'calculator_keypad.dart';

Future<bool> showCashEntrySheet({
  required BuildContext context,
  required TransactionType initialType,
  CashTransaction? existingTransaction,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (ctx) => _CashEntrySheet(
      initialType: existingTransaction?.type ?? initialType,
      existingTransaction: existingTransaction,
    ),
  );
  return result ?? false;
}

class _CashEntrySheet extends ConsumerStatefulWidget {
  const _CashEntrySheet({
    required this.initialType,
    this.existingTransaction,
  });

  final TransactionType initialType;
  final CashTransaction? existingTransaction;

  @override
  ConsumerState<_CashEntrySheet> createState() => _CashEntrySheetState();
}

class _CashEntrySheetState extends ConsumerState<_CashEntrySheet> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _descriptionFocusNode = FocusNode();
  final _notesFocusNode = FocusNode();

  late TransactionType _type;
  String? _selectedCategoryId;
  late DateTime _selectedDateTime;
  late PaymentMethod _paymentMethod;
  bool _showNotesField = false;
  bool _showCalculator = true;
  bool _isSaving = false;
  bool _savedSuccess = false;
  String? _continueToast;
  String? _amountError;
  String _descriptionQuery = '';

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _type = existing?.type ?? widget.initialType;
    _selectedCategoryId = existing?.categoryId;
    _selectedDateTime = existing?.dateTime ?? DateTime.now();
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.cash;

    if (existing != null) {
      final activeAccount = ref.read(activeAccountProvider);
      _amountController.text = CurrencyFormatter.formatForInput(
        existing.amountMinorUnits,
        activeAccount.currency,
      );
      _descriptionController.text = existing.description;
      _descriptionQuery = existing.description;
      _showCalculator = false;
      if (existing.notes != null && existing.notes!.trim().isNotEmpty) {
        _notesController.text = existing.notes!;
        _showNotesField = true;
      }
    }

    _descriptionFocusNode.addListener(() {
      if (_descriptionFocusNode.hasFocus && _showCalculator) {
        setState(() => _showCalculator = false);
      }
    });
    _notesFocusNode.addListener(() {
      if (_notesFocusNode.hasFocus && _showCalculator) {
        setState(() => _showCalculator = false);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _descriptionFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        _selectedDateTime.hour,
        _selectedDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        _selectedDateTime.year,
        _selectedDateTime.month,
        _selectedDateTime.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _submit(
    CurrencyConfig currency,
    List<CashCategory> filteredCategories, {
    required bool saveAndContinue,
  }) async {
    if (_isSaving || _savedSuccess) return;

    final parsedMinorUnits = MathExpressionEvaluator.evaluateToMinorUnits(
      _amountController.text,
      currency,
    );

    if (parsedMinorUnits == null || parsedMinorUnits <= 0) {
      AppHaptics.light();
      setState(() {
        _amountError = 'Enter a valid amount greater than 0';
        _showCalculator = true;
      });
      return;
    }

    final categoryId = _resolveCategoryId(filteredCategories);
    final activeAccount = ref.read(activeAccountProvider);

    setState(() {
      _amountError = null;
      _isSaving = true;
      _continueToast = null;
    });

    try {
      final repo = ref.read(transactionRepositoryProvider);
      if (_isEditing) {
        final updated = widget.existingTransaction!.copyWith(
          amountMinorUnits: parsedMinorUnits,
          type: _type,
          description: _descriptionController.text.trim(),
          categoryId: categoryId,
          dateTime: _selectedDateTime,
          paymentMethod: _paymentMethod,
          notes: () => _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
        await repo.update(updated);
      } else {
        await repo.create(
          accountId: activeAccount.id,
          amountMinorUnits: parsedMinorUnits,
          type: _type,
          description: _descriptionController.text.trim(),
          categoryId: categoryId,
          dateTime: _selectedDateTime,
          paymentMethod: _paymentMethod,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      }

      await AppHaptics.medium();
      if (!mounted) return;

      if (saveAndContinue && !_isEditing) {
        final formattedAmt = CurrencyFormatter.format(
          parsedMinorUnits,
          currency,
          trimTrailingZeroDecimals: true,
        );
        setState(() {
          _isSaving = false;
          _amountController.clear();
          _descriptionController.clear();
          _notesController.clear();
          _descriptionQuery = '';
          _selectedCategoryId = null;
          _showNotesField = false;
          _showCalculator = true;
          _continueToast = 'Saved $formattedAmt · Ready for next entry';
        });
        FocusScope.of(context).unfocus();
        Future<void>.delayed(const Duration(seconds: 2), () {
          if (mounted && _continueToast != null) {
            setState(() => _continueToast = null);
          }
        });
        return;
      }

      setState(() {
        _isSaving = false;
        _savedSuccess = true;
      });

      await Future<void>.delayed(const Duration(milliseconds: 380));
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save transaction: $e')),
      );
    }
  }

  /// Automatic default category:
  /// - Cash Out defaults to 'Other Expenses' (cat_out_other)
  /// - Cash In defaults to first available Cash In category
  String _resolveCategoryId(List<CashCategory> filteredCategories) {
    if (_selectedCategoryId != null &&
        filteredCategories.any((c) => c.id == _selectedCategoryId)) {
      return _selectedCategoryId!;
    }
    if (_type == TransactionType.cashOut) {
      final hasOtherOut = filteredCategories.any(
        (c) => c.id == DefaultCategories.fallbackOutId,
      );
      if (hasOtherOut) return DefaultCategories.fallbackOutId;
    }
    if (filteredCategories.isNotEmpty) {
      return filteredCategories.first.id;
    }
    return _type == TransactionType.cashIn
        ? DefaultCategories.fallbackInId
        : DefaultCategories.fallbackOutId;
  }

  List<String> _buildDescriptionHints(List<CashTransaction> allTransactions) {
    final seen = <String>{};
    final sameType = <String>[];
    final otherType = <String>[];

    for (final tx in allTransactions) {
      final desc = tx.description.trim();
      if (desc.isEmpty) continue;
      final lower = desc.toLowerCase();
      if (_descriptionQuery.trim().isNotEmpty &&
          !lower.contains(_descriptionQuery.trim().toLowerCase())) {
        continue;
      }
      if (lower == _descriptionQuery.trim().toLowerCase()) continue;
      if (seen.add(lower)) {
        if (tx.type == _type) {
          sameType.add(desc);
        } else {
          otherType.add(desc);
        }
      }
    }

    return [...sameType, ...otherType].take(6).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final activeAccount = ref.watch(activeAccountProvider);
    final currency = activeAccount.currency;
    final allCategories = ref.watch(categoriesStreamProviderOrFallback);
    final rawFiltered =
        allCategories.where((c) => c.type == _type).toList();
    // Place 'Other Expenses' first for Cash Out so the default selection is immediately visible.
    if (_type == TransactionType.cashOut) {
      final otherIdx = rawFiltered.indexWhere(
        (c) => c.id == DefaultCategories.fallbackOutId,
      );
      if (otherIdx > 0) {
        final other = rawFiltered.removeAt(otherIdx);
        rawFiltered.insert(0, other);
      }
    }
    final filteredCategories = rawFiltered;
    final activeCategoryId = _resolveCategoryId(filteredCategories);
    final allTxs = ref.watch(allTransactionsRawProvider).value ?? const [];
    final descriptionHints = _buildDescriptionHints(allTxs);

    final isCashIn = _type == TransactionType.cashIn;
    final accentColor = isCashIn ? colors.cashIn : colors.cashOut;
    final accentSurface = isCashIn ? colors.cashInSurface : colors.cashOutSurface;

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
            const SizedBox(height: 14),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEditing ? 'Edit Entry' : _type.label,
                      style: textTheme.titleLarge,
                    ),
                    Text(
                      activeAccount.name,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colors.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: TransactionType.values.map((t) {
                      final selected = t == _type;
                      final pillColor = t == TransactionType.cashIn
                          ? colors.cashIn
                          : colors.cashOut;
                      return GestureDetector(
                        onTap: () {
                          if (_type == t) return;
                          AppHaptics.selection();
                          setState(() {
                            _type = t;
                            _selectedCategoryId = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? pillColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            if (_continueToast != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.cashInSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.cashInBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.circleCheck,
                      size: 16,
                      color: colors.cashIn,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _continueToast!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.cashIn,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                FocusScope.of(context).unfocus();
                if (!_showCalculator) {
                  AppHaptics.selection();
                  setState(() => _showCalculator = true);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: accentSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _amountError != null
                        ? colors.cashOut
                        : (isCashIn
                            ? colors.cashInBorder
                            : colors.cashOutBorder),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'AMOUNT',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: accentColor,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            AppHaptics.selection();
                            FocusScope.of(context).unfocus();
                            setState(() => _showCalculator = !_showCalculator);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.calculator,
                                  size: 12,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _showCalculator ? 'Hide Calc' : 'Calculator',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          currency.symbol,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            readOnly: _showCalculator,
                            showCursor: true,
                            onTap: () {
                              if (!_showCalculator) {
                                FocusScope.of(context).unfocus();
                                setState(() => _showCalculator = true);
                              }
                            },
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: currency.decimalDigits > 0,
                            ),
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                              letterSpacing: -0.8,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  currency.decimalDigits > 0 ? '0.00' : '0',
                              hintStyle: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: accentColor.withValues(alpha: 0.35),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (_) {
                              if (_amountError != null) {
                                setState(() => _amountError = null);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_amountError != null) ...[
              const SizedBox(height: 6),
              Text(
                _amountError!,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.cashOut,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: _showCalculator
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: CalculatorKeypad(
                        controller: _amountController,
                        currency: currency,
                        accentColor: accentColor,
                        onChanged: () {
                          setState(() {
                            _amountError = null;
                          });
                        },
                        onDone: () {
                          setState(() => _showCalculator = false);
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descriptionController,
              focusNode: _descriptionFocusNode,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (val) {
                setState(() => _descriptionQuery = val);
              },
              decoration: InputDecoration(
                hintText: 'Description (optional, e.g. Groceries)',
                prefixIcon: const Icon(LucideIcons.alignLeft, size: 18),
                suffixIcon: _descriptionQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 16),
                        onPressed: () {
                          _descriptionController.clear();
                          setState(() => _descriptionQuery = '');
                        },
                      )
                    : null,
              ),
            ),
            if (descriptionHints.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: descriptionHints.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final hint = descriptionHints[index];
                    return ActionChip(
                      avatar: Icon(
                        LucideIcons.history,
                        size: 13,
                        color: colors.accent,
                      ),
                      label: Text(
                        hint,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      backgroundColor: colors.subtleSurface,
                      side: BorderSide(color: colors.cardBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onPressed: () {
                        AppHaptics.selection();
                        _descriptionController.value = TextEditingValue(
                          text: hint,
                          selection: TextSelection.collapsed(
                            offset: hint.length,
                          ),
                        );
                        setState(() => _descriptionQuery = hint);
                      },
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text('Category', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filteredCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = filteredCategories[index];
                  final selected = cat.id == activeCategoryId;
                  final catColor = Color(cat.colorValue);
                  return GestureDetector(
                    onTap: () {
                      AppHaptics.selection();
                      setState(() => _selectedCategoryId = cat.id);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? catColor.withValues(alpha: 0.16)
                            : colors.subtleSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? catColor : colors.cardBorder,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CategoryIconRegistry.resolve(cat.iconKey),
                            size: 16,
                            color: selected ? catColor : colors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected ? catColor : colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text('Payment Method', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PaymentMethod.values.map((method) {
                final selected = method == _paymentMethod;
                return ChoiceChip(
                  label: Text(method.label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: colors.accentSurface,
                  backgroundColor: colors.subtleSurface,
                  side: BorderSide(
                    color: selected ? colors.accent : colors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.accent : colors.textPrimary,
                  ),
                  onSelected: (_) {
                    AppHaptics.selection();
                    setState(() => _paymentMethod = method);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: colors.subtleSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.calendar,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              DateFormatter.groupHeader(_selectedDateTime) ==
                                      'Today'
                                  ? 'Today, ${DateFormatter.dayMonth(_selectedDateTime)}'
                                  : DateFormatter.shortDate(_selectedDateTime),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: colors.subtleSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.clock,
                            size: 16,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              DateFormatter.time(_selectedDateTime),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!_showNotesField) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Add Note',
                    onPressed: () {
                      AppHaptics.selection();
                      setState(() => _showNotesField = true);
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: colors.subtleSurface,
                      side: BorderSide(color: colors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      LucideIcons.fileText,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            if (_showNotesField) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                focusNode: _notesFocusNode,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Notes (optional)',
                  prefixIcon: Icon(LucideIcons.fileText, size: 18),
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (_isEditing)
              SizedBox(
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _savedSuccess ? colors.cashIn : accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isSaving
                      ? null
                      : () => _submit(
                            currency,
                            filteredCategories,
                            saveAndContinue: false,
                          ),
                  child: _buildSaveButtonContent(),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accentColor,
                          side: BorderSide(color: accentColor, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: _isSaving
                            ? null
                            : () => _submit(
                                  currency,
                                  filteredCategories,
                                  saveAndContinue: true,
                                ),
                        child: const Text(
                          'Save & Continue',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: SizedBox(
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              _savedSuccess ? colors.cashIn : accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _isSaving
                            ? null
                            : () => _submit(
                                  currency,
                                  filteredCategories,
                                  saveAndContinue: false,
                                ),
                        child: _buildSaveButtonContent(),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButtonContent() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _savedSuccess
          ? const Row(
              key: ValueKey('saved'),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.check, size: 20),
                SizedBox(width: 6),
                Text(
                  'Saved!',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ],
            )
          : _isSaving
              ? const SizedBox(
                  key: ValueKey('loading'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Text(
                  key: const ValueKey('save'),
                  _isEditing ? 'Update Transaction' : 'Save Transaction',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
    );
  }
}

final categoriesStreamProviderOrFallback = Provider<List<CashCategory>>((ref) {
  return ref.watch(allCategoriesProvider).value ?? const [];
});
