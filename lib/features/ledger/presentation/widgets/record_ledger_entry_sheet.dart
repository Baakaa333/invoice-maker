import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
import '../../data/ledger_repository.dart';
import '../providers/ledger_providers.dart';

/// Reusable modal sheet for recording Payment In, Payment Out, Expense,
/// Supplier Purchase, or Sales Return.
class RecordLedgerEntrySheet extends ConsumerStatefulWidget {
  const RecordLedgerEntrySheet({
    super.key,
    required this.initialType,
    this.preselectedPartyId,
    this.linkedInvoiceId,
    this.suggestedAmount,
    this.suggestedNotes,
  });

  final LedgerEntryType initialType;
  final int? preselectedPartyId;
  final int? linkedInvoiceId;
  final double? suggestedAmount;
  final String? suggestedNotes;

  static Future<void> show(
    BuildContext context, {
    required LedgerEntryType initialType,
    int? preselectedPartyId,
    int? linkedInvoiceId,
    double? suggestedAmount,
    String? suggestedNotes,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => RecordLedgerEntrySheet(
        initialType: initialType,
        preselectedPartyId: preselectedPartyId,
        linkedInvoiceId: linkedInvoiceId,
        suggestedAmount: suggestedAmount,
        suggestedNotes: suggestedNotes,
      ),
    );
  }

  @override
  ConsumerState<RecordLedgerEntrySheet> createState() =>
      _RecordLedgerEntrySheetState();
}

class _RecordLedgerEntrySheetState
    extends ConsumerState<RecordLedgerEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late LedgerEntryType _type;
  int? _partyId;
  PaymentMode _mode = PaymentMode.cash;
  DateTime _entryDate = DateTime.now();
  late final TextEditingController _amountController;
  late final TextEditingController _categoryController;
  late final TextEditingController _notesController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _partyId = widget.preselectedPartyId;
    _amountController = TextEditingController(
      text: widget.suggestedAmount != null && widget.suggestedAmount! > 0
          ? widget.suggestedAmount!.toStringAsFixed(2)
          : '',
    );
    _categoryController = TextEditingController(
      text: widget.initialType == LedgerEntryType.expense ? 'Office / Utility' : '',
    );
    _notesController = TextEditingController(text: widget.suggestedNotes ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _requiresParty => _type != LedgerEntryType.expense;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_requiresParty && _partyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a party first.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final entry = LedgerEntry(
        entryType: _type,
        partyId: _requiresParty ? _partyId : _partyId,
        invoiceId: widget.linkedInvoiceId,
        amount: double.parse(_amountController.text.trim()),
        paymentMode: _mode,
        category: _categoryController.text.trim(),
        entryDate: _entryDate,
        notes: _notesController.text.trim(),
        createdAt: DateTime.now(),
      );
      await ref.read(ledgerEntriesProvider.notifier).addEntry(entry);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_type.label} recorded.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save entry: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(allClientsProvider).valueOrNull ?? const <Client>[];
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _type.label,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: LedgerEntryType.values.map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t.label),
                        selected: _type == t,
                        onSelected: (_) => setState(() => _type = t),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              if (_requiresParty || clients.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue:
                      clients.any((c) => c.id == _partyId) ? _partyId : null,
                  decoration: InputDecoration(
                    labelText: _requiresParty
                        ? 'Party (Customer / Supplier) *'
                        : 'Linked Party (optional)',
                  ),
                  items: clients
                      .where((c) => c.id != null)
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id!,
                          child: Text('${c.name} (${c.partyType.label})'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _partyId = val),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularNums,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount (${profile.currencySymbol}) *',
                      ),
                      validator: (val) {
                        final parsed = double.tryParse(val?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter valid amount';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<PaymentMode>(
                      initialValue: _mode,
                      decoration: const InputDecoration(labelText: 'Mode'),
                      items: PaymentMode.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _mode = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _entryDate,
                          firstDate: DateTime(2015),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setState(() => _entryDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date (BS / AD)',
                          suffixIcon:
                              Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(
                          BsDateConverter.formatDate(
                            _entryDate,
                            mode: uiPrefs.calendarMode,
                            nepali: uiPrefs.isNepali,
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                  if (_type == LedgerEntryType.expense) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _categoryController,
                        decoration: const InputDecoration(
                          labelText: 'Expense category',
                          hintText: 'Rent, Salary, Tea...',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Remarks / reference',
                  hintText: 'Cheque no., eSewa ref, bill number...',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  final amt = _amountController.text.trim();
                  AddReminderDialog.show(
                    context,
                    initialTitle: '${_type.label} follow-up'
                        '${amt.isNotEmpty ? ' (${profile.currencySymbol} $amt)' : ''}',
                    initialCategory: _type == LedgerEntryType.expense
                        ? ReminderCategory.expense
                        : ReminderCategory.party,
                    linkedId: _partyId,
                    initialDueAt: _entryDate.add(const Duration(days: 1)),
                    initialNotes: _notesController.text.trim(),
                  );
                },
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Add reminder for this payment'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _type == LedgerEntryType.paymentIn
                      ? AppTheme.emeraldGreen
                      : (_type == LedgerEntryType.expense ||
                              _type == LedgerEntryType.paymentOut)
                          ? AppTheme.roseRed
                          : AppTheme.primaryIndigo,
                ),
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(_isSaving ? 'Saving...' : 'Save ${_type.label}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
