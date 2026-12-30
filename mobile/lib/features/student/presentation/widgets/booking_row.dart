import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/booking_model.dart';
import '../../../shared/domain/strategies/status_color_strategy_factory.dart';

String bookingServiceLabel(String serviceType) {
  switch (serviceType) {
    case 'individual_class':
      return 'Clase individual';
    case 'group_class':
      return 'Clase grupal';
    case 'court_rental':
      return 'Alquiler de cancha';
    default:
      return serviceType;
  }
}

String localizeServiceCodes(String text) => text.replaceAllMapped(
  RegExp('individual_class|group_class|court_rental'),
  (match) => bookingServiceLabel(match[0]!),
);

String bookingTitle(BookingModel booking) {
  final professor = booking.professor;
  final isRentalWithoutProfessor =
      booking.serviceType == 'court_rental' && professor.id.isEmpty;
  if (!isRentalWithoutProfessor && professor.name.trim().isNotEmpty) {
    return professor.name;
  }
  final courtName = booking.court?.name.trim() ?? '';
  return courtName.isEmpty ? 'Cancha' : courtName;
}

String bookingTimeText(DateTime time) => DateFormat('HH:mm').format(time);

/// One booking inside a glass list.
class BookingRow extends StatelessWidget {
  const BookingRow({
    super.key,
    required this.booking,
    required this.onTap,
    this.onCancel,
    this.alwaysShowStatus = false,
  });

  final BookingModel booking;
  final VoidCallback onTap;
  final VoidCallback? onCancel;
  final bool alwaysShowStatus;

  IconData get _statusIcon {
    switch (booking.status) {
      case 'completed':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'pending':
        return Icons.pending;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = DateTime.parse(booking.schedule.startTime);
    final end = DateTime.parse(booking.schedule.endTime);
    final title = bookingTitle(booking);
    final courtName = booking.court?.name.trim() ?? '';

    return GlassListRow(
      leading: GlassListDateBlock(date: start),
      headline: Text.rich(
        TextSpan(
          text: bookingTimeText(start),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          children: [
            TextSpan(
              text: ' - ${bookingTimeText(end)}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      title: title,
      subtitles: [
        [
          bookingServiceLabel(booking.serviceType),
          if (courtName.isNotEmpty && courtName != title) courtName,
        ].join(' · '),
      ],
      value: CurrencyUtils.format(booking.price),
      status: alwaysShowStatus || booking.status != 'confirmed'
          ? GlassListStatus(
              icon: _statusIcon,
              label: StatusColorStrategyFactory.getStrategy(
                StatusType.booking,
              ).getLabel(booking.status),
              isError: booking.status == 'cancelled',
            )
          : null,
      onTap: onTap,
      actionLabel: 'Cancelar',
      actionSemanticsLabel:
          'Cancelar reserva de $title, ${DateFormat('EEEE d MMMM', 'es').format(start)}, ${bookingTimeText(start)}',
      onAction: onCancel,
    );
  }
}
