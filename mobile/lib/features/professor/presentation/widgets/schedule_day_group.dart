import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/professor_schedule_model.dart';
import 'schedule_status_colors.dart';
import '../../../../core/utils/currency_utils.dart';

String _timeText(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String _typeLabel(String type) {
  switch (type) {
    case 'individual':
      return 'Individual';
    case 'group':
      return 'Grupal';
    case 'court_rental':
      return 'Cancha';
    default:
      return type;
  }
}

String _dayTitle(DateTime day) {
  final now = DateTime.now();
  final String label;
  if (day == DateTime(now.year, now.month, now.day)) {
    label = 'Hoy';
  } else if (day == DateTime(now.year, now.month, now.day + 1)) {
    label = 'Mañana';
  } else {
    final weekday = DateFormat('EEEE', 'es_ES').format(day);
    label = '${weekday[0].toUpperCase()}${weekday.substring(1)}';
  }
  final month = DateFormat('MMM', 'es_ES').format(day).replaceAll('.', '');
  return '$label ${day.day} $month';
}

/// Glass panel with all the schedules of one day. Null callbacks mean the
/// schedules are read only.
class ScheduleDayGroup extends StatelessWidget {
  const ScheduleDayGroup({
    super.key,
    required this.day,
    required this.schedules,
    required this.courtNames,
    this.onBlock,
    this.onUnblock,
    this.onDelete,
  });

  final DateTime day;
  final List<ProfessorScheduleModel> schedules;
  final Map<String, String> courtNames;
  final ValueChanged<ProfessorScheduleModel>? onBlock;
  final ValueChanged<ProfessorScheduleModel>? onUnblock;
  final ValueChanged<ProfessorScheduleModel>? onDelete;

  @override
  Widget build(BuildContext context) {
    return GlassListGroup(
      title: _dayTitle(day),
      detail: schedules.length == 1
          ? '1 horario'
          : '${schedules.length} horarios',
      rows: [
        for (final schedule in schedules)
          Builder(builder: (context) => _buildRow(context, schedule)),
      ],
    );
  }

  Widget _buildRow(BuildContext context, ProfessorScheduleModel schedule) {
    final theme = Theme.of(context);
    final isBlocked = schedule.isBlocked;
    final isBooked =
        !isBlocked && !schedule.isAvailable && schedule.studentName != null;
    final courtName = courtNames[schedule.courtId];
    final statusColors = ScheduleStatusColors.of(context);
    final Color? accent = isBlocked
        ? statusColors.blocked
        : isBooked
        ? theme.colorScheme.primary
        : null;
    final isFree = !isBlocked && !isBooked;
    final details = [
      if (schedule.studentName != null && !isBooked)
        '${AppStrings.student}: ${schedule.studentName}',
      if (schedule.type != null) _typeLabel(schedule.type!),
      ?courtName,
    ];
    final start = _timeText(schedule.startTime);
    final semanticsTarget = 'horario del ${_dayTitle(day)}, $start';

    Widget action(
      String label,
      ValueChanged<ProfessorScheduleModel> onPressed, {
      Color? color,
    }) {
      return TextButton(
        onPressed: () => onPressed(schedule),
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(48, 48),
        ),
        child: Text(label, semanticsLabel: '$label $semanticsTarget'),
      );
    }

    final actions = [
      if (isBlocked && onUnblock != null) action('Desbloquear', onUnblock!),
      if (!isBlocked && !isBooked && onBlock != null)
        action(AppStrings.block, onBlock!),
      if (!isBooked && onDelete != null)
        action('Eliminar', onDelete!, color: theme.colorScheme.error),
    ];

    final row = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassListRow(
          leading: GlassListDateBlock(date: day, filled: isBooked),
          headline: Text.rich(
            TextSpan(
              text: start,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              children: [
                TextSpan(
                  text: ' - ${_timeText(schedule.endTime)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          title: isBooked
              ? schedule.studentName!
              : details.isEmpty
              ? 'Horario'
              : details.first,
          textColor: isFree
              ? theme.colorScheme.onSurface.withValues(
                  alpha: ScheduleStatusColors.freeTextAlpha,
                )
              : null,
          subtitles: [
            if (isBooked && details.isNotEmpty) details.join(' · '),
            if (!isBooked && details.length > 1) details.skip(1).join(' · '),
            if (isBlocked && schedule.blockReason != null)
              '🚫 ${schedule.blockReason}',
          ],
          value: schedule.price == null
              ? null
              : CurrencyUtils.format(schedule.price!),
          status: GlassListStatus(
            icon: isBlocked
                ? Icons.block
                : isBooked
                ? Icons.event_available
                : Icons.check_circle_outline,
            label: isBlocked
                ? 'Bloqueado'
                : isBooked
                ? 'Reservado'
                : 'Disponible',
            tagColor: accent ?? statusColors.available,
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(alignment: WrapAlignment.end, children: actions),
          ),
      ],
    );
    if (accent == null) return row;

    final base = theme.brightness == Brightness.dark
        ? FrostedPalette.of(context).darkGlass
        : Colors.white;

    return Material(
      color: Color.alphaBlend(
        accent.withValues(alpha: ScheduleStatusColors.tintAlpha),
        base,
      ).withValues(alpha: ScheduleStatusColors.fillAlpha),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: accent, width: 5)),
        ),
        child: row,
      ),
    );
  }
}
