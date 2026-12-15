import '../entities/client.dart';

class ClientDirectoryFilter {
  const ClientDirectoryFilter._();

  static List<Client> filterAndSort(
    Iterable<Client> clients, {
    String query = '',
  }) {
    final needle = query.trim().toLowerCase();
    final filtered = clients.where((client) {
      if (needle.isEmpty) return true;
      return client.name.toLowerCase().contains(needle) ||
          (client.email ?? '').toLowerCase().contains(needle) ||
          (client.phone ?? '').toLowerCase().contains(needle);
    }).toList();

    filtered.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return filtered;
  }
}