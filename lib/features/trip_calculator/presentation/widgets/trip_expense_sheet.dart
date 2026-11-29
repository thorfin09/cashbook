import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';
import '../../domain/trip_models.dart';
import '../providers/trip_calculator_provider.dart';

Future<void> showTripExpenseSheet(
  BuildContext context, {
  required TripPlan trip,
  required CurrencyConfig currency,
  TripExpense? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TripExpenseSheet(
      trip: trip,
      currency: currency,
      existing: existing,
    ),
  );
}

class _TripExpenseSheet extends ConsumerStatefulWidget {
  const _TripExpenseSheet({
    required this.trip,
    required this.currency,
    this.existing,
  });

  final TripPlan trip;
  final CurrencyConfig currency;
  final TripExpense? existing;

  @override
  ConsumerState<_TripExpenseSheet> createState() => _TripExpenseSheetState();
}

class _TripExpenseSheetState extends ConsumerState<_TripExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountFocusNode = FocusNode();
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late String _paidById;
  late Set<String> _splitAmongIds;
  late TripExpenseCategory _category;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.formatForInput(
              existing.amountMinorUnits,
              widget.currency,
            )
          : '',
    );
    _titleController = TextEditingController(text: existing?.title ?? '');
    _paidById = existing?.paidById ?? widget.trip.participants.first.id;
    _splitAmongIds = existing != null
        ? Set<String>.from(existing.splitAmongIds)
        : widget.trip.participants.map((p) => p.id).toSet();
    _category = existing?.category ?? TripExpenseCategory.food;
    _date = existing?.date ?? DateTime.now();

    if (existing == null) {
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted) _amountFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _amountFocusNode.dispose();
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _submit({required bool addAnother}) async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final minorUnits = CurrencyFormatter.parseToMinorUnits(
      _amountController.text,
      widget.currency,
    );
    if (minorUnits == null || minorUnits <= 0) return;

    setState(() => _saving = true);
    try {
      await ref.read(tripCalculatorProvider.notifier).saveExpense(
            tripId: widget.trip.id,
            existing: widget.existing,
            title: _titleController.text.trim().isEmpty
                ? _category.label
                : _titleController.text.trim(),
            amountMinorUnits: minorUnits,
            paidById: _paidById,
            splitAmongIds: _splitAmongIds.toList(growable: false),
            category: _category,
            date: _date,
          );
      if (!mounted) return;
      AppHaptics.medium();
      if (addAnother && widget.existing == null) {
        _amountController.clear();
        _titleController.clear();
        setState(() => _saving = false);
        _amountFocusNode.requestFocus();
      } else {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final participants = widget.trip.participants;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 22),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Add Trip Expense'
                          : 'Edit Trip Expense',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(LucideIcons.calendar, size: 15),
                    label: Text(DateFormatter.shortDate(_date)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                focusNode: _amountFocusNode,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: widget.currency.decimalDigits > 0,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                ],
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '${widget.currency.symbol} ',
                  hintText: '0',
                ),
                validator: (value) {
                  final minor = CurrencyFormatter.parseToMinorUnits(
                    value ?? '',
                    widget.currency,
                  );
                  if (minor == null || minor <= 0) {
                    return 'Enter an amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Expense Title / Description',
                  hintText: 'e.g. Cab, Hotel night 1, Lunch',
                  prefixIcon: Icon(LucideIcons.fileText, size: 18),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Category',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TripExpenseCategory.values.map((cat) {
                  final selected = cat == _category;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => setState(() => _category = cat),
                    avatar: Icon(cat.icon, size: 15, color: cat.color),
                    label: Text(cat.label),
                  );
                }).toList(growable: false),
              ),
              if (participants.length > 1) ...[
                const SizedBox(height: 14),
                Text(
                  'Paid By',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: participants.map((p) {
                    return ChoiceChip(
                      selected: p.id == _paidById,
                      onSelected: (_) => setState(() => _paidById = p.id),
                      label: Text(p.name),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Split Between',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _splitAmongIds = participants
                              .map((p) => p.id)
                              .toSet();
                        });
                      },
                      child: const Text('Select All'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: participants.map((p) {
                    final included = _splitAmongIds.contains(p.id);
                    return FilterChip(
                      selected: included,
                      onSelected: (checked) {
                        setState(() {
                          if (checked) {
                            _splitAmongIds.add(p.id);
                          } else if (_splitAmongIds.length > 1) {
                            _splitAmongIds.remove(p.id);
                          }
                        });
                      },
                      label: Text(p.name),
                    );
                  }).toList(growable: false),
                ),
              ],
              const SizedBox(height: 18),
              if (widget.existing == null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => _submit(addAnother: true),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Save & Add More'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _submit(addAnother: false),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          backgroundColor: colors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Save Expense'),
                      ),
                    ),
                  ],
                )
              else
                FilledButton(
                  onPressed: _saving ? null : () => _submit(addAnother: false),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Update Expense'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
