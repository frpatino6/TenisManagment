import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../../domain/models/schedule_model.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/booking_frosted.dart';
import '../../../../core/widgets/frosted_palette_provider.dart';
import '../providers/booking_provider.dart';
import '../../../payment/presentation/widgets/payment_dialog.dart';
import '../../../student/presentation/providers/student_provider.dart';
import '../../../../core/logging/logger.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/config/app_config.dart';

/// Screen to confirm a booking before creating it
///
/// Shows booking details and allows the student to confirm or cancel.
///
/// ### 2. Automatización "Cero Clics" Total
/// - **Doble Verificación:** La app ahora escucha tanto la creación automática de reservas (vía webhooks) como las actualizaciones de saldo.
/// - **Gatillo Automático:** Si el saldo llega a ser suficiente y la reserva aún no aparece confirmada, la app dispara el proceso de confirmación de inmediato.
/// - **Experiencia Fluida:** El usuario ya no ve el botón "Confirmar Reserva" después de pagar; es redirigido directamente al éxito.
class ConfirmBookingScreen extends ConsumerStatefulWidget {
  final ScheduleModel schedule;
  final String professorId;
  final String professorName;
  final String tenantId;
  final String tenantName;

  const ConfirmBookingScreen({
    super.key,
    required this.schedule,
    required this.professorId,
    required this.professorName,
    required this.tenantId,
    required this.tenantName,
  });

  @override
  ConsumerState<ConfirmBookingScreen> createState() =>
      _ConfirmBookingScreenState();
}

class _ConfirmBookingScreenState extends ConsumerState<ConfirmBookingScreen> {
  final _logger = AppLogger.tag('ConfirmBookingScreen');
  bool _isBooking = false;
  bool _isSyncing = false;
  bool _shouldAutoConfirm = false;
  double _price = 0.0; // Will be calculated based on service type
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    // Default price for individual class (can be improved with pricing from professor)
    _price = 50000.0; // Default price in COP

    // Refresh tenant data to ensure we have the latest config (e.g. Wompi keys)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final _ = ref.refresh(currentTenantProvider);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  bool get _hasWompiConfigured {
    final tenant = ref.read(currentTenantProvider).value;
    final config = tenant?.config;
    _logger.info('DEBUG: Tenant ${tenant?.name} config: $config');
    if (config == null) return false;

    // Check for nested structure: config -> payments -> enableOnlinePayments
    if (config.containsKey('payments')) {
      final payments = config['payments'];
      if (payments is Map) {
        // First check if online payments are enabled
        final enableOnlinePayments =
            payments['enableOnlinePayments'] as bool? ?? false;
        if (!enableOnlinePayments) {
          _logger.info('DEBUG: Online payments are disabled for this tenant');
          return false;
        }

        final onlinePaymentsStatus = payments['onlinePaymentsStatus'];
        if (onlinePaymentsStatus != null && onlinePaymentsStatus != 'ready') {
          return false;
        }

        // Then check for wompi config
        final wompi = payments['wompi'];
        if (wompi is Map) {
          final pubKey = wompi['pubKey'];
          if (pubKey != null && pubKey.toString().trim().isNotEmpty) {
            _logger.info(
              'DEBUG: Found Wompi key in nested config and online payments enabled',
            );
            return true;
          }
        }
      }
    }

    // Fallback: Check for flat structure (backward compatibility)
    // Note: flat structure doesn't have enableOnlinePayments flag, so we assume disabled
    bool isValid(String key) {
      if (!config.containsKey(key)) return false;
      final value = config[key];
      return value != null && value.toString().trim().isNotEmpty;
    }

