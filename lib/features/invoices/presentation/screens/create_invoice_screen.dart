import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../clients/presentation/screens/client_form_screen.dart';
import '../../../inventory/data/product_repository.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/invoice_item.dart';
import '../providers/invoice_providers.dart';

class _EditableLineItem {
  _EditableLineItem({
    this.productId,
    this.unit = 'pcs',
    String description = '',
    String quantity = '1',
    String unitPrice = '',
    String itemDiscount = '0',
    String imageUrl = '',
  })  : descriptionController = TextEditingController(text: description),
        quantityController = TextEditingController(text: quantity),
        unitPriceController = TextEditingController(text: unitPrice),
        discountController = TextEditingController(text: itemDiscount),
        imageUrlController = TextEditingController(text: imageUrl);

  int? productId;
  String unit;
  final TextEditingController descriptionController;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  final TextEditingController discountController;
  final TextEditingController imageUrlController;

  double get parsedQuantity =>
      double.tryParse(quantityController.text.trim()) ?? 0.0;
  double get parsedUnitPrice =>
      double.tryParse(unitPriceController.text.trim()) ?? 0.0;
  double get parsedDiscount =>
      double.tryParse(discountController.text.trim()) ?? 0.0;

  InvoiceItem toDomainItem() {
    return InvoiceItem.calculated(
      productId: productId,
      description: descriptionController.text.trim(),
      unit: unit,
      quantity: parsedQuantity,
      unitPrice: parsedUnitPrice,
      itemDiscount: parsedDiscount,
      imageUrl: imageUrlController.text.trim(),
    );
  }

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    discountController.dispose();
    imageUrlController.dispose();
  }
}

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({
    super.key,
    this.existingInvoice,
    this.preselectedClientId,
    this.initialDocType = InvoiceDocType.invoice,
  });

  final Invoice? existingInvoice;
  final int? preselectedClientId;
  final InvoiceDocType initialDocType;

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _invoiceNumberController = TextEditingController();
  final _taxRateController = TextEditingController(text: '13');
  final _discountController = TextEditingController(text: '0');
  final _shippingController = TextEditingController(text: '0');
  final _paidAmountController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  final List<_EditableLineItem> _lineItems = [];

  late InvoiceDocType _docType;
  InvoiceTemplate _template = InvoiceTemplate.modern;
  bool _vatEnabled = false;
  int? _selectedClientId;
  late DateTime _issueDate;
  late DateTime _dueDate;
  InvoiceStatus _status = InvoiceStatus.sent;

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
      _docType = existing.docType;
      _template = existing.template;
      _vatEnabled = existing.vatEnabled || existing.taxRate > 0;
      _invoiceNumberController.text = existing.invoiceNumber;
      _selectedClientId = existing.clientId;
      _issueDate = existing.issueDate;
      _dueDate = existing.dueDate;
      _status = existing.status == InvoiceStatus.unpaid
          ? InvoiceStatus.sent
          : existing.status;
      _taxRateController.text = AppFormatters.quantity(
        existing.taxRate > 0 ? existing.taxRate : 13,
      );
      _discountController.text = existing.discount.toStringAsFixed(2);
      _shippingController.text = existing.shippingCharge.toStringAsFixed(2);
      _paidAmountController.text = existing.paidAmount.toStringAsFixed(2);
      _notesController.text = existing.notes ?? '';
      for (final item in existing.items) {
        _addLineRow(
          productId: item.productId,
          unit: item.unit,
          description: item.description,
          quantity: AppFormatters.quantity(item.quantity),
          unitPrice: item.unitPrice.toStringAsFixed(2),
          itemDiscount: item.itemDiscount.toStringAsFixed(2),
          imageUrl: item.imageUrl ?? '',
          rebuild: false,
        );
      }
      if (_lineItems.isEmpty) {
        _addLineRow(rebuild: false);
      }
    } else {
      _docType = widget.initialDocType;
      final now = DateTime.now();
      _issueDate = DateTime(now.year, now.month, now.day);
      _dueDate = _issueDate.add(const Duration(days: 7));
      _selectedClientId = widget.preselectedClientId;
      _addLineRow(rebuild: false);
    }

    _taxRateController.addListener(_onFiguresChanged);
    _discountController.addListener(_onFiguresChanged);
    _shippingController.addListener(_onFiguresChanged);
    _paidAmountController.addListener(_onFiguresChanged);
  }

  @override
  void dispose() {
    _invoiceNumberController.dispose();
    _taxRateController.dispose();
    _discountController.dispose();
    _shippingController.dispose();
    _paidAmountController.dispose();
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
    int? productId,
    String unit = 'pcs',
    String description = '',
    String quantity = '1',
    String unitPrice = '',
    String itemDiscount = '0',
    String imageUrl = '',
    bool rebuild = true,
  }) {
    final row = _EditableLineItem(
      productId: productId,
      unit: unit,
      description: description,
      quantity: quantity,
      unitPrice: unitPrice,
      itemDiscount: itemDiscount,
      imageUrl: imageUrl,
    );
    row.quantityController.addListener(_onFiguresChanged);
    row.unitPriceController.addListener(_onFiguresChanged);
    row.discountController.addListener(_onFiguresChanged);
    row.imageUrlController.addListener(_onFiguresChanged);
    _lineItems.add(row);
    if (rebuild && mounted) setState(() {});
  }

  void _addFromInventoryProduct(Product p) {
    // If first line is blank, populate it instead of appending an extra empty row.
    if (_lineItems.length == 1 &&
        _lineItems.first.descriptionController.text.trim().isEmpty &&
        _lineItems.first.parsedUnitPrice == 0) {
      final first = _lineItems.first;
      first.productId = p.id;
      first.unit = p.unit;
      first.descriptionController.text = p.name;
      first.quantityController.text = '1';
      first.unitPriceController.text = p.sellingPrice.toStringAsFixed(2);
      setState(() {});
      return;
    }
    _addLineRow(
      productId: p.id,
      unit: p.unit,
      description: p.name,
      quantity: '1',
      unitPrice: p.sellingPrice.toStringAsFixed(2),
    );
  }

  void _removeLineRow(int index) {
    if (_lineItems.length <= 1) return;
    final removed = _lineItems.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  InvoiceTotals _computeLiveTotals() {
    final domainItems = _lineItems.map((r) => r.toDomainItem()).toList();
    final taxRate = _vatEnabled
        ? (double.tryParse(_taxRateController.text.trim()) ?? 13.0)
        : 0.0;
    final discount = double.tryParse(_discountController.text.trim()) ?? 0.0;
    final shipping = double.tryParse(_shippingController.text.trim()) ?? 0.0;
    return InvoiceTotals.calculate(
      items: domainItems,
      taxRate: taxRate,
      discount: discount,
      shippingCharge: shipping,
    );
  }

  void _hydrateFromBusinessProfile(BusinessProfile profile) {
    if (_hydratedDefaults) return;
    _hydratedDefaults = true;
    _vatEnabled = profile.vatEnabledByDefault;
    _taxRateController.text = AppFormatters.quantity(
      profile.defaultTaxRate > 0 ? profile.defaultTaxRate : 13,
    );
    _template = InvoiceTemplate.fromDb(profile.defaultTemplate);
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

  Future<void> _saveInvoice({bool saveAsDraft = false}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select or add a party first.')),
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

    final totals = _computeLiveTotals();
    final rawPaid = double.tryParse(_paidAmountController.text.trim()) ?? 0.0;
    final clampedPaid = rawPaid < 0
        ? 0.0
        : (rawPaid > totals.grandTotal ? totals.grandTotal : rawPaid);

    InvoiceStatus resolvedStatus = saveAsDraft ? InvoiceStatus.draft : _status;
    if (!saveAsDraft && _docType == InvoiceDocType.invoice) {
      if (resolvedStatus == InvoiceStatus.paid) {
        // full payment
      } else if (clampedPaid >= totals.grandTotal - 0.01 &&
          totals.grandTotal > 0) {
        resolvedStatus = InvoiceStatus.paid;
      } else if (clampedPaid > 0) {
        resolvedStatus = InvoiceStatus.partial;
      }
    }

    final invoice = Invoice(
      id: widget.existingInvoice?.id,
      invoiceNumber: _invoiceNumberController.text.trim(),
      docType: _docType,
      clientId: _selectedClientId!,
      issueDate: _issueDate,
      dueDate: _dueDate,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      discount: totals.discount,
      shippingCharge: totals.shippingCharge,
      grandTotal: totals.grandTotal,
      paidAmount: resolvedStatus == InvoiceStatus.paid
          ? totals.grandTotal
          : clampedPaid,
      vatEnabled: _vatEnabled,
      template: _template,
      status: resolvedStatus,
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
        SnackBar(content: Text('Could not save document: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(businessProfileProvider);
    final clientsAsync = ref.watch(allClientsProvider);
    final products = ref.watch(allProductsProvider).valueOrNull ?? const [];
    final uiPrefs = ref.watch(uiPreferencesProvider);

    if (!_isEditing) {
      final nextNumberAsync = ref.watch(nextInvoiceNumberProvider);
      nextNumberAsync.whenData((nextNum) {
        if (!_hydratedInvoiceNumber) {
          _hydratedInvoiceNumber = true;
          _invoiceNumberController.text = _docType == InvoiceDocType.estimate
              ? nextNum.replaceFirst(RegExp(r'^[A-Z]+'), 'EST')
              : nextNum;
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
        title: Text(
          _isEditing
              ? 'Edit ${_docType.label.toLowerCase()}'
              : 'New ${_docType.label.toLowerCase()}',
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => _saveInvoice(saveAsDraft: true),
            child: const Text('Save draft'),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _isSaving ? null : _saveInvoice,
              child: Text(_isSaving ? 'Saving...' : 'Save & issue'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Document Type + Header Details
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<InvoiceDocType>(
                            segments: const [
                              ButtonSegment(
                                value: InvoiceDocType.invoice,
                                icon: Icon(Icons.receipt_long_rounded),
                                label: Text('Sales Invoice'),
                              ),
                              ButtonSegment(
                                value: InvoiceDocType.estimate,
                                icon: Icon(Icons.request_quote_outlined),
                                label: Text('Estimate / Quotation'),
                              ),
                            ],
                            selected: {_docType},
                            onSelectionChanged: (s) {
                              final next = s.first;
                              setState(() {
                                _docType = next;
                                if (!_isEditing) {
                                  final cur = _invoiceNumberController.text;
                                  if (next == InvoiceDocType.estimate &&
                                      cur.startsWith('INV-')) {
                                    _invoiceNumberController.text =
                                        cur.replaceFirst('INV-', 'EST-');
                                  } else if (next == InvoiceDocType.invoice &&
                                      cur.startsWith('EST-')) {
                                    _invoiceNumberController.text =
                                        cur.replaceFirst('EST-', 'INV-');
                                  }
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _invoiceNumberController,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: _docType == InvoiceDocType.estimate
                                        ? 'Estimate number *'
                                        : 'Invoice number *',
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
                                  initialValue: InvoiceStatus.displayStatuses
                                          .contains(_status)
                                      ? _status
                                      : InvoiceStatus.sent,
                                  decoration: const InputDecoration(
                                    labelText: 'Status',
                                  ),
                                  items: InvoiceStatus.displayStatuses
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
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<InvoiceTemplate>(
                                  initialValue: _template,
                                  decoration: const InputDecoration(
                                    labelText: 'PDF template',
                                  ),
                                  items: InvoiceTemplate.values
                                      .map(
                                        (t) => DropdownMenuItem(
                                          value: t,
                                          child: Text(t.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _template = val);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          clientsAsync.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (e, _) => Text('Error loading parties: $e'),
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
                                        labelText: 'Party / customer *',
                                        hintText: 'Select party',
                                      ),
                                      items: clients
                                          .where((c) => c.id != null)
                                          .map(
                                            (c) => DropdownMenuItem<int>(
                                              value: c.id!,
                                              child: Text(
                                                '${c.name}${c.panNumber != null && c.panNumber!.isNotEmpty ? ' (PAN: ${c.panNumber})' : ''}',
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) => setState(
                                        () => _selectedClientId = val,
                                      ),
                                      validator: (val) => val == null
                                          ? 'Select a party'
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
                                    label: const Text('New party'),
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
                                  label: 'Issue date (BS / AD)',
                                  dateText: BsDateConverter.formatDate(
                                    _issueDate,
                                    mode: uiPrefs.calendarMode,
                                    nepali: uiPrefs.isNepali,
                                  ),
                                  onTap: () => _pickDate(isIssueDate: true),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DateFieldTile(
                                  label: _docType == InvoiceDocType.estimate
                                      ? 'Valid until (BS / AD)'
                                      : 'Due date (BS / AD)',
                                  dateText: BsDateConverter.formatDate(
                                    _dueDate,
                                    mode: uiPrefs.calendarMode,
                                    nepali: uiPrefs.isNepali,
                                  ),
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

                  // Line Items + Inventory Quick Picker
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Text(
                                'Line items',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (products.isNotEmpty)
                                    PopupMenuButton<Product>(
                                      tooltip: 'Pick from inventory',
                                      onSelected: _addFromInventoryProduct,
                                      itemBuilder: (_) => products
                                          .map(
                                            (p) => PopupMenuItem(
                                              value: p,
                                              child: Text(
                                                '${p.name} — ${AppFormatters.currency(p.sellingPrice, symbol: currencySymbol)} (${AppFormatters.quantity(p.stockQty)} ${p.unit})',
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      child: IgnorePointer(
                                        child: OutlinedButton.icon(
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.inventory_2_outlined,
                                            size: 17,
                                          ),
                                          label: const Text('Pick from stock'),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _addLineRow,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Add custom row'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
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

                  // PAN/VAT 13% Toggle, Discounts, Shipping & Live Totals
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
                                'VAT (13%), discounts & totals',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '13% VAT / Tax',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: _vatEnabled,
                                    onChanged: (v) => setState(() {
                                      _vatEnabled = v;
                                      if (v &&
                                          (double.tryParse(
                                                    _taxRateController.text,
                                                  ) ??
                                                  0) ==
                                              0) {
                                        _taxRateController.text = '13';
                                      }
                                    }),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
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
                                    labelText:
                                        'Bill discount ($currencySymbol)',
                                  ),
                                ),
                              ),
                              if (_vatEnabled) ...[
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
                                      labelText: 'VAT rate (%)',
                                      suffixText: '%',
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _shippingController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: const TextStyle(
                                    fontFeatures: AppTheme.tabularNums,
                                  ),
                                  decoration: InputDecoration(
                                    labelText:
                                        'Shipping / extra ($currencySymbol)',
                                  ),
                                ),
                              ),
                              if (_docType == InvoiceDocType.invoice) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _paidAmountController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    style: const TextStyle(
                                      fontFeatures: AppTheme.tabularNums,
                                    ),
                                    decoration: InputDecoration(
                                      labelText:
                                          'Received now ($currencySymbol)',
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: 'Subtotal (after item discounts)',
                                  value: AppFormatters.currency(
                                    liveTotals.subtotal,
                                    symbol: currencySymbol,
                                  ),
                                ),
                                if (liveTotals.discount > 0) ...[
                                  const SizedBox(height: 6),
                                  _SummaryRow(
                                    label: 'Bill discount',
                                    value:
                                        '-${AppFormatters.currency(liveTotals.discount, symbol: currencySymbol)}',
                                  ),
                                ],
                                if (_vatEnabled) ...[
                                  const SizedBox(height: 6),
                                  _SummaryRow(
                                    label:
                                        'VAT (${AppFormatters.percent(liveTotals.taxRate)})',
                                    value: AppFormatters.currency(
                                      liveTotals.taxAmount,
                                      symbol: currencySymbol,
                                    ),
                                  ),
                                ],
                                if (liveTotals.shippingCharge > 0) ...[
                                  const SizedBox(height: 6),
                                  _SummaryRow(
                                    label: 'Shipping / additional charges',
                                    value: AppFormatters.currency(
                                      liveTotals.shippingCharge,
                                      symbol: currencySymbol,
                                    ),
                                  ),
                                ],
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
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Notes or payment terms',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _saveInvoice,
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: Text(
                              _isEditing
                                  ? 'Update ${_docType.label.toLowerCase()}'
                                  : 'Save ${_docType.label.toLowerCase()}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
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
              flex: 4,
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
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: DropdownButtonFormField<String>(
                initialValue: Product.standardUnits.contains(row.unit)
                    ? row.unit
                    : 'pcs',
                decoration: const InputDecoration(labelText: 'Unit'),
                items: Product.standardUnits
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => row.unit = v);
                },
              ),
            ),
            if (canRemove) ...[
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Remove item ${index + 1}',
                onPressed: () => _removeLineRow(index),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.roseRed,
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
                  labelText: 'Rate ($currencySymbol) *',
                ),
                validator: (val) {
                  final parsed = double.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed < 0) return 'Valid rate';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: row.discountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(fontFeatures: AppTheme.tabularNums),
                decoration: const InputDecoration(labelText: 'Item disc.'),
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
        const SizedBox(height: 10),
        _buildImageUrlRow(row),
      ],
    );
  }

  Widget _buildImageUrlRow(_EditableLineItem row) {
    final url = row.imageUrlController.text.trim();
    final isHttp = url.startsWith('http://') || url.startsWith('https://');
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: isHttp
              ? Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.broken_image_outlined,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              : Icon(
                  Icons.image_outlined,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: row.imageUrlController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Image URL (optional)',
              hintText: 'https://example.com/item-photo.jpg',
              prefixIcon: const Icon(Icons.link_rounded, size: 18),
              suffixIcon: url.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear image URL',
                      onPressed: () => row.imageUrlController.clear(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
            validator: (val) {
              final trimmed = val?.trim() ?? '';
              if (trimmed.isEmpty) return null;
              final uri = Uri.tryParse(trimmed);
              if (uri == null ||
                  !(uri.scheme == 'http' || uri.scheme == 'https') ||
                  uri.host.isEmpty) {
                return 'Enter a valid http:// or https:// image URL';
              }
              return null;
            },
          ),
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
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          dateText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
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
            fontSize: isEmphasized ? 18 : 14,
            fontWeight: isEmphasized ? FontWeight.w800 : FontWeight.w600,
            color: isEmphasized ? colorScheme.primary : colorScheme.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
