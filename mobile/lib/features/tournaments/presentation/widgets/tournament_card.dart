import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/tournament_model.dart';
import 'tournament_badge.dart';

/// Card que muestra información resumida de un torneo.
class TournamentCard extends StatelessWidget {
  final TournamentModel tournament;
  final bool isEnrolled;
  final VoidCallback onTap;

  const TournamentCard({
    super.key,
    required this.tournament,
    this.isEnrolled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, label) = _getStatusInfo(theme.colorScheme);

    return GlassListRow(
      leading: GlassListDateBlock(date: tournament.startDate),
      title: tournament.name,
      onTap: onTap,
      trailing: const Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.chevron_right),
      ),
      status: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TournamentBadge(label: label, color: color),
              if (isEnrolled)
                TournamentBadge(
                  label: 'Ya inscrito',
                  color: theme.colorScheme.primary,
                  icon: Icons.check_circle,
                ),
            ],
          ),
          if (tournament.description != null) ...[
            const SizedBox(height: 8),
            Text(
              tournament.description!,
              style: theme.textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _buildFact(context, Icons.calendar_today, _formatDateRange()),
              _buildFact(
                context,
                Icons.people,
                '${tournament.categories.length} ${tournament.categories.length == 1 ? 'categoría' : 'categorías'}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFact(BuildContext context, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }

  (Color, String) _getStatusInfo(ColorScheme colors) {
    switch (tournament.status) {
      case TournamentStatus.draft:
        return (colors.primary, 'Inscripciones');
      case TournamentStatus.inProgress:
        return (colors.primary, 'En Curso');
      case TournamentStatus.completed:
        return (colors.onSurface, 'Finalizado');
      case TournamentStatus.cancelled:
        return (colors.error, 'Cancelado');
    }
  }

  String _formatDateRange() {
    final formatter = DateFormat('d MMM', 'es');
    final start = formatter.format(tournament.startDate);
    final end = formatter.format(tournament.endDate);

    if (tournament.startDate.year != tournament.endDate.year) {
      final yearFormatter = DateFormat('d MMM yyyy', 'es');
      return '${yearFormatter.format(tournament.startDate)} - ${yearFormatter.format(tournament.endDate)}';
    }

    return '$start - $end';
  }
}
