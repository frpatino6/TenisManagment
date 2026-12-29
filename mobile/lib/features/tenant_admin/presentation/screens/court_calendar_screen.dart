import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../domain/models/court_calendar_model.dart';
import '../providers/court_calendar_provider.dart';

class CourtCalendarScreen extends ConsumerWidget {
  const CourtCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(courtCalendarDateProvider);
    final calendarAsync = ref.watch(courtCalendarProvider);
    final notifier = ref.read(courtCalendarDateProvider.notifier);

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Calendario de canchas'),
      ),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Volver',
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Actualizar',
          onPressed: () => ref.invalidate(courtCalendarProvider),
        ),
      ],
      body: Builder(
        builder: (context) => Column(
          children: [
            FrostedSurface(
              margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Día anterior',
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => notifier.shift(-1),
                        ),
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            icon: const Icon(Icons.calendar_today),
                            label: Text(
                              DateFormat('EEE d MMM yyyy', 'es').format(date),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: date,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) notifier.select(picked);
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Día siguiente',
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => notifier.shift(1),
                        ),
                      ],
                    ),
                  ),
                  const _Legend(),
                  const Gap(4),
                ],
              ),
            ),
            Expanded(
              child: calendarAsync.when(
                loading: () => const FrostedSurface(
                  margin: EdgeInsets.all(16),
                  child: LoadingWidget(message: 'Cargando calendario...'),
                ),
                error: (error, _) => FrostedSurface(
                  margin: const EdgeInsets.all(16),
                  child: AppErrorWidget.fromError(
                    error,
                    onRetry: () => ref.invalidate(courtCalendarProvider),
                  ),
                ),
                data: (calendar) {
                  if (calendar.courts.isEmpty) {
                    return Center(
                      child: FrostedSurface(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No hay canchas para mostrar',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    );
                  }
                  return FrostedSurface(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: CourtCalendarGrid(calendar: calendar),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _blockColor(ColorScheme colorScheme) => Color.alphaBlend(
  colorScheme.error.withValues(alpha: 0.3),
  colorScheme.surface,
);

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _LegendItem(color: colorScheme.primaryContainer, label: 'Reserva'),
          const Gap(16),
          _LegendItem(color: _blockColor(colorScheme), label: 'Bloqueo'),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const Gap(6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class CourtCalendarGrid extends StatelessWidget {
  static const double hourHeight = 56;
  static const double axisWidth = 52;
  static const double columnWidth = 140;
  static const double headerHeight = 48;

  final CourtCalendarModel calendar;

  const CourtCalendarGrid({super.key, required this.calendar});

  (int, int) _hourRange() {
    var first = 6;
    var last = 23;
    for (final court in calendar.courts) {
      for (final r in court.reservations) {
        if (r.startTime.hour < first) first = r.startTime.hour;
      }
      for (final b in court.blocks) {
        if (b.startTime.hour < first) first = b.startTime.hour;
      }
    }
    return (first, last);
  }

  double _minutes(DateTime t, int firstHour) =>
      (t.hour - firstHour) * 60.0 + t.minute;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (firstHour, lastHour) = _hourRange();
    final hours = lastHour - firstHour + 1;
    final totalHeight = hours * hourHeight;
    final timeFormat = DateFormat('HH:mm');

    Widget positioned({
      required DateTime start,
      required DateTime end,
      required Color color,
      required Color textColor,
      required String title,
      required String subtitle,
      required String keyValue,
    }) {
      final top = _minutes(start, firstHour) / 60 * hourHeight;
      var endMinutes = _minutes(end, firstHour);
      if (!end.isAfter(start)) endMinutes = hours * 60.0;
      final height = ((endMinutes / 60 * hourHeight) - top).clamp(
        20.0,
        totalHeight,
      );
      return Positioned(
        key: ValueKey(keyValue),
        top: top,
        left: 2,
        right: 2,
        height: height,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: textColor),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget column(CalendarCourtModel court) {
      return SizedBox(
        width: columnWidth,
        height: totalHeight,
        child: Stack(
          children: [
            Column(
              children: List.generate(
                hours,
                (_) => Container(
                  height: hourHeight,
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: colorScheme.outlineVariant),
                      left: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                ),
              ),
            ),
            for (final r in court.reservations)
              positioned(
                start: r.startTime,
                end: r.endTime,
                color: colorScheme.primaryContainer,
                textColor: colorScheme.onPrimaryContainer,
                title: r.studentName.isEmpty ? 'Reserva' : r.studentName,
                subtitle:
                    '${timeFormat.format(r.startTime)} - ${timeFormat.format(r.endTime)}',
                keyValue: 'reservation-${r.id}',
              ),
            for (final b in court.blocks)
              positioned(
                start: b.startTime,
                end: b.endTime,
                color: _blockColor(colorScheme),
                textColor: colorScheme.onErrorContainer,
                title: 'Bloqueo',
                subtitle: b.reason.isEmpty
                    ? '${timeFormat.format(b.startTime)} - ${timeFormat.format(b.endTime)}'
                    : b.reason,
                keyValue: 'block-${b.id}',
              ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              const SizedBox(width: axisWidth, height: headerHeight),
              ...List.generate(
                hours,
                (i) => SizedBox(
                  width: axisWidth,
                  height: hourHeight,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Text(
                      '${(firstHour + i).toString().padLeft(2, '0')}:00',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final court in calendar.courts)
                    Column(
                      children: [
                        Container(
                          width: columnWidth,
                          height: headerHeight,
                          alignment: Alignment.center,
                          child: Text(
                            court.isActive
                                ? court.name
                                : '${court.name} (inactiva)',
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        column(court),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
