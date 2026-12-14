import 'client.dart';

extension ClientDomainExtensions on Client {
  /// Returns up to two uppercase initials derived from the client's name.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }

  bool get hasContactInfo =>
      (phone != null && phone!.trim().isNotEmpty) ||
      (email != null && email!.trim().isNotEmpty) ||
      (address != null && address!.trim().isNotEmpty);

  /// Joins non-empty phone, email, and address fields for compact list display.
  String get summaryLine {
    return [
      if (phone != null && phone!.trim().isNotEmpty) phone!.trim(),
      if (email != null && email!.trim().isNotEmpty) email!.trim(),
      if (address != null && address!.trim().isNotEmpty) address!.trim(),
    ].join('  •  ');
  }
}
