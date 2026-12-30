import 'package:flutter/material.dart';

import '../../domain/models/group_stage_model.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import 'tournament_badge.dart';

/// Widget que muestra una card de un partido de grupo con estilo competitivo.
class GroupMatchCard extends StatelessWidget {
  final GroupStageMatchModel match;
  final bool isOrganizer;
  final Map<String, String> playerNames;
  final Function(String matchId)? onRecordResult;

  const GroupMatchCard({
    super.key,
    required this.match,
    required this.playerNames,
    this.isOrganizer = false,
    this.onRecordResult,
  });

  bool get _isCompleted => match.winnerId != null;

  @override
  Widget build(BuildContext context) {
    return FrostedSurface(
      margin: const EdgeInsets.only(bottom: 16),
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: (isOrganizer && !_isCompleted && onRecordResult != null)
            ? () => onRecordResult!(match.id)
            : null,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildMatchHeader(theme),
              const SizedBox(height: 16),
              _buildPlayersSection(context, theme),
              const SizedBox(height: 16),
              _buildActionSection(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMatchHeader(ThemeData theme) {
    final color = _isCompleted
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 8,
      runSpacing: 8,
      children: [
        TournamentBadge(
          label: _isCompleted ? 'FINALIZADO' : 'PENDIENTE',
          color: color,
          icon: _isCompleted ? Icons.check_circle : Icons.schedule,
        ),
        if (_isCompleted)
          TournamentBadge(label: match.score ?? '', color: color),
      ],
    );
  }

  Widget _buildPlayersSection(BuildContext context, ThemeData theme) {
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final player1 = _buildPlayerCard(
      theme,
      playerNames[match.player1Id] ?? 'Jugador 1',
      match.winnerId == match.player1Id,
    );
    final player2 = _buildPlayerCard(
      theme,
      playerNames[match.player2Id] ?? 'Jugador 2',
      match.winnerId == match.player2Id,
    );
    final versus = Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        'VS',
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [player1, versus, player2],
      );
    }
    return Row(
      children: [
        Expanded(child: player1),
        versus,
        Expanded(child: player2),
      ],
    );
  }

  Widget _buildPlayerCard(ThemeData theme, String playerName, bool isWinner) {
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner
            ? colors.primaryContainer
            : colors.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? colors.primary : colors.outlineVariant,
          width: isWinner ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          if (isWinner) ...[
            Icon(Icons.emoji_events, color: colors.primary),
            const SizedBox(height: 8),
          ],
          Text(
            playerName,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
            ),
          ),
          if (isWinner) ...[
            const SizedBox(height: 4),
            Text(
              'GANADOR',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionSection(ThemeData theme) {
    if (_isCompleted) {
      return const SizedBox.shrink();
    }

    final canRecord = isOrganizer && onRecordResult != null;
    final color = canRecord
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface;

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            canRecord ? Icons.sports_tennis : Icons.hourglass_empty,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              canRecord ? 'REGISTRAR RESULTADO' : 'Esperando resultado',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
