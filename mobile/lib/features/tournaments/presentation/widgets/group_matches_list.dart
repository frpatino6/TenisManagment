import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/group_stage_model.dart';
import '../dialogs/group_match_result_dialog.dart';
import 'group_match_card.dart';
import 'labeled_field.dart';
import 'tournament_state_message.dart';

/// Widget que muestra la lista de partidos de grupos.
class GroupMatchesList extends ConsumerStatefulWidget {
  final List<GroupModel> groups;
  final bool isOrganizer;
  final String tournamentId;
  final String categoryId;

  const GroupMatchesList({
    super.key,
    required this.groups,
    required this.isOrganizer,
    required this.tournamentId,
    required this.categoryId,
  });

  @override
  ConsumerState<GroupMatchesList> createState() => _GroupMatchesListState();
}

class _GroupMatchesListState extends ConsumerState<GroupMatchesList> {
  int _selectedGroupIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.groups.isEmpty) {
      return const TournamentStateMessage(
        icon: Icons.group_off_outlined,
        title: 'No hay grupos disponibles',
      );
    }

    final selectedGroup = widget.groups[_selectedGroupIndex];

    // Mapa de nombres de jugadores para este grupo
    final playerNames = {
      for (var standing in selectedGroup.standings)
        standing.playerId:
            standing.playerName ?? 'Jugador ${standing.playerId}',
    };

    return Column(
      children: [
        // Selector de grupo
        Padding(
          padding: const EdgeInsets.all(16),
          child: LabeledField(
            label: 'Seleccionar Grupo',
            child: DropdownButtonFormField<int>(
              initialValue: _selectedGroupIndex,
              isExpanded: true,
              itemHeight: null,
              items: widget.groups.asMap().entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value.name),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedGroupIndex = value;
                  });
                }
              },
            ),
          ),
        ),
        Expanded(
          child: selectedGroup.matches.isEmpty
              ? const TournamentStateMessage(
                  icon: Icons.sports_tennis,
                  title: 'No hay partidos generados para este grupo',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: selectedGroup.matches.length,
                  itemBuilder: (context, index) {
                    final match = selectedGroup.matches[index];
                    return GroupMatchCard(
                      match: match,
                      playerNames: playerNames,
                      isOrganizer: widget.isOrganizer,
                      onRecordResult: widget.isOrganizer
                          ? (matchId) =>
                                _showRecordResultDialog(match, playerNames)
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showRecordResultDialog(
    GroupStageMatchModel match,
    Map<String, String> playerNames,
  ) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => GroupMatchResultDialog(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
        match: match,
        playerNames: playerNames,
      ),
    );
  }
}
