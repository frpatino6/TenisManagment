import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../matches/domain/models/pending_match.dart';
import '../../../matches/presentation/providers/match_providers.dart';

class PendingMatchesPanel extends ConsumerWidget {
  const PendingMatchesPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(pendingMatchesProvider).value ?? const [];
    final busy = ref.watch(recordMatchActionProvider).isLoading;
    if (matches.isEmpty) return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 220),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        children: [
          GlassListPanel(
            rows: [
              for (final match in matches)
                _PendingMatchRow(
                  match: match,
                  onResolve: busy
                      ? null
                      : (confirm) => _resolve(context, ref, match.id, confirm),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    String matchId,
    bool confirm,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final action = ref.read(recordMatchActionProvider.notifier);
    await action.resolve(matchId, confirm: confirm);
    final error = ref.read(recordMatchActionProvider).error;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error != null
              ? 'Error: $error'
              : confirm
              ? 'Resultado confirmado'
              : 'Resultado rechazado',
        ),
      ),
    );
  }
}

class _PendingMatchRow extends StatelessWidget {
  final PendingMatch match;
  final ValueChanged<bool>? onResolve;

  const _PendingMatchRow({required this.match, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    final result = match.iWon ? 'Ganaste' : 'Perdiste';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassListRow(
          leading: const GlassListIconBlock(icon: Icons.sports_tennis),
          title: '$result contra ${match.opponentName} (${match.score})',
          subtitles: [
            if (!match.canConfirm)
              'Esperando confirmación de ${match.opponentName}',
          ],
        ),
        if (match.canConfirm)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: onResolve == null ? null : () => onResolve!(false),
                  child: const Text('Rechazar'),
                ),
                FilledButton(
                  onPressed: onResolve == null ? null : () => onResolve!(true),
                  child: const Text('Confirmar'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
