import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../themes/app_colors.dart';
import '../../domain/trip_models.dart';
import '../providers/trip_calculator_provider.dart';

Future<void> showTripFormSheet(
  BuildContext context, {
  required CurrencyConfig currency,
  TripPlan? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TripFormSheet(currency: currency, existing: existing),
  );
}

class _TripFormSheet extends ConsumerStatefulWidget {
  const _TripFormSheet({
    required this.currency,
    this.existing,
  });

  final CurrencyConfig currency;
  final TripPlan? existing;

  @override
  ConsumerState<_TripFormSheet> createState() => _TripFormSheetState();
}

class _TripFormSheetState extends ConsumerState<_TripFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _destinationController;
  late final TextEditingController _budgetController;
  late final TextEditingController _memberController;
  late List<TripParticipant> _participants;
  String? _memberError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _destinationController = TextEditingController(
      text: existing?.destination ?? '',
    );
    _budgetController = TextEditingController(
      text: existing?.budgetMinorUnits != null
          ? CurrencyFormatter.formatForInput(
              existing!.budgetMinorUnits!,
              widget.currency,
            )
          : '',
    );
    _memberController = TextEditingController();
    _participants = existing != null
        ? List<TripParticipant>.from(existing.participants)
        : [
            TripParticipant(
              id: 'p_me_${DateTime.now().microsecondsSinceEpoch}',
              name: 'Me',
            ),
          ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    _budgetController.dispose();
    _memberController.dispose();
    super.dispose();
  }

  void _addMember() {
    final raw = _memberController.text.trim();
    if (raw.isEmpty) return;
    if (_participants.any((p) => p.name.toLowerCase() == raw.toLowerCase())) {
      setState(() => _memberError = '"$raw" is already in this trip');
      return;
    }
    setState(() {
      _memberError = null;
      _participants.add(
        TripParticipant(
          id: 'p_${DateTime.now().microsecondsSinceEpoch}',
          name: raw,
        ),
      );
      _memberController.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final budgetText = _budgetController.text.trim();
    int? budgetMinorUnits;
    if (budgetText.isNotEmpty) {
      budgetMinorUnits = CurrencyFormatter.parseToMinorUnits(
        budgetText,
        widget.currency,
      );
      if (budgetMinorUnits == null) return;
    }

    final notifier = ref.read(tripCalculatorProvider.notifier);
    if (widget.existing == null) {
      await notifier.createTrip(
        name: _nameController.text,
        destination: _destinationController.text,
        budgetMinorUnits: budgetMinorUnits,
        participantNames: _participants.map((p) => p.name).toList(),
      );
    } else {
      await notifier.updateTripDetails(
        tripId: widget.existing!.id,
        name: _nameController.text,
        destination: _destinationController.text,
        budgetMinorUnits: budgetMinorUnits,
        clearBudget: budgetText.isEmpty,
        participants: _participants,
      );
    }
    if (mounted) Navigator.of(context).pop();
    AppHaptics.medium();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
              Text(
                widget.existing == null ? 'New Trip Calculator' : 'Edit Trip',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Trip Name',
                  hintText: 'e.g. Goa Weekend, Manali Trip',
                  prefixIcon: Icon(LucideIcons.compass, size: 18),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a trip name'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _destinationController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Destination (optional)',
                        hintText: 'e.g. Goa',
                        prefixIcon: Icon(LucideIcons.mapPin, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _budgetController,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: widget.currency.decimalDigits > 0,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Budget (optional)',
                        prefixText: '${widget.currency.symbol} ',
                      ),
                      validator: (value) {
                        final t = value?.trim() ?? '';
                        if (t.isEmpty) return null;
                        if (CurrencyFormatter.parseToMinorUnits(
                              t,
                              widget.currency,
                            ) ==
                            null) {
                          return 'Invalid';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Travelers / Split Members',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _participants.map((p) {
                  final canDelete = _participants.length > 1;
                  return InputChip(
                    label: Text(p.name),
                    avatar: Icon(
                      LucideIcons.user,
                      size: 14,
                      color: colors.accent,
                    ),
                    onDeleted: canDelete
                        ? () {
                            setState(() {
                              _participants.removeWhere((e) => e.id == p.id);
                            });
                          }
                        : null,
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _memberController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'Add traveler name (optional)',
                        errorText: _memberError,
                      ),
                      onSubmitted: (_) => _addMember(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: _addMember,
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    widget.existing == null ? 'Create Trip' : 'Save Changes',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
