import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/currency_utils.dart';
import '../../domain/models/tenant_booking_model.dart';
import '../../../../core/widgets/glass_list.dart';

/// Keeps a status hue readable on light and dark glass.
Color tenantToneColor(BuildContext context, MaterialColor color) {
  return Theme.of(context).brightness == Brightness.dark
      ? color.shade200
      : Color.lerp(color.shade900, Colors.black, 0.3)!;
}

class TenantBookingCard extends StatelessWidget {
  final TenantBookingModel booking;
  final VoidCallback onTap;
  final VoidCallback? onConfirmPayment;

  const TenantBookingCard({
    super.key,
    required this.booking,
    required this.onTap,
    this.onConfirmPayment,
  });

  @override
  Widget build(BuildContext context) {
    final date = booking.date ?? booking.startTime;
    final canConfirm =
        booking.paymentStatus != 'paid' &&
        booking.status != 'cancelled' &&
        onConfirmPayment != null;

    return GlassListRow(
      leading: date == null
          ? const GlassListIconBlock(icon: Icons.event_busy)
          : GlassListDateBlock(date: date),
      title: booking.student.name,
      subtitles: [
        if (date == null) 'Sin fecha',
        booking.startTime != null && booking.endTime != null
            ? '${DateFormat('HH:mm').format(booking.startTime!)} - ${DateFormat('HH:mm').format(booking.endTime!)}'
            : 'Sin horario',
        booking.court?.name ?? 'Sin cancha',
        if (!booking.isCourtRental || booking.professor != null)
          booking.professor?.name ?? 'Sin profesor',
        booking.serviceType == 'court_rental' ? 'Alquiler' : 'Clase',
      ],
      value: CurrencyUtils.format(booking.price),
      status: GlassListStatus(
        icon: _statusIcon(booking.status),
        label: booking.statusLabel.toUpperCase(),
        isError: booking.isCancelled,
      ),
      onTap: onTap,
      actionLabel: canConfirm ? 'Confirmar Pago' : null,
      actionSemanticsLabel: canConfirm
          ? 'Confirmar Pago de ${booking.student.name}'
          : null,
      actionColor: tenantToneColor(context, Colors.green),
      onAction: canConfirm ? onConfirmPayment : null,
    );
  }

  static IconData _statusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'pending':
        return Icons.pending_outlined;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'completed':
        return Icons.task_alt;
      default:
        return Icons.info_outline;
    }
  }
}
