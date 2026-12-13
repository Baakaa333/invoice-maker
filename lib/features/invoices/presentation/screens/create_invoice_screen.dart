import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../clients/presentation/screens/client_form_screen.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/invoice_item.dart';
import '../providers/invoice_providers.dart';

class _EditableLineItem {
  _EditableLineItem({
    String description = '',
    String quantity = '1',
    String unitPrice = '',
  })  : descriptionController = TextEditingController(text: description),
        quantityController = TextEditingController(text: quantity),
        unitPriceController = TextEditingController(text: unitPrice);

  final TextEditingController descriptionController;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;

  double get parsedQuantity =>
      double.tryParse(quantityController.text.trim()) ?? 0.0;

  double get parsedUnitPrice =>
      double.tryParse(unitPriceController.text.trim()) ?? 0.0;

  InvoiceItem toDomainItem() {
    return InvoiceItem.calculated(
      description: descriptionController.text.trim(),
      quantity: parsedQuantity,
      unitPrice: parsedUnitPrice,
    );
  }

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
  }
}

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({
    super.key,
    this.existingInvoice,
    this.preselectedClientId,
  });

  final Invoice? existingInvoice;
  final int? preselectedClientId;

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _invoiceNumberController = TextEditingController();
  final _taxRateController = TextEditingController(text: '0');
  final _discountController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  final List<_EditableLineItem> _lineItems = [];

  int? _selectedClientId;
  late DateTime _issueDate;
  late DateTime _dueDate;
  InvoiceStatus _status = InvoiceStatus.unpaid;

  bool _hydratedDefaults = false;
  bool _hydratedInvoiceNumber = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingInvoice != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingInvoice;
    if (existing != null) {
      _hydratedDefaults = true;
      _hydratedInvoiceNumber = true;
      _invoiceNumberController.text = existing.invoiceNumber;
      _selectedClientId = existing.clientId;
      _issueDate = existing.issueDate;
      _dueDate = existing.dueDate;
      _status = existing.status;
      _taxRateController.text = AppFormatters.quantity(existing.taxRate);
      _discountController.text = existing.discount.toStringAsFixed(2);
      _notesController.text = existing.notes ?? '';
      for (final item in existing.items) {
        _addLineRow(
          description: item.description,
          quantity: AppFormatters.quantity(item.quantity),
          unitPrice: item.unitPrice.toStringAsFixed(2),
          rebuild: false,
        );
      }
      if (_lineItems.isEmpty) {
        _addLineRow(rebuild: false);
      }
    } else {
      final now = DateTime.now();
      _issueDate = DateTime(now.year, now.month, now.day);
      _dueDate = _issueDate.add(const Duration(days: 7));
      _selectedClientId = widget.preselectedClientId;
      _addLineRow(rebuild: false);
    }

    _taxRateController.addListener(_onFiguresChanged);
    _discountController.addListener(_onFiguresChanged);
  }

  @override
  void dispose() {
    _invoiceNumberController.dispose();
    _taxRateController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    for (final row in _lineItems) {
      row.dispose();
    }
    super.dispose();
  }

  void _onFiguresChanged() {
    if (mounted) setState(() {});
  }

  void _addLineRow({
    String description = '',
    String quantity = '1',
    String unitPrice = '',
    bool rebuild = true,
  }) {
    final row = _EditableLineItem(
      description: description,
      quantity: quantity,
      unitPrice: unitPrice,
    );
    row.quantityController.addListener(_onFiguresChanged);
    row.unitPriceController.addListener(_onFiguresChanged);
    _lineItems.add(row);
    if (rebuild && mounted) setState(() {});
  }

  void _removeLineRow(int index) {
    if (_lineItems.length <= 1) return;
    final removed = _lineItems.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  InvoiceTotals _computeLiveTotals() {
    final domainItems = _lineItems.map((r) => r.toDomainItem()).toList();
    final taxRate = double.tryParse(_taxRateController.text.trim()) ?? 0.0;
    final discount = double.tryParse(_discountController.text.trim()) ?? 0.0;
    return InvoiceTotals.calculate(
      items: domainItems,
      taxRate: taxRate,
      discount: discount,
    );
  }

  void _hydrateFromBusinessProfile(BusinessProfile profile) {
    if (_hydratedDefaults) return;
    _hydratedDefaults = true;
    _taxRateController.text = AppFormatters.quantity(profile.defaultTaxRate);
    _notesController.text = profile.defaultNotes;
  }

  Future<void> _pickDate({required bool isIssueDate}) async {
    final initial = isIssueDate ? _issueDate : _dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isIssueDate) {
        _issueDate = picked;
        if (_dueDate.isBefore(_issueDate)) {
          _dueDate = _issueDate;
        }
      } else {
        _dueDate = picked;
      }
    });
  }

  Future<void> _createNewClientInline() async {
    final newClientId = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const ClientFormScreen()),
    );
    if (newClientId != null && mounted) {
      setState(() => _selectedClientId = newClientId);
    }
  }

  Future<void> _saveInvoice() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select or add a client first.')),
      );
      return;
    }

    final validItems = _lineItems
        .map((r) => r.toDomainItem())
        .where((i) => i.description.isNotEmpty && i.quantity > 0)
        .toList();

    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one line item with quantity > 0.'),
        ),
      );
      return;
    }

    final totals = InvoiceTotals.calculate(
      items: validItems,
      taxRate: double.tryParse(_taxRateController.text.trim()) ?? 0.0,
      discount: double.tryParse(_discountController.text.trim()) ?? 0.0,
    );

    final invoice = Invoice(
      id: widget.existingInvoice?.id,
      invoiceNumber: _invoiceNumberController.text.trim(),
      clientId: _selectedClientId!,
      issueDate: _issueDate,
      dueDate: _dueDate,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      discount: totals.discount,
      grandTotal: totals.grandTotal,
      status: _status,
      notes: _notesController.text.trim(),
      items: validItems,
    );

    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(invoicesProvider.notifier);
      if (_isEditing) {
        await notifier.updateInvoice(invoice);
        if (!mounted) return;
        Navigator.of(context).pop(invoice.id);
      } else {
        final newId = await notifier.createInvoice(invoice);
        if (!mounted) return;
        Navigator.of(context).pop(newId);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save invoice: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(businessProfileProvider);
    final clientsAsync = ref.watch(allClientsProvider);

    if (!_isEditing) {
      final nextNumberAsync = ref.watch(nextInvoiceNumberProvider);
      nextNumberAsync.whenData((nextNum) {
        if (!_hydratedInvoiceNumber) {
          _hydratedInvoiceNumber = true;
          _invoiceNumberController.text = nextNum;
        }
      });
    }

    final profile = profileAsync.valueOrNull ?? BusinessProfile.defaults();
    if (!_isEditing && profileAsync.hasValue) {
      _hydrateFromBusinessProfile(profile);
    }

    final currencySymbol = profile.currencySymbol;
    final liveTotals = _computeLiveTotals();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit invoice' : 'Create invoice'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _isSaving ? null : _saveInvoice,
              child: Text(_isSaving ? 'Saving...' : 'Save invoice'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header & Client Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Invoice details',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _invoiceNumberController,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w600,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Invoice number *',
                                    hintText: 'INV-0001',
                                  ),
                                  validator: (val) =>
                                      (val == null || val.trim().isEmpty)
                                          ? 'Required'
                                          : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<InvoiceStatus>(
                                  initialValue: _status,
                                  decoration: const InputDecoration(
                                    labelText: 'Status',
                                  ),
                                  items: InvoiceStatus.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _status = val);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          clientsAsync.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (e, _) => Text('Error loading clients: $e'),
                            data: (List<Client> clients) {
                              final validSelection = clients.any(
                                (c) => c.id == _selectedClientId,
                              )
                                  ? _selectedClientId
                                  : null;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<int>(
                                      initialValue: validSelection,
                                      decoration: const InputDecoration(
                                        labelText: 'Client *',
                                        hintText: 'Select a client',
                                      ),
                                      items: clients
                                          .where((c) => c.id != null)
                                          .map(
                                            (c) => DropdownMenuItem<int>(
                                              value: c.id!,
                                              child: Text(c.name),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) => setState(
                                        () => _selectedClientId = val,
                                      ),
                                      validator: (val) => val == null
                                          ? 'Select a client'
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: _createNewClientInline,
                                    icon: const Icon(
                                      Icons.person_add_alt_1_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('New'),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _DateFieldTile(
                                  label: 'Issue date',
                                  dateText: AppFormatters.date(_issueDate),
                                  onTap: () => _pickDate(isIssueDate: true),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DateFieldTile(
                                  label: 'Due date',
                                  dateText: AppFormatters.date(_dueDate),
                                  onTap: () => _pickDate(isIssueDate: false),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Line Items Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Line items',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              TextButton.icon(
                                onPressed: _addLineRow,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Add item'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (int i = 0; i < _lineItems.length; i++) ...[
                            if (i > 0) ...[
                              const SizedBox(height: 14),
                              const Divider(),
                              const SizedBox(height: 14),
                            ],
                            _buildLineItemEditor(
                              index: i,
                              row: _lineItems[i],
                              currencySymbol: currencySymbol,
                              canRemove: _lineItems.length > 1,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Live Totals & Notes Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Summary and adjustments',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _discountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: const TextStyle(
                                    fontFeatures: AppTheme.tabularNums,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Discount ($currencySymbol)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _taxRateController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: const TextStyle(
                                    fontFeatures: AppTheme.tabularNums,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Tax rate (%)',
                                    suffixText: '%',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: 'Subtotal',
                                  value: AppFormatters.currency(
                                    liveTotals.subtotal,
                                    symbol: currencySymbol,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Discount',
                                  value:
                                      '-${AppFormatters.currency(liveTotals.discount, symbol: currencySymbol)}',
                                ),
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label:
                                      'Tax (${AppFormatters.percent(liveTotals.taxRate)})',
                                  value: AppFormatters.currency(
                                    liveTotals.taxAmount,
                                    symbol: currencySymbol,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(),
                                ),
                                _SummaryRow(
                                  label: 'Grand total',
                                  value: AppFormatters.currency(
                                    liveTotals.grandTotal,
                                    symbol: currencySymbol,
                                  ),
                                  isEmphasized: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _notesController,
                            minLines: 2,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Notes or payment terms',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _saveInvoice,
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: Text(
                              _isEditing ? 'Update invoice' : 'Save invoice',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLineItemEditor({
    required int index,
    required _EditableLineItem row,
    required String currencySymbol,
    required bool canRemove,
  }) {
    final lineTotal = row.toDomainItem().lineTotal;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: row.descriptionController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Item ${index + 1} description *',
                  hintText: 'e.g. 300 GSM Art Card Printing',
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Enter item description'
                    : null,
              ),
            ),
            if (canRemove) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Remove item ${index + 1}',
                onPressed: () => _removeLineRow(index),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: row.quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(fontFeatures: AppTheme.tabularNums),
                decoration: const InputDecoration(labelText: 'Qty *'),
                validator: (val) {
                  final parsed = double.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed <= 0) return '> 0';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: row.unitPriceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(fontFeatures: AppTheme.tabularNums),
                decoration: InputDecoration(
                  labelText: 'Unit price ($currencySymbol) *',
                ),
                validator: (val) {
                  final parsed = double.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed < 0) return 'Valid price';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Line total',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.currency(lineTotal, symbol: currencySymbol),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DateFieldTile extends StatelessWidget {
  const _DateFieldTile({
    required this.label,
    required this.dateText,
    required this.onTap,
  });

  final String label;
  final String dateText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          dateText,
          style: TextStyle(
            fontSize: 14.5,
            color: colorScheme.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isEmphasized = false,
  });

  final String label;
  final String value;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isEmphasized ? 15.5 : 13.5,
            fontWeight: isEmphasized ? FontWeight.w700 : FontWeight.w500,
            color: isEmphasized
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isEmphasized ? 17.5 : 14,
            fontWeight: isEmphasized ? FontWeight.w700 : FontWeight.w600,
            color: isEmphasized ? colorScheme.primary : colorScheme.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
