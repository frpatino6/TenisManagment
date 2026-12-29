import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../../domain/models/booking_model.dart';
import '../../domain/models/cancellation_models.dart';
import '../providers/student_provider.dart';

/// Question shown before cancelling; works for classes and court rentals.
String cancellationQuestion(BookingModel booking) {
  switch (booking.serviceType) {
    case 'court_rental':
      final court = booking.court?.name;
      return court == null || court.isEmpty
          ? '¿Seguro que quieres cancelar tu alquiler de cancha?'
          : '¿Seguro que quieres cancelar tu alquiler de $court?';
    case 'group_class':
      return '¿Seguro que quieres cancelar tu clase grupal con ${booking.professor.name}?';
    default:
      return '¿Seguro que quieres cancelar tu clase con ${booking.professor.name}?';
  }
}

/// Tells the student what happens with their money before confirming.
String cancellationMessage(CancellationPreviewModel preview) {
  if (preview.paidAmount <= 0) {
    return 'Esta reserva no tiene pagos. Se cancelará sin costo';
  }
  if (preview.refundAmount > 0) {
    return 'Se devolverán ${CurrencyUtils.format(preview.refundAmount)} a tu saldo del club';
  }
  return 'Faltan menos de ${preview.windowHours} horas: no hay devolución';
}

/// Cancellation dialog: loads the server preview, then confirms. Pops with a
/// [CancellationResultModel] when the booking was cancelled.
class CancelBookingDialog extends ConsumerStatefulWidget {
  final BookingModel booking;

  const CancelBookingDialog({super.key, required this.booking});

  @override
  ConsumerState<CancelBookingDialog> createState() =>
      _CancelBookingDialogState();
}

class _CancelBookingDialogState extends ConsumerState<CancelBookingDialog> {
  bool _submitting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_submitting || ref.read(currentTenantSuspendedProvider)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(studentRepositoryProvider)
          .cancelBooking(widget.booking.id);
      if (!mounted) return;
      ref.invalidate(studentBookingsProvider);
      ref.invalidate(upcomingBookingsProvider);
      ref.invalidate(bookingHistoryProvider);
      ref.invalidate(studentInfoProvider);
      Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = FriendlyErrorMessage.from(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewAsync = ref.watch(
      cancellationPreviewProvider(widget.booking.id),
    );
    final colorScheme = Theme.of(context).colorScheme;
    final preview = previewAsync.value;
    final isSuspended = ref.watch(currentTenantSuspendedProvider);
    final canConfirm =
        preview != null && preview.allowed && !_submitting && !isSuspended;

    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        title: const Text('Cancelar Reserva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSuspended) ...[const TenantSuspendedBanner(), const Gap(12)],
            Text(cancellationQuestion(widget.booking)),
            const Gap(12),
            previewAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text(
                FriendlyErrorMessage.from(error),
                style: TextStyle(color: colorScheme.error),
              ),
              data: (data) => Text(
                data.allowed
                    ? cancellationMessage(data)
                    : data.reason ?? 'No se puede cancelar esta reserva',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (_error != null) ...[
              const Gap(12),
              Text(_error!, style: TextStyle(color: colorScheme.error)),
            ],
          ],
        ),
        actions: [
          if (previewAsync.hasError)
            TextButton(
              onPressed: () => ref.invalidate(
                cancellationPreviewProvider(widget.booking.id),
              ),
              child: const Text('Reintentar'),
            ),
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: canConfirm ? _confirm : null,
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
  }
}
