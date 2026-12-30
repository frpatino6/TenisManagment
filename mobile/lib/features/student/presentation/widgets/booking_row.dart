import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/currency_utils.dart';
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

/// One booking inside a glass panel. With large text the date and the price
/// move into the central column.
class BookingRow extends StatelessWidget {
  const BookingRow({
    super.key,
    required this.booking,
    required this.onTap,
    this.onCancel,
    this.alwaysShowStatus = false,
  });

  static const double _largeTextScale = 1.3;

  final BookingModel booking;
  final VoidCallback onTap;
  final VoidCallback? onCancel;
  final bool alwaysShowStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final isLargeText = textScale > _largeTextScale;
    final start = DateTime.parse(booking.schedule.startTime);
    final end = DateTime.parse(booking.schedule.endTime);
    final title = bookingTitle(booking);
    final courtName = booking.court?.name.trim() ?? '';
    final subtitle = [
      bookingServiceLabel(booking.serviceType),
      if (courtName.isNotEmpty && courtName != title) courtName,
    ].join(' · ');
    final price = Text(
      CurrencyUtils.format(booking.price),
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.primary,
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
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
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(subtitle, style: theme.textTheme.bodySmall),
        if (alwaysShowStatus || booking.status != 'confirmed') ...[
          const Gap(4),
          _BookingStatus(status: booking.status),
        ],
        if (isLargeText) ...[const Gap(4), price],
      ],
    );
    final date = _BookingDate(date: start, inline: isLargeText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            onTapHint: 'ver detalle',
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: isLargeText
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [date, const Gap(8), details],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 56 * textScale, child: date),
                          const Gap(12),
                          Expanded(child: details),
                          const Gap(8),
                          price,
                        ],
                      ),
              ),
            ),
          ),
        ),
        if (onCancel != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(
                  'Cancelar',
                  semanticsLabel:
                      'Cancelar reserva de $title, ${DateFormat('EEEE d MMMM', 'es').format(start)}, ${bookingTimeText(start)}',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BookingDate extends StatelessWidget {
  const _BookingDate({required this.date, required this.inline});

  final DateTime date;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final String? relative = day == DateTime(now.year, now.month, now.day)
        ? 'Hoy'
        : day == DateTime(now.year, now.month, now.day + 1)
        ? 'Mañana'
        : null;
    final weekday = DateFormat('EEE', 'es').format(date).replaceAll('.', '');
    final shortWeekday =
        relative ?? '${weekday[0].toUpperCase()}${weekday.substring(1)}';
    final month = DateFormat('MMM', 'es').format(date).replaceAll('.', '');
    final year = date.year == now.year ? '' : ' ${date.year}';
    final color = relative == null
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onPrimary;
    final small = theme.textTheme.labelMedium?.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
    );
    final full = DateFormat('EEEE d MMMM', 'es').format(date);

    return Semantics(
      label: '${relative == null ? '' : '$relative, '}$full$year',
      excludeSemantics: true,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: relative == null
                ? theme.colorScheme.onSurface.withValues(alpha: 0.08)
                : theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: inline
                ? Text('$shortWeekday ${date.day} $month$year', style: small)
                : SizedBox(
                    width: double.infinity,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(shortWeekday, style: small),
                        ),
                        Text(
                          '${date.day}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(month, style: small),
                        if (year.isNotEmpty) Text(year.trim(), style: small),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _BookingStatus extends StatelessWidget {
  const _BookingStatus({required this.status});

  final String status;

  IconData get _icon {
    switch (status) {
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
    final color = status == 'cancelled'
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;
    final label = StatusColorStrategyFactory.getStrategy(
      StatusType.booking,
    ).getLabel(status);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: 16, color: color),
        const Gap(4),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
