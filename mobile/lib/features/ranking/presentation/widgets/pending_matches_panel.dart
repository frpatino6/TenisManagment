import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        children: [
          for (final match in matches)
            _PendingMatchCard(
              match: match,
              onResolve: busy
                  ? null
                  : (confirm) => _resolve(context, ref, match.id, confirm),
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

class _PendingMatchCard extends StatelessWidget {
  final PendingMatch match;
  final ValueChanged<bool>? onResolve;

  const _PendingMatchCard({required this.match, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    final result = match.iWon ? 'Ganaste' : 'Perdiste';

    return Card(
      color: const Color(0xFF1E1E1E),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$result contra ${match.opponentName} (${match.score})',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            if (match.canConfirm)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: onResolve == null
                        ? null
                        : () => onResolve!(false),
                    child: const Text('Rechazar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: onResolve == null
                        ? null
                        : () => onResolve!(true),
                    child: const Text('Confirmar'),
                  ),
                ],
              )
            else
              Text(
                'Esperando confirmación de ${match.opponentName}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
