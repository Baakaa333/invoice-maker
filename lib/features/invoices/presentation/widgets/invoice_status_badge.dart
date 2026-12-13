import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/invoice.dart';

/// Accessible status pill pairing a distinct icon with a sentence-case label
/// and >=6:1 contrast colors (never conveying status through color alone).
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
      InvoiceStatus.unpaid => (
          palette.unpaidBackground,
          palette.unpaidForeground,
          Icons.schedule_rounded,
        ),
    };

    return Semantics(
      label: 'Invoice status: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(
              status.label,
              style: TextStyle(
                color: fg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
