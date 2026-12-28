import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../invoices/domain/entities/invoice.dart';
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
  final _panController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _currencyController = TextEditingController();
  final _taxRateController = TextEditingController();
  final _prefixController = TextEditingController();
  final _qrController = TextEditingController();
  final _openingCashController = TextEditingController();
  final _notesController = TextEditingController();

  bool _vatEnabledByDefault = false;
  String _defaultTemplate = 'MODERN';
  String _signatureBase64 = '';
  String _logoBase64 = '';

  bool _initialized = false;
  bool _isSaving = false;
  bool _isExportingDb = false;
  String? _lastBackupPath;

  static const List<String> _commonCurrencies = ['Rs.', 'NPR', '₹', r'$', '€'];

  @override
  void dispose() {
    _nameController.dispose();
    _panController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _currencyController.dispose();
    _taxRateController.dispose();
    _prefixController.dispose();
    _qrController.dispose();
    _openingCashController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _hydrateOnce(BusinessProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = profile.businessName;
    _panController.text = profile.panNumber;
    _emailController.text = profile.email;
    _phoneController.text = profile.phone;
    _addressController.text = profile.address;
    _currencyController.text = profile.currencySymbol;
    _vatEnabledByDefault = profile.vatEnabledByDefault;
    _taxRateController.text = profile.defaultTaxRate.toString();
    _prefixController.text = profile.invoicePrefix;
    _qrController.text = profile.paymentQrData;
    _openingCashController.text =
        profile.openingCashBalance.toStringAsFixed(0);
    _notesController.text = profile.defaultNotes;
    _defaultTemplate = profile.defaultTemplate;
    _signatureBase64 = profile.signatureBase64;
    _logoBase64 = profile.logoBase64;
  }

  Future<void> _openSignaturePad() async {
    final drawnBase64 = await showDialog<String>(
      context: context,
      builder: (_) => const _DigitalSignaturePadDialog(),
    );
    if (drawnBase64 != null && mounted) {
      setState(() => _signatureBase64 = drawnBase64);
    }
  }

  Future<void> _generateMonogramLogo() async {
    final name = _nameController.text.trim().isEmpty
        ? 'AC'
        : _nameController.text.trim();
    final parts = name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(160, 160);
    final paint = Paint()..color = AppTheme.primaryIndigo;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(32)),
      paint,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 64,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
    );
    final picture = recorder.endRecording();
    final img = await picture.toImage(160, 160);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null && mounted) {
      setState(() {
        _logoBase64 = base64Encode(byteData.buffer.asUint8List());
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final profile = BusinessProfile(
        businessName: _nameController.text.trim(),
        panNumber: _panController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        currencySymbol: _currencyController.text.trim().isEmpty
            ? 'Rs.'
            : _currencyController.text.trim(),
        vatEnabledByDefault: _vatEnabledByDefault,
        defaultTaxRate:
            double.tryParse(_taxRateController.text.trim()) ?? 13.0,
        invoicePrefix: _prefixController.text.trim().isEmpty
            ? 'INV'
            : _prefixController.text.trim().toUpperCase(),
        paymentQrData: _qrController.text.trim(),
        openingCashBalance:
            double.tryParse(_openingCashController.text.trim()) ?? 0.0,
        defaultNotes: _notesController.text.trim(),
        defaultTemplate: _defaultTemplate,
        signatureBase64: _signatureBase64,
        logoBase64: _logoBase64,
      );
      await ref.read(businessProfileProvider.notifier).save(profile);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business settings saved.')),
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
            content: Text('Backup exported to ${result.savedFilePath}'),
          ),
        );
      }
      ref.invalidate(databaseStatsProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e')),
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
        title: const Text('Business Settings'),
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
                constraints: const BoxConstraints(maxWidth: 820),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Business Identity & PAN/VAT
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Business identity & PAN / VAT',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                          labelText: 'Business name *',
                                          prefixIcon:
                                              Icon(Icons.storefront_outlined),
                                        ),
                                        validator: (val) =>
                                            (val == null || val.trim().isEmpty)
                                                ? 'Enter your business name.'
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller: _panController,
                                        style: const TextStyle(
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'PAN / VAT No.',
                                          hintText: 'e.g. 609812345',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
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
                                  decoration: const InputDecoration(
                                    labelText: 'Business address',
                                    hintText: 'New Road, Kathmandu, Nepal',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Currency, VAT 13%, Template & Cash Opening
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Billing, NPR currency & PDF template',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 14),
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'Enable 13% VAT on new invoices by default',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: const Text(
                                    'Can also be toggled individually on every invoice.',
                                  ),
                                  value: _vatEnabledByDefault,
                                  onChanged: (val) => setState(() {
                                    _vatEnabledByDefault = val;
                                    if (val &&
                                        (double.tryParse(
                                                  _taxRateController.text,
                                                ) ??
                                                0) ==
                                            0) {
                                      _taxRateController.text = '13';
                                    }
                                  }),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _currencyController,
                                        onChanged: (_) => setState(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Currency (NPR)',
                                          hintText: 'Rs.',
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
                                          labelText: 'VAT / Tax (%)',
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: InvoiceTemplate.values
                                                .any((t) =>
                                                    t.dbValue ==
                                                    _defaultTemplate)
                                            ? _defaultTemplate
                                            : 'MODERN',
                                        decoration: const InputDecoration(
                                          labelText: 'Default PDF template',
                                        ),
                                        items: InvoiceTemplate.values
                                            .map(
                                              (t) => DropdownMenuItem(
                                                value: t.dbValue,
                                                child: Text(t.label),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(
                                              () => _defaultTemplate = val,
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _openingCashController,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        style: const TextStyle(
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Opening cash / bank',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _qrController,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Fonepay / eSewa / Khalti QR details',
                                    hintText:
                                        'e.g. eSewa: 9841000000 (Arish Craft Studio)',
                                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                                  ),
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
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Logo & Digital Signature Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Business logo & digital signature',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color:
                                              colorScheme.surfaceContainerLow,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          children: [
                                            if (_logoBase64.isNotEmpty)
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.memory(
                                                  base64Decode(_logoBase64),
                                                  height: 54,
                                                  width: 54,
                                                  fit: BoxFit.contain,
                                                ),
                                              )
                                            else
                                              const Icon(
                                                Icons.shield_outlined,
                                                size: 40,
                                              ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              children: [
                                                OutlinedButton(
                                                  onPressed:
                                                      _generateMonogramLogo,
                                                  child: const Text(
                                                    'Generate brand mark',
                                                  ),
                                                ),
                                                if (_logoBase64.isNotEmpty)
                                                  TextButton(
                                                    onPressed: () => setState(
                                                      () => _logoBase64 = '',
                                                    ),
                                                    child: const Text('Clear'),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color:
                                              colorScheme.surfaceContainerLow,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          children: [
                                            if (_signatureBase64.isNotEmpty)
                                              Image.memory(
                                                base64Decode(_signatureBase64),
                                                height: 54,
                                                fit: BoxFit.contain,
                                              )
                                            else
                                              const Icon(
                                                Icons.draw_outlined,
                                                size: 40,
                                              ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              children: [
                                                OutlinedButton(
                                                  onPressed: _openSignaturePad,
                                                  child: const Text(
                                                    'Draw signature',
                                                  ),
                                                ),
                                                if (_signatureBase64.isNotEmpty)
                                                  TextButton(
                                                    onPressed: () => setState(
                                                      () =>
                                                          _signatureBase64 = '',
                                                    ),
                                                    child: const Text('Clear'),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Database Backup Card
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
                                      'Offline database backup',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                dbStatsAsync.when(
                                  loading: () => const SizedBox.shrink(),
                                  error: (_, __) => const SizedBox.shrink(),
                                  data: (stats) => Text(
                                    '${stats.path}  •  ${_formatBytes(stats.bytes)}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontFamily: 'monospace',
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                if (_lastBackupPath != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Saved: $_lastBackupPath',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.emeraldGreen,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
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
                                            : 'Download backup',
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
                                      label: const Text('Share backup'),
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
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DigitalSignaturePadDialog extends StatefulWidget {
  const _DigitalSignaturePadDialog();

  @override
  State<_DigitalSignaturePadDialog> createState() =>
      _DigitalSignaturePadDialogState();
}

class _DigitalSignaturePadDialogState extends State<_DigitalSignaturePadDialog> {
  final List<List<Offset>> _strokes = [];

  Future<void> _exportPng() async {
    if (_strokes.isEmpty) {
      Navigator.of(context).pop('');
      return;
    }
    const width = 360.0;
    const height = 140.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in _strokes) {
      for (int i = 0; i < stroke.length - 1; i++) {
        canvas.drawLine(stroke[i], stroke[i + 1], paint);
      }
    }
    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted || bytes == null) return;
    Navigator.of(context).pop(base64Encode(bytes.buffer.asUint8List()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Draw authorized signature'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 360,
            height: 140,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: GestureDetector(
              onPanStart: (d) => setState(() {
                _strokes.add([d.localPosition]);
              }),
              onPanUpdate: (d) => setState(() {
                _strokes.last.add(d.localPosition);
              }),
              child: CustomPaint(
                painter: _SignatureStrokePainter(_strokes),
                size: const Size(360, 140),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => setState(_strokes.clear),
          child: const Text('Clear'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _exportPng,
          child: const Text('Use signature'),
        ),
      ],
    );
  }
}

class _SignatureStrokePainter extends CustomPainter {
  const _SignatureStrokePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final stroke in strokes) {
      for (int i = 0; i < stroke.length - 1; i++) {
        canvas.drawLine(stroke[i], stroke[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureStrokePainter oldDelegate) => true;
}
