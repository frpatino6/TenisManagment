import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../domain/models/club_pending_match.dart';
import '../providers/match_providers.dart';

class ClubPendingMatchesPanel extends ConsumerWidget {
  const ClubPendingMatchesPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncMatches = ref.watch(clubPendingMatchesProvider);
    final matches = asyncMatches.value ?? const <ClubPendingMatch>[];
    final busy = ref.watch(recordMatchActionProvider).isLoading;
    if (asyncMatches.hasError || matches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FrostedPanel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          borderRadius: BorderRadius.circular(18),
          child: Builder(
            builder: (context) => Semantics(
              header: true,
              child: Text(
                'Partidos por validar',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: FrostedInk.of(context).ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        for (final match in matches)
          _ClubPendingMatchCard(
            match: match,
            onResolve: busy
                ? null
                : (confirm) => _resolve(context, ref, match.id, confirm),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    String matchId,
    bool confirm,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    await ref
        .read(recordMatchActionProvider.notifier)
        .resolve(matchId, confirm: confirm);
    final error = container.read(recordMatchActionProvider).error;
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error != null
              ? 'No se pudo guardar el resultado. Inténtalo de nuevo.'
              : confirm
              ? 'Resultado confirmado'
              : 'Resultado rechazado',
        ),
      ),
    );
  }
}

class _ClubPendingMatchCard extends StatelessWidget {
  final ClubPendingMatch match;
  final ValueChanged<bool>? onResolve;

  const _ClubPendingMatchCard({required this.match, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    return FrostedPanel(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      child: Builder(
        builder: (context) {
          final ink = FrostedInk.of(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${match.winnerName} vs ${match.loserName} (${match.score})',
                style: TextStyle(color: ink.ink, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Reportó: ${match.reportedByName} · hace ${match.hoursWaiting} h',
                style: TextStyle(color: ink.ink, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '${match.hoursWaiting} h sin respuesta',
                style: TextStyle(
                  color: ink.danger,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                overflowSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: onResolve == null
                        ? null
                        : () => onResolve!(false),
                    style: FrostedPanel.buttonStyle(context),
                    child: const Text('Rechazar'),
                  ),
                  OutlinedButton(
                    onPressed: onResolve == null
                        ? null
                        : () => onResolve!(true),
                    style: FrostedPanel.buttonStyle(context, emphasized: true),
                    child: const Text('Confirmar'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
