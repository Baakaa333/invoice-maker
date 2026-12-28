import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../domain/entities/client.dart';
import '../providers/client_providers.dart';

class ClientFormScreen extends ConsumerStatefulWidget {
  const ClientFormScreen({
    super.key,
    this.existingClient,
    this.initialPartyType = PartyType.customer,
  });

  final Client? existingClient;
  final PartyType initialPartyType;

  @override
  ConsumerState<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends ConsumerState<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late PartyType _partyType;
  bool _openingIsPayable = false;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _panController;
  late final TextEditingController _openingController;
  late final TextEditingController _addressController;
  bool _isSaving = false;

  bool get _isEditing => widget.existingClient != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existingClient;
    _partyType = c?.partyType ?? widget.initialPartyType;
    final openBal = c?.openingBalance ?? 0.0;
    _openingIsPayable = openBal < 0 ||
        (c == null && widget.initialPartyType == PartyType.supplier);
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _panController = TextEditingController(text: c?.panNumber ?? '');
    _openingController = TextEditingController(
      text: openBal.abs() > 0 ? openBal.abs().toStringAsFixed(2) : '',
    );
    _addressController = TextEditingController(text: c?.address ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _panController.dispose();
    _openingController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _saveParty() async {
    if (!_formKey.currentState!.validate()) return;

    final rawOpening =
        (double.tryParse(_openingController.text.trim()) ?? 0.0).abs();
    final signedOpening = _openingIsPayable ? -rawOpening : rawOpening;

    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(clientsProvider.notifier);
      if (_isEditing) {
        final updated = widget.existingClient!.copyWith(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          panNumber: _panController.text.trim(),
          openingBalance: signedOpening,
          partyType: _partyType,
          address: _addressController.text.trim(),
        );
        await notifier.editClient(updated);
        if (!mounted) return;
        Navigator.of(context).pop(updated.id);
      } else {
        final created = Client(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          panNumber: _panController.text.trim(),
          openingBalance: signedOpening,
          partyType: _partyType,
          address: _addressController.text.trim(),
          createdAt: DateTime.now(),
        );
        final newId = await notifier.addClient(created);
        if (!mounted) return;
        Navigator.of(context).pop(newId);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save party: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit party' : 'Add party (Khata)'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _isSaving ? null : _saveParty,
              child: Text(_isSaving ? 'Saving...' : 'Save party'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<PartyType>(
                          segments: const [
                            ButtonSegment(
                              value: PartyType.customer,
                              icon: Icon(Icons.person_outline_rounded),
                              label: Text('Customer'),
                            ),
                            ButtonSegment(
                              value: PartyType.supplier,
                              icon: Icon(Icons.local_shipping_outlined),
                              label: Text('Supplier'),
                            ),
                          ],
                          selected: {_partyType},
                          onSelectionChanged: (s) {
                            setState(() {
                              _partyType = s.first;
                              if (!_isEditing) {
                                _openingIsPayable =
                                    _partyType == PartyType.supplier;
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Party / business name *',
                            hintText: 'e.g. Himalayan Traders',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter party name.'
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
                                  labelText: 'Phone / WhatsApp',
                                  hintText: '9841000000',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _panController,
                                style: const TextStyle(
                                  fontFeatures: AppTheme.tabularNums,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'PAN / VAT No.',
                                  hintText: '601234567',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _openingController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                style: const TextStyle(
                                  fontFeatures: AppTheme.tabularNums,
                                ),
                                decoration: InputDecoration(
                                  labelText:
                                      'Opening balance (${profile.currencySymbol})',
                                  hintText: '0.00',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<bool>(
                                initialValue: _openingIsPayable,
                                decoration: const InputDecoration(
                                  labelText: 'Balance type',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: false,
                                    child: Text('To Receive'),
                                  ),
                                  DropdownMenuItem(
                                    value: true,
                                    child: Text('To Pay'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _openingIsPayable = val);
                                  }
                                },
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
                            labelText: 'Address',
                            hintText: 'Tole, Municipality, District',
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _saveParty,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: Text(
                            _isEditing ? 'Save changes' : 'Create party',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
