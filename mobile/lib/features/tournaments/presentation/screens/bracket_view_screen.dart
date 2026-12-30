import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/tournaments_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/bracket_tree_widget.dart';
import '../widgets/tournament_match_result_dialog.dart';
import '../widgets/tournament_state_message.dart';
import '../../../../core/widgets/frosted_dialog_theme.dart';
import '../../../../core/widgets/frosted_palette_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/exceptions/network_exception.dart';
import '../../domain/models/bracket_model.dart';
import '../widgets/tournament_snack_bar.dart';

class BracketViewScreen extends ConsumerStatefulWidget {
  final String tournamentId;
  final String categoryId;

  const BracketViewScreen({
    super.key,
    required this.tournamentId,
    required this.categoryId,
  });

  @override
  ConsumerState<BracketViewScreen> createState() => _BracketViewScreenState();
}

class _BracketViewScreenState extends ConsumerState<BracketViewScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final bracketAsync = ref.watch(
      bracketProvider(widget.tournamentId, widget.categoryId),
    );

    return Stack(
      children: [
        FrostedScaffold(
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Cuadro del Torneo'),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(
                  bracketProvider(widget.tournamentId, widget.categoryId),
                );
              },
            ),
            if (ref.watch(currentUserProvider)?.isTenantAdmin ?? false)
              bracketAsync.maybeWhen(
                data: (bracket) => bracket != null
                    ? Builder(
                        builder: (context) => IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          tooltip: 'Reiniciar Cuadro',
                          onPressed: () => _handleResetBracket(context, ref),
                        ),
                      )
                    : const SizedBox.shrink(),
                orElse: () => const SizedBox.shrink(),
              ),
          ],
          body: bracketAsync.when(
            data: (bracket) {
              if (bracket == null || bracket.matches.isEmpty) {
                return TournamentStateMessage(
                  icon: Icons.account_tree_outlined,
                  title: bracket == null
                      ? 'El cuadro no ha sido generado'
                      : 'El cuadro está vacío',
                  actionLabel: 'Volver al Torneo',
                  onAction: () => context.pop(),
                );
              }
              return InteractiveViewer(
                constrained: false,
                boundaryMargin: const EdgeInsets.all(100),
                minScale: 0.1,
                maxScale: 2.0,
                child: Column(
                  children: [
                    if (bracket.status == BracketStatus.completed)
                      Builder(
                        builder: (context) =>
                            _buildChampionCelebration(context, bracket),
                      ),
                    BracketTreeWidget(
                      bracket: bracket,
                      onMatchTap:
                          !(ref.watch(currentUserProvider)?.isTenantAdmin ??
                              false)
                          ? null
                          : (match) async {
                              final isBye =
                                  match.player1Id == null ||
                                  match.player2Id == null;
                              if (isBye && match.winnerId != null) {
                                final nextMatch = match.nextMatchId != null
                                    ? bracket.matches
                                          .where(
                                            (m) => m.id == match.nextMatchId,
                                          )
                                          .firstOrNull
                                    : null;

                                final alreadyAdvanced =
                                    nextMatch != null &&
                                    (nextMatch.player1Id == match.winnerId ||
                                        nextMatch.player2Id == match.winnerId);

                                if (alreadyAdvanced) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Este avance por BYE ya fue procesado.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                              }

                              final result =
                                  await showDialog<Map<String, dynamic>>(
                                    context: context,
                                    builder: (_) => FrostedDialogTheme(
                                      palette: ref.read(frostedPaletteProvider),
                                      child: TournamentMatchResultDialog(
                                        match: match,
                                        player1Name: match.player1Name,
                                        player2Name: match.player2Name,
                                      ),
                                    ),
                                  );

                              if (result != null) {
                                setState(() => _isProcessing = true);
                                try {
                                  await ref
                                      .read(
                                        bracketProvider(
                                          widget.tournamentId,
                                          widget.categoryId,
                                        ).notifier,
                                      )
                                      .recordMatchResult(
                                        matchId: match.id,
                                        winnerId: result['winnerId'] as String,
                                        score: result['score'] as String,
                                      );

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      tournamentSnackBar(
                                        context,
                                        'Resultado registrado exitosamente',
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      tournamentSnackBar(
                                        context,
                                        'Error: ${e.toString()}',
                                        isError: true,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _isProcessing = false);
                                  }
                                }
                              }
                            },
                    ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) {
              debugPrint('BracketView Error: $error');

              String errorMessage = error.toString();
              bool isNotFound = false;

              if (error is NetworkException &&
                  error.code == 'SERVER_ERROR_404') {
                isNotFound = true;
                errorMessage = 'El cuadro no existe para esta categoría.';
              } else if (error.toString().contains('404')) {
                isNotFound = true;
                errorMessage = 'El cuadro no existe para esta categoría.';
              }

              return TournamentStateMessage(
                icon: isNotFound
                    ? Icons.content_paste_off
                    : Icons.error_outline,
                title: isNotFound ? 'Bracket no encontrado' : 'Error al cargar',
                message: errorMessage,
                actionLabel: 'Reintentar',
                onAction: () {
                  ref.invalidate(
                    bracketProvider(widget.tournamentId, widget.categoryId),
                  );
                },
              );
            },
          ),
        ),
        if (_isProcessing)
          FrostedDialogTheme(
            palette: ref.watch(frostedPaletteProvider),
            child: ColoredBox(
              color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.5),
              child: const Center(
                child: Dialog(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Procesando resultado...',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Estamos actualizando el cuadro',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChampionCelebration(BuildContext context, BracketModel bracket) {
    final finalMatch = bracket.matches
        .where((m) => m.nextMatchId == null)
        .firstOrNull;
    if (finalMatch == null || finalMatch.winnerId == null) {
      return const SizedBox.shrink();
    }

    final championName = finalMatch.winnerId == finalMatch.player1Id
        ? finalMatch.player1Name
        : finalMatch.player2Name;
    final theme = Theme.of(context);

    return SizedBox(
      width: 328,
      child: FrostedSurface(
        margin: const EdgeInsets.only(top: 40, bottom: 20),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.emoji_events,
              color: theme.colorScheme.primary,
              size: 60,
            ),
            const SizedBox(height: 16),
            Text(
              '¡CAMPEÓN!',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              championName ?? 'Desconocido',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Text(
              'Torneo Finalizado',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleResetBracket(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => FrostedDialogTheme(
        palette: ref.read(frostedPaletteProvider),
        child: AlertDialog(
          scrollable: true,
          title: const Text('¿Reiniciar Cuadro?'),
          content: const Text(
            'Esta acción eliminará el cuadro actual y todos sus enfrentamientos. '
            'Solo podrás hacerlo si no hay resultados registrados.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCELAR'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('REINICIAR'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      setState(() => _isProcessing = true);
      try {
        await ref
            .read(
              bracketProvider(widget.tournamentId, widget.categoryId).notifier,
            )
            .deleteBracket();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            tournamentSnackBar(context, 'Cuadro reiniciado exitosamente'),
          );
          // Volver a la pantalla anterior ya que el cuadro ya no existe
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            tournamentSnackBar(
              context,
              'Error: ${e.toString()}',
              isError: true,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isProcessing = false);
        }
      }
    }
  }
}
