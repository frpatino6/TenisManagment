import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../providers/tenant_admin_provider.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../booking/presentation/widgets/booking_frosted.dart';
import '../widgets/tenant_booking_card.dart';

class TenantBookingCalendarScreen extends ConsumerStatefulWidget {
  const TenantBookingCalendarScreen({super.key});

  @override
  ConsumerState<TenantBookingCalendarScreen> createState() =>
      _TenantBookingCalendarScreenState();
}

class _TenantBookingCalendarScreenState
    extends ConsumerState<TenantBookingCalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // Cache for calendar events
  Map<DateTime, List<dynamic>> _events = {};

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  List<dynamic> _getEventsForDay(DateTime day) {
    // Normalize date to remove time for lookup
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return _events[normalizedDay] ?? [];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // We fetch a wide range to cover the month view
    final firstDay = DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
    final lastDay = DateTime(_focusedDay.year, _focusedDay.month + 2, 0);

    final calendarAsync = ref.watch(
      bookingCalendarProvider((from: firstDay, to: lastDay)),
    );

    return FrostedScaffold(
      title: const Text('Calendario de Reservas'),
      body: Builder(
        builder: (context) => calendarAsync.when(
          data: (data) {
            final theme = Theme.of(context);
            final colorScheme = theme.colorScheme;
            final ink = TextStyle(color: colorScheme.onSurface);
            final mutedInk = TextStyle(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            );

            // Update events cache
            _events = {};
            data.forEach((dateStr, bookings) {
              final date = DateTime.parse(dateStr);
              final normalizedDate = DateTime(date.year, date.month, date.day);
              _events[normalizedDate] = bookings;
            });

            final selectedEvents = _getEventsForDay(_selectedDay!);

            return Column(
              children: [
                FrostedSurface(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    locale: 'es',
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Mes',
                      CalendarFormat.twoWeeks: '2 semanas',
                      CalendarFormat.week: 'Semana',
                    },
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: _onDaySelected,
                    onFormatChanged: (format) {
                      if (_calendarFormat != format) {
                        setState(() {
                          _calendarFormat = format;
                        });
                      }
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    eventLoader: _getEventsForDay,
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: ink,
                      weekendStyle: ink,
                    ),
                    calendarStyle: CalendarStyle(
                      defaultTextStyle: ink,
                      weekendTextStyle: ink,
                      outsideTextStyle: mutedInk,
                      todayTextStyle: ink,
                      selectedTextStyle: TextStyle(
                        color: colorScheme.onPrimary,
                      ),
                      todayDecoration: BoxDecoration(
                        color: colorScheme.primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      selectedDecoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: colorScheme.secondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonVisible: true,
                      titleCentered: true,
                      titleTextStyle: theme.textTheme.titleMedium!,
                      formatButtonTextStyle: ink,
                      formatButtonDecoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const Gap(8),
                Expanded(
                  child: selectedEvents.isEmpty
                      ? BookingStatePanel(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.event_available, size: 48),
                              const Gap(16),
                              Text(
                                'No hay reservas para este día',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: selectedEvents.length,
                          itemBuilder: (context, index) {
                            final bookingRaw =
                                selectedEvents[index] as Map<String, dynamic>;
                            // We can convert to TenantBookingModel if needed or use raw map
                            // For simplicity in calendar view, we use the raw data or a mini model
                            final timeStr = bookingRaw['startTime'] != null
                                ? DateFormat('HH:mm').format(
                                    DateTime.parse(bookingRaw['startTime']),
                                  )
                                : '--:--';
                            final studentName =
                                bookingRaw['studentName'] ?? 'Estudiante';
                            final status = bookingRaw['status'] ?? 'pending';

                            return FrostedSurface(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: Text(
                                  timeStr,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                title: Text(studentName),
                                subtitle: Text(_getStatusLabel(status)),
                                trailing: Icon(
                                  _getStatusIcon(status),
                                  color: tenantToneColor(
                                    context,
                                    _getStatusColor(status),
                                  ),
                                ),
                                onTap: () async {
                                  final id = bookingRaw['id'];
                                  if (id != null) {
                                    final refresh = await context.push<bool>(
                                      '/tenant-admin-home/bookings/$id',
                                    );
                                    if (refresh == true) {
                                      // Invalidate the specific provider for current range
                                      ref.invalidate(bookingCalendarProvider);
                                    }
                                  }
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
          loading: () => const BookingStatePanel(
            child: LoadingWidget(message: 'Cargando calendario...'),
          ),
          error: (error, stack) => BookingStatePanel(
            child: AppErrorWidget.fromError(
              error,
              onRetry: () => ref.refresh(
                bookingCalendarProvider((from: firstDay, to: lastDay)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmada';
      case 'pending':
        return 'Pendiente';
      case 'cancelled':
        return 'Cancelada';
      case 'completed':
        return 'Completada';
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Icons.check_circle;
      case 'pending':
        return Icons.pending;
      case 'cancelled':
        return Icons.cancel;
      case 'completed':
        return Icons.done_all;
      default:
        return Icons.help;
    }
  }

  MaterialColor _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
