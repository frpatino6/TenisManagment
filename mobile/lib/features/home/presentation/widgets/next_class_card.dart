import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/club_time.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../student/domain/models/booking_model.dart';
import '../../../student/presentation/providers/student_provider.dart';
import '../providers/next_booking_provider.dart';

/// Next upcoming class of the student and the primary booking action.
class NextClassCard extends ConsumerWidget {
  const NextClassCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nextBooking = ref.watch(nextBookingProvider);

    return FrostedPanel(
      child: InkWell(
        onTap: () => context.push('/my-bookings'),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                nextBooking.when(
                  data: (booking) => booking == null
                      ? _buildMessage(context, 'No tienes próximas clases')
                      : _buildBooking(context, booking),
                  loading: () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMessage(context, 'Cargando tu próxima clase…'),
                      const Gap(8),
                      const LinearProgressIndicator(),
                    ],
                  ),
                  error: (error, stackTrace) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMessage(
                        context,
                        'No pudimos cargar tu próxima clase.',
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(studentBookingsProvider),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
                const Gap(16),
                OutlinedButton.icon(
                  onPressed: () => context.push('/book-class'),
                  icon: const Icon(Icons.book_online, size: 18),
                  label: const Text('Reservar clase'),
                  style: FrostedPanel.buttonStyle(context, emphasized: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(BuildContext context, String message) {
    return Text(
      message,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: FrostedInk.of(context).ink,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildBooking(BuildContext context, BookingModel booking) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    final isRental = booking.serviceType == 'court_rental';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isRental ? 'Próxima reserva' : 'Próxima clase',
          style: textTheme.labelMedium,
        ),
        const Gap(4),
        Text(
          _formatDate(booking),
          style: textTheme.titleLarge?.copyWith(
            color: ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Gap(4),
        Text(
          isRental ? booking.court?.name ?? 'Cancha' : booking.professor.name,
          style: textTheme.bodyMedium,
        ),
      ],
    );
  }

  String _formatDate(BookingModel booking) {
    final start = DateTime.parse(booking.schedule.startTime);
    final now = clubNow();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(start.year, start.month, start.day);
    final time = DateFormat('HH:mm').format(start);

    if (day == today) return 'Hoy $time';
    if (day == DateTime(now.year, now.month, now.day + 1)) {
      return 'Mañana $time';
    }
    return DateFormat('EEE d MMM, HH:mm', 'es').format(start);
  }
}
