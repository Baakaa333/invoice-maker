import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/business_profile.dart';
import '../providers/business_profile_providers.dart';

class BusinessSettingsScreen extends ConsumerStatefulWidget {
  const BusinessSettingsScreen({super.key});

  @override
  ConsumerState<BusinessSettingsScreen> createState() =>
      _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState
    extends ConsumerState<BusinessSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _currencyController = TextEditingController();
  final _taxRateController = TextEditingController();
  final _prefixController = TextEditingController();
  final _notesController = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  bool _isExportingDb = false;
  String? _lastBackupPath;

  static const List<String> _commonCurrencies = ['₹', 'Rs.', '\$', '€', '£'];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _currencyController.dispose();
    _taxRateController.dispose();
    _prefixController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _hydrateOnce(BusinessProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = profile.businessName;
    _emailController.text = profile.email;
    _phoneController.text = profile.phone;
    _addressController.text = profile.address;
    _currencyController.text = profile.currencySymbol;
    _taxRateController.text = profile.defaultTaxRate.toString();
    _prefixController.text = profile.invoicePrefix;
    _notesController.text = profile.defaultNotes;
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final profile = BusinessProfile(
        businessName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        currencySymbol: _currencyController.text.trim().isEmpty
            ? '₹'
            : _currencyController.text.trim(),
        defaultTaxRate:
            double.tryParse(_taxRateController.text.trim()) ?? 0.0,
        invoicePrefix: _prefixController.text.trim().isEmpty
            ? 'INV'
            : _prefixController.text.trim().toUpperCase(),
        defaultNotes: _notesController.text.trim(),
      );
      await ref.read(businessProfileProvider.notifier).save(profile);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business profile saved on device.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save settings: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _exportRawDatabase({required bool openShareSheet}) async {
    setState(() => _isExportingDb = true);
    try {
      final service = ref.read(databaseBackupServiceProvider);
      if (openShareSheet) {
        await service.shareRawDatabaseFile();
      } else {
        final result = await service.exportDatabaseToDeviceStorage();
        setState(() => _lastBackupPath = result.savedFilePath);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database exported to ${result.savedFilePath}'),
          ),
        );
      }
      ref.invalidate(databaseStatsProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Database backup failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExportingDb = false);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(businessProfileProvider);
    final dbStatsAsync = ref.watch(databaseStatsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _isSaving ? null : _saveSettings,
              child: Text(_isSaving ? 'Saving...' : 'Save settings'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading settings: $err')),
          data: (profile) {
            _hydrateOnce(profile);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Business Profile Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Business profile',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Printed on offline A4 PDF invoices and stored locally via SharedPreferences.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                TextFormField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Business name *',
                                    prefixIcon: Icon(Icons.storefront_outlined),
                                  ),
                                  validator: (val) =>
                                      (val == null || val.trim().isEmpty)
                                          ? 'Enter your business name.'
                                          : null,
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          labelText: 'Phone',
                                          prefixIcon:
                                              Icon(Icons.phone_outlined),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _emailController,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          labelText: 'Email',
                                          prefixIcon:
                                              Icon(Icons.mail_outline_rounded),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _addressController,
                                  minLines: 2,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText: 'Business address',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Invoice defaults',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _currencyController,
                                        onChanged: (_) => setState(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Currency symbol',
                                          hintText: '₹',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _taxRateController,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        style: const TextStyle(
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Default tax (%)',
                                          suffixText: '%',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _prefixController,
                                        textCapitalization:
                                            TextCapitalization.characters,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Invoice prefix',
                                          hintText: 'INV',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _commonCurrencies.map((sym) {
                                    final selected =
                                        _currencyController.text.trim() == sym;
                                    return ChoiceChip(
                                      label: Text(sym),
                                      selected: selected,
                                      onSelected: (_) {
                                        setState(() {
                                          _currencyController.text = sym;
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _notesController,
                                  minLines: 2,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText: 'Default invoice notes',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: _isSaving ? null : _saveSettings,
                                  icon:
                                      const Icon(Icons.check_rounded, size: 18),
                                  label: const Text('Save settings'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Local SQLite Backup Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.storage_rounded,
                                    size: 20,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Local SQLite database backup',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Export a copy of the raw on-device SQLite .db file so your clients and invoices remain backed up offline.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              dbStatsAsync.when(
                                loading: () => const SizedBox.shrink(),
                                error: (_, __) => const SizedBox.shrink(),
                                data: (stats) => Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Database size: ${_formatBytes(stats.bytes)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      SelectableText(
                                        stats.path,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontFamily: 'monospace',
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_lastBackupPath != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: SelectableText(
                                    'Last saved backup:\n$_lastBackupPath',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _isExportingDb
                                        ? null
                                        : () => _exportRawDatabase(
                                              openShareSheet: false,
                                            ),
                                    icon: const Icon(
                                      Icons.download_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _isExportingDb
                                          ? 'Exporting...'
                                          : 'Export .db to device storage',
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _isExportingDb
                                        ? null
                                        : () => _exportRawDatabase(
                                              openShareSheet: true,
                                            ),
                                    icon: const Icon(
                                      Icons.ios_share_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Save / share .db file'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
