import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/presentation/providers/invoice_providers.dart';
import '../../../ledger/presentation/providers/ledger_providers.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../providers/client_providers.dart';
import 'client_form_screen.dart';
import 'party_khata_screen.dart';

enum _BalanceFilter { all, toReceive, toPay, settled }

class ClientsListScreen extends ConsumerStatefulWidget {
  const ClientsListScreen({super.key});

  @override
  ConsumerState<ClientsListScreen> createState() => _ClientsListScreenState();
}

class _ClientsListScreenState extends ConsumerState<ClientsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  PartyType _selectedTab = PartyType.customer;
  _BalanceFilter _balanceFilter = _BalanceFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPartyForm([Client? client]) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => ClientFormScreen(
          existingClient: client,
          initialPartyType: _selectedTab,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteParty(Client client) async {
    final id = client.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete party?'),
        content: Text('Remove "${client.name}" from your Khata directory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.roseRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(clientsProvider.notifier).removeClient(id);
    } on ClientHasInvoicesException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(clientsProvider);
    final invoices = ref.watch(allInvoicesProvider).valueOrNull ?? const <Invoice>[];
    final metrics = ref.watch(smartDashboardMetricsProvider).valueOrNull;
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final lang = ref.watch(uiPreferencesProvider).language;
    final query = ref.watch(clientSearchQueryProvider);
    final symbol = profile.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    final paidByParty = <int, double>{};
    final dueByParty = <int, double>{};
    for (final inv in invoices) {
      if (inv.isEstimate || inv.status == InvoiceStatus.draft) continue;
      paidByParty[inv.clientId] =
          (paidByParty[inv.clientId] ?? 0.0) + inv.effectivePaid;
      dueByParty[inv.clientId] =
          (dueByParty[inv.clientId] ?? 0.0) + inv.balanceDue;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(
          children: [
            // Customer / Supplier Segmented Switch + Add Party
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: SegmentedButton<PartyType>(
                      segments: [
                        ButtonSegment(
                          value: PartyType.customer,
                          icon: const Icon(Icons.people_outline_rounded),
                          label: Text(AppStrings.customers(lang)),
                        ),
                        ButtonSegment(
                          value: PartyType.supplier,
                          icon: const Icon(Icons.local_shipping_outlined),
                          label: Text(AppStrings.suppliers(lang)),
                        ),
                      ],
                      selected: {_selectedTab},
                      onSelectionChanged: (s) =>
                          setState(() => _selectedTab = s.first),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () => _openPartyForm(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(AppStrings.addParty(lang)),
                  ),
                ],
              ),
            ),

            // Search + Balance Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (v) =>
                        ref.read(clientSearchQueryProvider.notifier).state = v,
                    decoration: InputDecoration(
                      labelText: 'Search ${_selectedTab.label.toLowerCase()}s',
                      hintText: 'Name, phone, or PAN',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(clientSearchQueryProvider.notifier)
                                    .state = '';
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _balanceFilter == _BalanceFilter.all,
                          onSelected: (_) => setState(
                            () => _balanceFilter = _BalanceFilter.all,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('To Receive'),
                          selected: _balanceFilter == _BalanceFilter.toReceive,
                          onSelected: (_) => setState(
                            () => _balanceFilter = _BalanceFilter.toReceive,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('To Pay'),
                          selected: _balanceFilter == _BalanceFilter.toPay,
                          onSelected: (_) => setState(
                            () => _balanceFilter = _BalanceFilter.toPay,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Settled'),
                          selected: _balanceFilter == _BalanceFilter.settled,
                          onSelected: (_) => setState(
                            () => _balanceFilter = _BalanceFilter.settled,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),

            // Party List
            Expanded(
              child: clientsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (allClients) {
                  final filtered = allClients.where((c) {
                    if (c.partyType != _selectedTab) return false;
                    final bal = metrics?.partyBalances[c.id ?? -1] ??
                        c.openingBalance;
                    return switch (_balanceFilter) {
                      _BalanceFilter.all => true,
                      _BalanceFilter.toReceive => bal > 0.01,
                      _BalanceFilter.toPay => bal < -0.01,
                      _BalanceFilter.settled => bal.abs() <= 0.01,
                    };
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.account_box_outlined,
                              size: 44,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No ${_selectedTab.label.toLowerCase()}s found',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Add your ${_selectedTab.label.toLowerCase()}s to track running Khata balances and send payment reminders.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _openPartyForm(),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text('Add ${_selectedTab.label}'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final party = filtered[index];
                      final partyId = party.id ?? -1;
                      final bal = metrics?.partyBalances[partyId] ??
                          party.openingBalance;
                      final partyPaid = paidByParty[partyId] ?? 0.0;
                      final partyDue = dueByParty[partyId] ?? 0.0;
                      final hasInvoices = partyPaid > 0.01 || partyDue > 0.01;
                      final isRec = bal > 0.01;
                      final isPay = bal < -0.01;
                      final balColor = isRec
                          ? AppTheme.emeraldGreen
                          : (isPay
                              ? AppTheme.roseRed
                              : colorScheme.onSurfaceVariant);

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: party.id == null
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PartyKhataScreen(
                                        partyId: party.id!,
                                      ),
                                    ),
                                  );
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 21,
                                  backgroundColor: colorScheme.primary
                                      .withValues(alpha: 0.1),
                                  foregroundColor: colorScheme.primary,
                                  child: Text(
                                    party.name.characters.first.toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        party.name,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          if (party.phone != null &&
                                              party.phone!.isNotEmpty)
                                            party.phone!,
                                          if (party.panNumber != null &&
                                              party.panNumber!.isNotEmpty)
                                            'PAN: ${party.panNumber}',
                                          if (party.address != null &&
                                              party.address!.isNotEmpty)
                                            party.address!,
                                        ].join('  •  '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.currency(
                                        bal.abs(),
                                        symbol: symbol,
                                      ),
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: balColor,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                    Text(
                                      isRec
                                          ? (partyDue > 0.01
                                              ? 'Due (To Receive)'
                                              : 'To Receive')
                                          : (isPay ? 'To Pay' : 'Settled'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: balColor,
                                      ),
                                    ),
                                    if (hasInvoices) ...[
                                      const SizedBox(height: 3),
                                      Wrap(
                                        alignment: WrapAlignment.end,
                                        spacing: 6,
                                        runSpacing: 2,
                                        children: [
                                          if (partyPaid > 0.01)
                                            Text(
                                              'Paid: ${AppFormatters.currency(partyPaid, symbol: symbol)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.emeraldGreen,
                                                fontFeatures:
                                                    AppTheme.tabularNums,
                                              ),
                                            ),
                                          if (partyDue > 0.01)
                                            Text(
                                              'Due: ${AppFormatters.currency(partyDue, symbol: symbol)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.roseRed,
                                                fontFeatures:
                                                    AppTheme.tabularNums,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                                IconButton(
                                  tooltip: 'Set reminder',
                                  onPressed: () => AddReminderDialog.show(
                                    context,
                                    initialTitle: partyDue > 0.01
                                        ? 'Payment due: ${party.name}'
                                        : 'Order / follow up: ${party.name}',
                                    initialCategory: partyDue > 0.01
                                        ? ReminderCategory.party
                                        : ReminderCategory.order,
                                    linkedId: party.id,
                                    initialNotes: partyDue > 0.01
                                        ? 'Due: ${AppFormatters.currency(partyDue, symbol: symbol)}'
                                        : '',
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_outlined,
                                    size: 20,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (action) {
                                    if (action == 'edit') {
                                      _openPartyForm(party);
                                    } else if (action == 'delete') {
                                      _confirmDeleteParty(party);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit party'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete party'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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