    final hasKey = isValid('wompi_public_key') || isValid('wompiPublicKey');
    _logger.info('DEBUG: Has Wompi config? (flat check - deprecated): $hasKey');
    // Return false for flat structure as it doesn't support enableOnlinePayments flag
    return false;
  }

  void _startPaymentPolling() {
    _logger.info('Starting robust payment polling using ref.refresh...');
    _pollingTimer?.cancel();

    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted || !_shouldAutoConfirm || _isBooking) {
        timer.cancel();
        return;
      }

      _logger.info('Polling for payment completion (attempt ${timer.tick})...');

      try {
        // Robust refresh: Wait for the futures to complete with new data from server
        // ref.refresh(provider.future) invalidates the provider AND returns the new future
        final studentInfo = await ref.refresh(studentInfoProvider.future);
        final bookings = await ref.refresh(myBookingsProvider.future);

        if (!mounted) {
          timer.cancel();
          return;
        }

        // Check if webhook already created the booking
        final hasBooking = bookings.any(
          (b) => b.schedule.id == widget.schedule.id && b.status == 'confirmed',
        );

        if (hasBooking) {
          _logger.info('Booking detected by webhook, redirecting...');
          timer.cancel();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('¡Reserva confirmada automáticamente!'),
              ),
            );
            context.go('/home');
          }
          return;
        }

        // Check if balance is sufficient
        final balance = (studentInfo['balance'] as num?)?.toDouble() ?? 0.0;

        if (balance >= _price || !_hasWompiConfigured) {
          _logger.info(
            'Balance sufficient ($balance >= $_price), confirming booking...',
          );
          timer.cancel();
          _confirmBooking();
        }
      } catch (e) {
        _logger.error('Error during polling refresh', error: e);
        // Continue polling on error, as transient network errors shouldn't stop the polling
      }
    });
  }

  Future<void> _confirmBooking() async {
    if (_isBooking || ref.read(currentTenantSuspendedProvider)) return;

    setState(() {
      _isBooking = true;
      _isSyncing = true;
    });

    try {
      final service = ref.read(bookingServiceProvider);

      await service.bookLesson(
        widget.schedule.id,
        serviceType: 'individual_class', // Default service type
        price: _price,
      );

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Clase reservada exitosamente!'),

          duration: Timeouts.snackbarSuccess,
        ),
      );

      // Navigate back to home
      context.go('/home');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isBooking = false;
        _isSyncing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FriendlyErrorMessage.from(error)),
          backgroundColor: bookingErrorColor(
            context,
            ref.read(frostedPaletteProvider),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return FrostedScaffold(
      title: const Text('Confirmar Reserva'),
      body: Builder(
        builder: (context) => Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSuspended) ...[
                    const TenantSuspendedBanner(
                      message: AppStrings.clubSuspendedActionsDisabled,
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Header card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detalles de la Reserva',
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            context,
                            Icons.person,
                            'Profesor',
                            widget.professorName,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            context,
                            Icons.business,
                            'Centro',
                            widget.tenantName,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            context,
                            Icons.calendar_today,
                            'Fecha',
                            widget.schedule.formattedDate,
                          ),
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            context,
                            Icons.access_time,
                            'Horario',
                            widget.schedule.timeRange,
                          ),
                          if (widget.schedule.courtName != null) ...[
                            const SizedBox(height: 12),
                            _buildDetailRow(
                              context,
                              Icons.stadium,
                              'Cancha',
                              widget.schedule.courtName!,
                            ),
                          ],
                          if (widget.schedule.notes != null &&
                              widget.schedule.notes!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _buildDetailRow(
                                context,
                                Icons.note,
                                'Notas',
                                widget.schedule.notes!,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Price card
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Precio',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            CurrencyUtils.format(_price),
                            style: GoogleFonts.outfit(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSyncing ? null : () => context.pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: Consumer(
                          builder: (context, ref, child) {
                            final isSuspended = ref.watch(
                              currentTenantSuspendedProvider,
                            );
                            if (isSuspended) {
                              return const ElevatedButton(
                                onPressed: null,
                                child: Text('Confirmar Reserva'),
                              );
                            }
                            final studentInfoAsync = ref.watch(
                              studentInfoProvider,
                            );
                            // Watch tenant to rebuild when config refreshes
                            ref.watch(currentTenantProvider);

                            return studentInfoAsync.when(
                              data: (info) {
                                final balance =
                                    (info['balance'] as num?)?.toDouble() ??
                                    0.0;
                                final isInsufficient = balance < _price;
                                final missingAmount = _price - balance;

                                if (isInsufficient && _hasWompiConfigured) {
                                  return ElevatedButton.icon(
                                    onPressed: () => showDialog(
                                      context: context,
                                      builder: (_) => PaymentDialog(
                                        initialAmount: missingAmount,
                                        bookingData: {
                                          'scheduleId': widget.schedule.id,
                                          'serviceType': 'individual_class',
                                          'price': _price,
                                        },
                                        redirectUrl:
                                            AppConfig.paymentRedirectUrl,
                                        onPaymentStart: () {
                                          if (!mounted) return;
                                          setState(() {
                                            _isSyncing = true;
                                          });
                                        },
                                        onPaymentComplete: () {
                                          if (!mounted) return;
                                          setState(() {
                                            _shouldAutoConfirm = true;
                                          });
                                          _startPaymentPolling();
                                          // Refresh data after payment
                                          Future.delayed(
                                            const Duration(seconds: 2),
                                            () {
                                              if (context.mounted) {
                                                ref.invalidate(
                                                  studentInfoProvider,
                                                );
                                                ref.invalidate(
                                                  myBookingsProvider,
                                                );
                                              }
                                            },
                                          );
                                        },
                                        onPaymentFailed: () {
                                          if (!mounted) return;
                                          _pollingTimer?.cancel();
                                          setState(() {
                                            _shouldAutoConfirm = false;
                                            _isSyncing = false;
                                          });
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'El pago no fue aprobado. Intenta nuevamente.',
                                              ),
                                              backgroundColor:
                                                  bookingErrorColor(
                                                    context,
                                                    ref.read(
                                                      frostedPaletteProvider,
                                                    ),
                                                  ),
                                              duration: Timeouts.snackbarError,
                                            ),
                                          );
                                        },
                                        onPaymentPending: () {
                                          if (!mounted) return;
                                          _pollingTimer?.cancel();
                                          setState(() {
                                            _shouldAutoConfirm = false;
                                            _isSyncing = false;
                                          });
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Pago en verificación. Revisa tu saldo en breve.',
                                              ),
                                              duration: Timeouts.snackbarInfo,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                    ),
                                    icon: const Icon(Icons.add_card),
                                    label: const Text('Recargar y Reservar'),
                                  );
                                }

                                return ElevatedButton(
                                  onPressed: _isSyncing
                                      ? null
                                      : _confirmBooking,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  child: _isBooking
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text('Confirmar Reserva'),
                                );
                              },
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (error, stack) => BookingSectionTitle(
                                child: Text('Error: $error'),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_isSyncing)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.7),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Procesando reserva...',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Estamos sincronizando con el servidor',
                          style: GoogleFonts.outfit(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
