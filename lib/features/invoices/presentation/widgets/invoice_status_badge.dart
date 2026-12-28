import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/invoice.dart';

/// Accessible status pill supporting `Draft`, `Sent`, `Partial`, `Paid`, `Overdue`.
class InvoiceStatusBadge extends StatelessWidget {
  const InvoiceStatusBadge({
    super.key,
    required this.status,
  });

  final InvoiceStatus status;

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<StatusColors>() ?? StatusColors.light;

    final (Color bg, Color fg, IconData icon) = switch (status) {
      InvoiceStatus.paid => (
          palette.paidBackground,
          palette.paidForeground,
          Icons.check_circle_outline_rounded,
        ),
      InvoiceStatus.overdue => (
          palette.overdueBackground,
          palette.overdueForeground,
          Icons.error_outline_rounded,
        ),
      InvoiceStatus.partial => (
          palette.unpaidBackground,
          palette.unpaidForeground,
          Icons.pie_chart_outline_rounded,
        ),
      InvoiceStatus.draft => (
          palette.draftBackground,
          palette.draftForeground,
          Icons.edit_note_rounded,
        ),
      InvoiceStatus.sent || InvoiceStatus.unpaid => (
          palette.sentBackground,
          palette.sentForeground,
          Icons.send_outlined,
        ),
    };

    return Semantics(
      label: 'Status: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: fg),
            const SizedBox(width: 5),
            Text(
              status.label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
