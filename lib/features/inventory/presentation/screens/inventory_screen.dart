import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../data/product_repository.dart';
import '../providers/inventory_providers.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openProductDialog([Product? existing]) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ProductFormDialog(existingProduct: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final allProducts = ref.watch(allProductsProvider).valueOrNull ?? const [];
    final lowOnly = ref.watch(productLowStockOnlyProvider);
    final query = ref.watch(productSearchQueryProvider);
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final symbol = profile.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    final totalStockCost =
        allProducts.fold<double>(0.0, (s, p) => s + p.stockCostValue);
    final totalStockSale =
        allProducts.fold<double>(0.0, (s, p) => s + p.stockSaleValue);
    final lowCount = allProducts.where((p) => p.isLowStock).length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: Column(
          children: [
            // Valuation KPI Strip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 20,
                    runSpacing: 12,
                    children: [
                      _StockStat(
                        label: 'Total products',
                        value: '${allProducts.length}',
                      ),
                      _StockStat(
                        label: 'Stock value (cost)',
                        value: AppFormatters.currency(
                          totalStockCost,
                          symbol: symbol,
                        ),
                      ),
                      _StockStat(
                        label: 'Stock value (selling)',
                        value: AppFormatters.currency(
                          totalStockSale,
                          symbol: symbol,
                        ),
                        color: AppTheme.emeraldGreen,
                      ),
                      _StockStat(
                        label: 'Low stock items',
                        value: '$lowCount',
                        color: lowCount > 0 ? AppTheme.roseRed : null,
                      ),
                      FilledButton.icon(
                        onPressed: () => _openProductDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add item'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Search & Low-Stock Filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => ref
                          .read(productSearchQueryProvider.notifier)
                          .state = v,
                      decoration: InputDecoration(
                        labelText: 'Search inventory by name or SKU',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(productSearchQueryProvider.notifier)
                                      .state = '';
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilterChip(
                    label: Text('Low stock ($lowCount)'),
                    selected: lowOnly,
                    onSelected: (v) => ref
                        .read(productLowStockOnlyProvider.notifier)
                        .state = v,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Product List
            Expanded(
              child: productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (products) {
                  if (products.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 44,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No inventory items found',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Add products with SKU, purchase/selling price, and stock units. Stock automatically deducts when invoiced.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _openProductDialog(),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add first product'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = products[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (item.sku.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme
                                                  .surfaceContainerLow,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              item.sku,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontFamily: 'monospace',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Buy: ${AppFormatters.currency(item.purchasePrice, symbol: symbol)}  •  Sell: ${AppFormatters.currency(item.sellingPrice, symbol: symbol)} / ${item.unit}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: colorScheme.onSurfaceVariant,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Decrease stock by 1',
                                    onPressed: item.id == null
                                        ? null
                                        : () => ref
                                            .read(productsProvider.notifier)
                                            .adjustStock(item.id!, -1),
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 20,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isLowStock
                                          ? AppTheme.roseSoft
                                          : AppTheme.emeraldSoft,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${AppFormatters.quantity(item.stockQty)} ${item.unit}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: item.isLowStock
                                            ? AppTheme.roseRed
                                            : AppTheme.emeraldGreen,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Increase stock by 1',
                                    onPressed: item.id == null
                                        ? null
                                        : () => ref
                                            .read(productsProvider.notifier)
                                            .adjustStock(item.id!, 1),
                                    icon: const Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 20,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Set restock reminder',
                                    onPressed: () => AddReminderDialog.show(
                                      context,
                                      initialTitle: 'Restock ${item.name}',
                                      initialCategory:
                                          ReminderCategory.inventory,
                                      linkedId: item.id,
                                      initialNotes:
                                          'Current stock: ${AppFormatters.quantity(item.stockQty)} ${item.unit}',
                                    ),
                                    icon: const Icon(
                                      Icons.notifications_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit product',
                                    onPressed: () => _openProductDialog(item),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete product',
                                    onPressed: item.id == null
                                        ? null
                                        : () => ref
                                            .read(productsProvider.notifier)
                                            .removeProduct(item.id!),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppTheme.roseRed,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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

class ProductFormDialog extends ConsumerStatefulWidget {
  const ProductFormDialog({super.key, this.existingProduct});

  final Product? existingProduct;

  @override
  ConsumerState<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _buyController;
  late final TextEditingController _sellController;
  late final TextEditingController _stockController;
  late final TextEditingController _alertController;
  late String _unit;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _buyController = TextEditingController(
      text: p != null ? p.purchasePrice.toStringAsFixed(2) : '',
    );
    _sellController = TextEditingController(
      text: p != null ? p.sellingPrice.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: p != null ? AppFormatters.quantity(p.stockQty) : '0',
    );
    _alertController = TextEditingController(
      text: p != null ? AppFormatters.quantity(p.lowStockThreshold) : '5',
    );
    _unit = p?.unit ?? 'pcs';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _buyController.dispose();
    _sellController.dispose();
    _stockController.dispose();
    _alertController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final product = Product(
      id: widget.existingProduct?.id,
      name: _nameController.text.trim(),
      sku: _skuController.text.trim(),
      unit: _unit,
      purchasePrice: double.tryParse(_buyController.text.trim()) ?? 0.0,
      sellingPrice: double.tryParse(_sellController.text.trim()) ?? 0.0,
      stockQty: double.tryParse(_stockController.text.trim()) ?? 0.0,
      lowStockThreshold: double.tryParse(_alertController.text.trim()) ?? 5.0,
      createdAt: widget.existingProduct?.createdAt ?? DateTime.now(),
    );

    if (widget.existingProduct != null) {
      await ref.read(productsProvider.notifier).editProduct(product);
    } else {
      await ref.read(productsProvider.notifier).addProduct(product);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existingProduct != null ? 'Edit product' : 'New inventory item',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product name *',
                    hintText: 'e.g. A4 80 GSM Copy Paper',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _skuController,
                        style: const TextStyle(fontFamily: 'monospace'),
                        decoration: const InputDecoration(
                          labelText: 'SKU / code',
                          hintText: 'PAP-A4-80',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: Product.standardUnits.contains(_unit)
                            ? _unit
                            : 'pcs',
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: Product.standardUnits
                            .map(
                              (u) => DropdownMenuItem(value: u, child: Text(u)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _buyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Purchase price',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _sellController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Selling price *',
                        ),
                        validator: (v) =>
                            (double.tryParse(v?.trim() ?? '') == null)
                                ? 'Required'
                                : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Current stock',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _alertController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Low-stock alert at',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save item'),
        ),
      ],
    );
  }
}

class _StockStat extends StatelessWidget {
  const _StockStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: color ?? cs.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
