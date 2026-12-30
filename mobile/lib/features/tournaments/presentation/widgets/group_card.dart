import 'package:flutter/material.dart';

import '../../domain/models/group_stage_model.dart';
import '../../../../core/widgets/frosted_scaffold.dart';

/// Callback para mover un participante entre grupos.
typedef OnMoveParticipant =
    void Function(String participantId, String fromGroupId, String toGroupId);

/// Callback para intercambiar participantes entre grupos.
typedef OnSwapParticipant =
    void Function(String participant1Id, String group1Id);

/// Widget que muestra una card de un grupo con sus participantes.
class GroupCard extends StatelessWidget {
  final GroupModel group;
  final bool showQualified;
  final VoidCallback? onTap;
  final bool isOrganizer;
  final GroupStageStatus? status;
  final List<GroupModel> otherGroups;
  final OnMoveParticipant? onMoveParticipant;
  final OnSwapParticipant? onSwapParticipant;

  const GroupCard({
    super.key,
    required this.group,
    this.showQualified = false,
    this.onTap,
    this.isOrganizer = false,
    this.status,
    this.otherGroups = const [],
    this.onMoveParticipant,
    this.onSwapParticipant,
  });

  bool get _isEditMode => isOrganizer && status == GroupStageStatus.draft;

  @override
  Widget build(BuildContext context) {
    return FrostedSurface(
      margin: const EdgeInsets.only(bottom: 16),
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final badgeSize = MediaQuery.textScalerOf(context).scale(16) + 16;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.group, color: colors.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          group.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${group.participants.length} jugadores',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const Divider(height: 24),
              ...group.standings.map((standing) {
                final isQualified =
                    showQualified && standing.qualifiedForKnockout;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isQualified
                        ? colors.primaryContainer
                        : colors.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: isQualified
                        ? Border.all(color: colors.primary, width: 2)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: badgeSize,
                        height: badgeSize,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isQualified
                              ? colors.primary
                              : colors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${standing.position + 1}',
                          style: TextStyle(
                            color: isQualified
                                ? colors.onPrimary
                                : colors.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              standing.playerName ??
                                  'Jugador ${standing.playerId}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${standing.wins}G ${standing.draws}E ${standing.losses}P',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                Text(
                                  '${standing.points} pts',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Sets: ${standing.setsWon}-${standing.setsLost}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isQualified) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.check_circle, color: colors.primary),
                      ],
                      if (_isEditMode && otherGroups.isNotEmpty)
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert),
                          tooltip: 'Opciones',
                          onSelected: (value) {
                            if (value == 'swap') {
                              onSwapParticipant?.call(
                                standing.playerId,
                                group.id,
                              );
                            } else if (value.startsWith('move:')) {
                              final toGroupId = value.substring(5);
                              onMoveParticipant?.call(
                                standing.playerId,
                                group.id,
                                toGroupId,
                              );
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'swap',
                              child: Row(
                                children: [
                                  Icon(Icons.swap_horiz, size: 20),
                                  SizedBox(width: 8),
                                  Flexible(child: Text('Intercambiar con...')),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            ...otherGroups.map(
                              (g) => PopupMenuItem(
                                value: 'move:${g.id}',
                                child: Row(
                                  children: [
                                    const Icon(Icons.arrow_forward, size: 20),
                                    const SizedBox(width: 8),
                                    Flexible(child: Text('Mover al ${g.name}')),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
