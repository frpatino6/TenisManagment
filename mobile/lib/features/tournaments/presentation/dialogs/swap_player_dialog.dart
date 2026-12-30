import 'package:flutter/material.dart';

import '../../domain/models/group_stage_model.dart';

/// Resultado del diálogo de intercambio de jugadores.
class SwapPlayerResult {
  final String participant2Id;
  final String group2Id;

  const SwapPlayerResult({
    required this.participant2Id,
    required this.group2Id,
  });
}

/// Diálogo para seleccionar un jugador con quien intercambiar.
class SwapPlayerDialog extends StatelessWidget {
  final String currentPlayerId;
  final String currentGroupId;
  final List<GroupModel> otherGroups;

  const SwapPlayerDialog({
    super.key,
    required this.currentPlayerId,
    required this.currentGroupId,
    required this.otherGroups,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(16),
      title: const Text('Intercambiar con...'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, group) in otherGroups.indexed) ...[
              if (index > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  group.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              ...group.standings.map((standing) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    standing.playerName ?? 'Jugador ${standing.playerId}',
                  ),
                  subtitle: standing.playerElo != null
                      ? Text('ELO: ${standing.playerElo!.toStringAsFixed(0)}')
                      : null,
                  trailing: const Icon(Icons.swap_horiz, size: 20),
                  onTap: () {
                    Navigator.of(context).pop(
                      SwapPlayerResult(
                        participant2Id: standing.playerId,
                        group2Id: group.id,
                      ),
                    );
                  },
                );
              }),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCELAR'),
        ),
      ],
    );
  }
}
