import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../matches/domain/models/club_player.dart';
import '../../../matches/presentation/providers/match_providers.dart';
import '../../../matches/presentation/screens/report_match_screen.dart';

void openMatchReport(
  BuildContext context, {
  ClubPlayer? opponent,
  required bool isStaff,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReportMatchScreen(opponent: opponent, isStaff: isStaff),
    ),
  );
}

/// El club elige a los dos jugadores en el formulario; el alumno elige primero
/// a su rival entre todos los alumnos del club.
Future<void> startMatchReport(
  BuildContext context, {
  required bool isStaff,
}) async {
  if (isStaff) {
    openMatchReport(context, isStaff: true);
    return;
  }
  final opponent = await showModalBottomSheet<ClubPlayer>(
    context: context,
    builder: (_) => const _OpponentPicker(),
  );
  if (opponent == null || !context.mounted) return;
  openMatchReport(context, opponent: opponent, isStaff: false);
}

class _OpponentPicker extends ConsumerWidget {
  const _OpponentPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(opponentsProvider)
        .when(
          data: (players) => players.isEmpty
              ? const _PickerMessage('No hay otros alumnos en el club')
              : ListView(
                  shrinkWrap: true,
                  children: [
                    const ListTile(title: Text('¿Contra quién jugaste?')),
                    for (final player in players)
                      ListTile(
                        leading: CircleAvatar(child: Text(player.name[0])),
                        title: Text(player.name),
                        onTap: () => Navigator.of(context).pop(player),
                      ),
                  ],
                ),
          loading: () => const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) =>
              const _PickerMessage('No se pudieron cargar los jugadores'),
        );
  }
}

class _PickerMessage extends StatelessWidget {
  final String text;

  const _PickerMessage(this.text);

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 160, child: Center(child: Text(text)));
  }
}
