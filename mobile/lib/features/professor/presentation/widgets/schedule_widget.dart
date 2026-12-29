import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../providers/professor_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import 'large_text.dart';

class ScheduleWidget extends ConsumerStatefulWidget {
  const ScheduleWidget({super.key});

  @override
  ConsumerState<ScheduleWidget> createState() => _ScheduleWidgetState();
}

class _ScheduleWidgetState extends ConsumerState<ScheduleWidget> {
  late DateTime _selectedDate;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _previousDay() {
    setState(() {
      final newDate = _selectedDate.subtract(const Duration(days: 1));
      _selectedDate = DateTime(newDate.year, newDate.month, newDate.day);
      _showAll = false; // Reset when changing date
    });
  }

  void _nextDay() {
    setState(() {
      final newDate = _selectedDate.add(const Duration(days: 1));
      _selectedDate = DateTime(newDate.year, newDate.month, newDate.day);
      _showAll = false; // Reset when changing date
    });
  }

  void _toggleShowAll() {
    setState(() {
      _showAll = !_showAll;
    });
  }

  String _getDateLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (selected == today) {
      return 'Hoy';
    } else if (selected == today.add(const Duration(days: 1))) {
      return 'Mañana';
    } else if (selected == today.subtract(const Duration(days: 1))) {
      return 'Ayer';
    } else {
      return DateFormat('EEE d MMM', 'es').format(_selectedDate);
    }
  }

  String _getEmptyMessage() {
    return switch (_getDateLabel()) {
      'Hoy' => 'No tienes clases programadas para hoy',
      'Mañana' => 'No tienes clases programadas para mañana',
      'Ayer' => 'No tuviste clases ayer',
      final date => 'No tienes clases programadas el $date',
    };
  }

  Widget _buildHeader(BuildContext context, int count) {
    final ink = FrostedInk.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: ink.well,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.schedule_outlined, color: ink.accent, size: 20),
              const Gap(8),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text(
                      'Horarios',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: ink.ink,
                      ),
                    ),
                    Text(
                      count == 1 ? '1 clase' : '$count clases',
                      style: GoogleFonts.inter(fontSize: 14, color: ink.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(4),
          Row(
            children: [
              IconButton(
                onPressed: _previousDay,
                icon: const Icon(Icons.chevron_left, size: 20),
                style: FrostedPanel.buttonStyle(context),
                tooltip: 'Día anterior',
              ),
              const Gap(8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _getDateLabel(),
                    softWrap: false,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: ink.ink,
                    ),
                  ),
                ),
              ),
              const Gap(8),
              IconButton(
                onPressed: _nextDay,
                icon: const Icon(Icons.chevron_right, size: 20),
                style: FrostedPanel.buttonStyle(context),
                tooltip: 'Día siguiente',
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheduleAsync = ref.watch(scheduleByDateProvider(_selectedDate));

    return scheduleAsync.when(
      data: (todayClasses) {
        if (todayClasses.isEmpty) {
          return FrostedPanel(
            child: Column(
              children: [
                _buildHeader(context, 0),

                Container(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        size: 48,
                        color: FrostedInk.of(context).ink,
                      ),
                      const Gap(16),
                      Text(
                        _getEmptyMessage(),
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          color: FrostedInk.of(context).ink,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return FrostedPanel(
          child: Column(
            children: [
              if (ref.watch(currentTenantSuspendedProvider))
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: TenantSuspendedBanner(
                    message: AppStrings.clubSuspendedScheduleReadOnly,
                  ),
                ),
              _buildHeader(context, todayClasses.length),

              ...(_showAll ? todayClasses : todayClasses.take(3).toList())
                  .asMap()
                  .entries
                  .map((entry) {
                    final index = entry.key;
                    final classData = entry.value;
                    final isLast = _showAll
                        ? index == todayClasses.length - 1
                        : index == 2 || index == todayClasses.length - 1;

                    return _buildClassItem(context, classData, isLast: isLast);
                  }),

              if (todayClasses.length > 3)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: FrostedInk.of(
                          context,
                        ).ink.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                  ),
                  child: OutlinedButton.icon(
                    onPressed: _toggleShowAll,
                    style: FrostedPanel.buttonStyle(context),
                    icon: Icon(
                      _showAll ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    label: Text(
                      _showAll
                          ? 'Ver menos'
                          : 'Ver ${todayClasses.length - 3} más',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => FrostedPanel(
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, stackTrace) => FrostedPanel(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No pudimos cargar los horarios. '
              '${FriendlyErrorMessage.from(error)}',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: FrostedInk.of(context).danger),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClassItem(
    BuildContext context,
    classData, {
    required bool isLast,
  }) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    final large = isLargeText(context);
    final actions = isSuspended
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showCompleteDialog(context, classData),
                icon: const Icon(Icons.check_circle),
                style: FrostedPanel.buttonStyle(context, emphasized: true),
                tooltip: 'Completar clase',
              ),
              IconButton(
                onPressed: () => _showCancelDialog(context, classData),
                icon: const Icon(Icons.cancel),
                style: FrostedPanel.buttonStyle(
                  context,
                  foreground: FrostedInk.of(context).danger,
                ),
                tooltip: 'Cancelar reserva',
              ),
            ],
          );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: FrostedInk.of(context).ink.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 60,
            decoration: BoxDecoration(
              color: classData.status == 'pending'
                  ? Colors.orange
                  : Colors.green,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Gap(16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      classData.formattedTime,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: FrostedInk.of(context).ink,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (classData.status == 'pending'
                                    ? Colors.orange
                                    : classData.status == 'completed'
                                    ? Colors.blue
                                    : Colors.green)
                                .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        classData.status == 'pending'
                            ? 'Pendiente'
                            : classData.status == 'completed'
                            ? 'Completada'
                            : 'Confirmada',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: FrostedInk.of(context).ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const Gap(4),
                Text(
                  classData.studentName,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: FrostedInk.of(context).ink,
                  ),
                ),
                const Gap(2),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${classData.typeLabel} • ${classData.formattedDuration}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: FrostedInk.of(context).ink,
                      ),
                    ),
                    if (classData.tenantName != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '•',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: FrostedInk.of(context).ink,
                            ),
                          ),
                          const Gap(4),
                          Icon(
                            Icons.business,
                            size: 12,
                            color: FrostedInk.of(context).accent,
                          ),
                          const Gap(4),
                          Flexible(
                            child: Text(
                              classData.tenantName!,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: FrostedInk.of(context).accent,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (actions != null && large) actions,
              ],
            ),
          ),

          if (actions != null && !large) actions,
        ],
      ),
    );
  }

  Future<void> _showCompleteDialog(BuildContext context, classData) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final paymentController = TextEditingController(
      text: classData.price > 0 ? classData.price.toStringAsFixed(0) : '',
    );
    bool isPaid = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            scrollable: true,
            title: Text(
              'Completar Clase',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estudiante: ${classData.studentName}',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                ),
                if (classData.type != null) ...[
                  const Gap(4),
                  Text(
                    'Servicio: ${classData.typeLabel}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const Gap(16),
                if (classData.paymentStatus == 'paid')
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Colors.green,
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pago confirmado',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green,
                                ),
                              ),
                              Text(
                                'Esta clase ya fue pagada con anterioridad.',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  TextField(
                    controller: paymentController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Monto de la clase',
                      hintText: 'Ej: 50000',
                      prefixText: '\$ ',
                      border: const OutlineInputBorder(),
                      labelStyle: GoogleFonts.inter(),
                      hintStyle: GoogleFonts.inter(),
                      helperText: 'Valor según el servicio reservado',
                      helperStyle: GoogleFonts.inter(fontSize: 12),
                    ),
                  ),
                  const Gap(16),
                  SwitchListTile(
                    title: Text(
                      '¿Pago recibido?',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      isPaid
                          ? 'El pago se registrará como PAGADO'
                          : 'El pago se registrará como PENDIENTE',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                    value: isPaid,
                    onChanged: (value) {
                      setState(() => isPaid = value);
                    },
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: Colors.green,
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancelar', style: GoogleFonts.inter()),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(backgroundColor: Colors.green),
                child: Text('Completar', style: GoogleFonts.inter()),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed == true && context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        builder: (loadingContext) => PopScope(
          canPop: false,
          child: const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Procesando...'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      try {
        final notifier = ref.read(professorNotifierProvider.notifier);
        final isAlreadyPaid = classData.paymentStatus == 'paid';
        final paymentAmount =
            (!isAlreadyPaid && paymentController.text.isNotEmpty)
            ? double.tryParse(paymentController.text)
            : null;

        await notifier.completeClass(
          classData.id,
          paymentAmount: paymentAmount,
          paymentStatus: isAlreadyPaid ? null : (isPaid ? 'paid' : 'pending'),
        );

        ref.invalidate(scheduleByDateProvider(_selectedDate));

        final failure = ref.read(professorNotifierProvider).error;

        if (paymentAmount != null && paymentAmount > 0) {
          ref.invalidate(earningsStatsProvider);
        }

        if (context.mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                failure != null
                    ? FriendlyErrorMessage.from(failure)
                    : isPaid
                    ? 'Clase completada y pago registrado'
                    : 'Clase completada. El pago quedó como PENDIENTE para cobro.',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: failure != null
                  ? Colors.red
                  : isPaid
                  ? Colors.green
                  : Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                FriendlyErrorMessage.from(e),
                style: GoogleFonts.inter(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    paymentController.dispose();
  }

  Future<void> _showCancelDialog(BuildContext context, classData) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          'Cancelar Reserva',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estudiante: ${classData.studentName}',
              style: GoogleFonts.inter(fontWeight: FontWeight.w500),
            ),
            const Gap(16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Motivo (opcional)',
                hintText: 'Ej: Enfermedad, emergencia, etc.',
                border: const OutlineInputBorder(),
                labelStyle: GoogleFonts.inter(),
                hintStyle: GoogleFonts.inter(),
              ),
              maxLines: 2,
            ),
            const Gap(16),
            Text(
              'Lo que el estudiante haya pagado se devolverá a su saldo del club.',
              style: GoogleFonts.inter(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Volver', style: GoogleFonts.inter()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: Text('Cancelar Reserva', style: GoogleFonts.inter()),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final notifier = ref.read(professorNotifierProvider.notifier);

        await notifier.cancelBooking(
          classData.id,
          reason: reasonController.text,
        );

        ref.invalidate(scheduleByDateProvider(_selectedDate));

        final failure = ref.read(professorNotifierProvider).error;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                failure == null
                    ? 'Reserva cancelada. El horario queda disponible nuevamente.'
                    : FriendlyErrorMessage.from(failure),
                style: GoogleFonts.inter(),
              ),
              backgroundColor: failure == null ? Colors.orange : Colors.red,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                FriendlyErrorMessage.from(e),
                style: GoogleFonts.inter(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    reasonController.dispose();
  }
}
