import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../invoices/presentation/screens/create_invoice_screen.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../providers/client_providers.dart';
import 'client_form_screen.dart';

class ClientsListScreen extends ConsumerStatefulWidget {
  const ClientsListScreen({super.key});

  @override
  ConsumerState<ClientsListScreen> createState() => _ClientsListScreenState();
}

class _ClientsListScreenState extends ConsumerState<ClientsListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openClientForm([Client? client]) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => ClientFormScreen(existingClient: client),
      ),
    );
  }

  Future<void> _confirmDeleteClient(Client client) async {
    final id = client.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete client?'),
        content: Text(
          'Remove "${client.name}" from your offline directory? Clients with existing invoices cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete client'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(clientsProvider.notifier).removeClient(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${client.name}".')),
      );
    } on ClientHasInvoicesException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete client: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(clientsProvider);
    final query = ref.watch(clientSearchQueryProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clients'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openClientForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New client'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      ref.read(clientSearchQueryProvider.notifier).state = value;
                    },
                    decoration: InputDecoration(
                      labelText: 'Search clients',
                      hintText: 'Filter by name, phone, or email',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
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
                ),
                Expanded(
                  child: clientsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (err, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 36,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text('Failed to load clients: $err'),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => ref.invalidate(clientsProvider),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (clients) {
                      if (clients.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.people_outline_rounded,
                                  size: 44,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  query.trim().isNotEmpty
                                      ? 'No clients match "$query"'
                                      : 'No clients saved yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  query.trim().isNotEmpty
                                      ? 'Try a different search term or add a new client.'
                                      : 'Add your first client to start creating offline invoices.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: () => _openClientForm(),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add first client'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: clients.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final client = clients[index];
                          final subtitleParts = <String>[
                            if (client.phone != null &&
                                client.phone!.isNotEmpty)
                              client.phone!,
                            if (client.email != null &&
                                client.email!.isNotEmpty)
                              client.email!,
                            if (client.address != null &&
                                client.address!.isNotEmpty)
                              client.address!,
                          ];

                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openClientForm(client),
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
                                          .withValues(alpha: 0.12),
                                      foregroundColor: colorScheme.primary,
                                      child: Text(
                                        client.name.characters.first
                                            .toUpperCase(),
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
                                            client.name,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (subtitleParts.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              subtitleParts.join('  •  '),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Create invoice for ${client.name}',
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => CreateInvoiceScreen(
                                              preselectedClientId: client.id,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.receipt_long_outlined,
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: 'More client actions',
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          _openClientForm(client);
                                        } else if (action == 'delete') {
                                          _confirmDeleteClient(client);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit client'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete client'),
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
        ),
      ),
    );
  }
}
