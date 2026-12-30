import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/group_stage_model.dart';
import '../dialogs/swap_player_dialog.dart';
import '../providers/group_stage_provider.dart';
import '../providers/tournaments_provider.dart';
import '../widgets/group_card.dart';
import '../widgets/group_matches_list.dart';
import '../widgets/standings_table.dart';
import '../widgets/tournament_state_message.dart';
import '../../../../core/widgets/frosted_dialog_theme.dart';
import '../../../../core/widgets/frosted_palette_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/tournament_snack_bar.dart';

/// Pantalla para visualizar la fase de grupos de un torneo.
///
/// Muestra 3 tabs:
/// - Grupos: Vista de grupos con participantes
/// - Partidos: Fixtures por grupo
/// - Clasificación: Tabla de posiciones
class GroupStageViewScreen extends ConsumerStatefulWidget {
  final String tournamentId;
  final String categoryId;
  final bool isOrganizer;

  const GroupStageViewScreen({
    super.key,
    required this.tournamentId,
    required this.categoryId,
    this.isOrganizer = false,
  });

  @override
  ConsumerState<GroupStageViewScreen> createState() =>
      _GroupStageViewScreenState();
}

class _GroupStageViewScreenState extends ConsumerState<GroupStageViewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupStageAsync = ref.watch(
      groupStageProvider(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
      ),
    );

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Fase de Grupos'),
      ),
      actions: [
        if (widget.isOrganizer)
          Builder(
            builder: (context) => IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              tooltip: 'Reiniciar Fase de Grupos',
              onPressed: _handleResetGroups,
            ),
          ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.invalidate(
              groupStageProvider(
                tournamentId: widget.tournamentId,
                categoryId: widget.categoryId,
              ),
            );
          },
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.center,
        tabs: const [
          Tab(icon: Icon(Icons.group), text: 'Grupos'),
          Tab(icon: Icon(Icons.sports_tennis), text: 'Partidos'),
          Tab(icon: Icon(Icons.leaderboard), text: 'Clasificación'),
        ],
      ),
      body: groupStageAsync.when(
        data: (groupStage) {
          if (groupStage == null) {
            return const TournamentStateMessage(
              icon: Icons.group_off_outlined,
              title: 'No se ha generado la fase de grupos',
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildGroupsTab(groupStage),
              _buildMatchesTab(groupStage),
              Builder(
                builder: (context) => _buildStandingsTab(context, groupStage),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => TournamentStateMessage(
          icon: Icons.error_outline,
          title: 'Error: $error',
          actionLabel: 'Reintentar',
          onAction: () => ref.invalidate(groupStageProvider),
        ),
      ),
      floatingActionButton: groupStageAsync.maybeWhen(
        data: (groupStage) {
          if (groupStage != null && widget.isOrganizer) {
            if (groupStage.status == GroupStageStatus.draft) {
              return FloatingActionButton.extended(
                onPressed: _confirmLockGroups,
                icon: const Icon(Icons.lock_outline),
                label: _fabLabel('Confirmar Grupos'),
              );
            } else if (groupStage.status == GroupStageStatus.inProgress ||
                groupStage.status == GroupStageStatus.locked ||
                groupStage.status == GroupStageStatus.completed) {
              final allCompleted = _areAllMatchesCompleted(groupStage);
              return FloatingActionButton.extended(
                onPressed: allCompleted
                    ? _confirmAdvanceToKnockout
                    : () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Debes completar todos los partidos para finalizar la fase de grupos',
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                icon: const Icon(Icons.emoji_events_outlined),
                label: _fabLabel('Finalizar Fase Grupos'),
                backgroundColor: allCompleted
                    ? null
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                foregroundColor: allCompleted
                    ? null
                    : Theme.of(context).colorScheme.onSurface,
              );
            }
          }
          return null;
        },
        orElse: () => null,
      ),
    );
  }

  Widget _fabLabel(String text) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 120,
      ),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
    );
  }

  Widget _themed(Widget dialog) {
    return FrostedDialogTheme(
      palette: ref.read(frostedPaletteProvider),
      child: dialog,
    );
  }

  bool _areAllMatchesCompleted(GroupStageModel groupStage) {
    for (final group in groupStage.groups) {
      for (final match in group.matches) {
        if (!match.isCompleted) return false;
      }
    }
    return true;
  }

  Future<void> _confirmAdvanceToKnockout() async {
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _themed(
        AlertDialog(
          scrollable: true,
          title: const Text('¿Finalizar Fase de Grupos?'),
          content: const Text(
            'Esto generará el bracket final basado en los resultados. '
            'Asegúrate de que todos los marcadores sean correctos.\n\n'
            'Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Finalizar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      try {
        // Mostrar loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );

        await ref
            .read(groupStageGeneratorProvider.notifier)
            .advanceToKnockout(
              tournamentId: widget.tournamentId,
              categoryId: widget.categoryId,
            );

        if (mounted) {
          // Cerrar loading usando navegador raíz
          Navigator.of(context, rootNavigator: true).pop();

          // Invalidar el provider del torneo para que se refresque
          ref.invalidate(tournamentDetailProvider(widget.tournamentId));

          ScaffoldMessenger.of(context).showSnackBar(
            tournamentSnackBar(context, 'Bracket generado exitosamente'),
          );

          // Ir directamente a la pantalla del bracket
          if (context.mounted) {
            context.pushReplacement(
              '/tournaments/${widget.tournamentId}/bracket/${widget.categoryId}',
            );
          }
        }
      } catch (e) {
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            tournamentSnackBar(
              context,
              'Error: ${e.toString()}',
              isError: true,
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmLockGroups() async {
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _themed(
        AlertDialog(
          scrollable: true,
          title: const Text('¿Confirmar Grupos?'),
          content: const Text(
            'Una vez confirmados, no podrás mover jugadores entre grupos y se generarán todos los partidos automáticamente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar y Generar Partidos'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;

      try {
        final generator = ref.read(groupStageGeneratorProvider.notifier);
        await generator.lockGroups(
          tournamentId: widget.tournamentId,
          categoryId: widget.categoryId,
        );

        if (!mounted) return;

        // Invalidar el provider y esperar a que se carguen los nuevos datos
        final provider = groupStageProvider(
          tournamentId: widget.tournamentId,
          categoryId: widget.categoryId,
        );
        ref.invalidate(provider);
        await ref.read(provider.future);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          tournamentSnackBar(
            context,
            'Grupos confirmados y partidos generados con éxito',
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          tournamentSnackBar(
            context,
            'Error al confirmar grupos: $e',
            isError: true,
          ),
        );
      }
    }
  }

  Widget _buildGroupsTab(GroupStageModel groupStage) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: groupStage.groups.length,
      itemBuilder: (context, index) {
        final group = groupStage.groups[index];
        final otherGroups = groupStage.groups
            .where((g) => g.id != group.id)
            .toList();

        return GroupCard(
          group: group,
          status: groupStage.status,
          isOrganizer: widget.isOrganizer,
          otherGroups: otherGroups,
          showQualified: groupStage.status == GroupStageStatus.completed,
          onMoveParticipant: (participantId, fromGroupId, toGroupId) =>
              _handleMoveParticipant(participantId, fromGroupId, toGroupId),
          onSwapParticipant: (participantId, groupId) =>
              _handleSwapParticipant(participantId, groupId, otherGroups),
          onTap: () {
            // Navegar a detalles del grupo si es necesario
          },
        );
      },
    );
  }

  Future<void> _handleMoveParticipant(
    String participantId,
    String fromGroupId,
    String toGroupId,
  ) async {
    if (!mounted) return;
    try {
      final generator = ref.read(groupStageGeneratorProvider.notifier);
      await generator.moveParticipant(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
        participantId: participantId,
        fromGroupId: fromGroupId,
        toGroupId: toGroupId,
      );

      if (!mounted) return;

      // Invalidar el provider y esperar a que se carguen los nuevos datos
      final provider = groupStageProvider(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
      );
      ref.invalidate(provider);
      await ref.read(provider.future);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(context, 'Participante movido con éxito'),
      );
    } catch (e) {
      if (!mounted) return;
      // Extraer el mensaje de error limpio
      String errorMessage = e.toString();
      if (errorMessage.contains('message:')) {
        // Extraer solo el mensaje del NetworkException
        final match = RegExp(r'message:\s*([^,\]]+)').firstMatch(errorMessage);
        if (match != null) {
          errorMessage = match.group(1)?.trim() ?? errorMessage;
        }
      } else if (errorMessage.startsWith('Exception:')) {
        errorMessage = errorMessage.replaceFirst('Exception:', '').trim();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(
          context,
          errorMessage,
          isError: true,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _handleSwapParticipant(
    String participant1Id,
    String group1Id,
    List<GroupModel> otherGroups,
  ) async {
    if (!mounted) return;

    final result = await showDialog<SwapPlayerResult>(
      context: context,
      builder: (context) => _themed(
        SwapPlayerDialog(
          currentPlayerId: participant1Id,
          currentGroupId: group1Id,
          otherGroups: otherGroups,
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      final generator = ref.read(groupStageGeneratorProvider.notifier);
      await generator.swapParticipants(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
        participant1Id: participant1Id,
        group1Id: group1Id,
        participant2Id: result.participant2Id,
        group2Id: result.group2Id,
      );

      if (!mounted) return;

      final provider = groupStageProvider(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
      );
      ref.invalidate(provider);
      await ref.read(provider.future);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(context, 'Participantes intercambiados con éxito'),
      );
    } catch (e) {
      if (!mounted) return;
      String errorMessage = e.toString();
      if (errorMessage.contains('message:')) {
        final match = RegExp(r'message:\s*([^,\]]+)').firstMatch(errorMessage);
        if (match != null) {
          errorMessage = match.group(1)?.trim() ?? errorMessage;
        }
      } else if (errorMessage.startsWith('Exception:')) {
        errorMessage = errorMessage.replaceFirst('Exception:', '').trim();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(
          context,
          errorMessage,
          isError: true,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildMatchesTab(GroupStageModel groupStage) {
    return GroupMatchesList(
      groups: groupStage.groups,
      isOrganizer: widget.isOrganizer,
      tournamentId: widget.tournamentId,
      categoryId: widget.categoryId,
    );
  }

  Widget _buildStandingsTab(BuildContext context, GroupStageModel groupStage) {
    final allStandings =
        groupStage.groups.expand((group) => group.standings).toList()
          ..sort((a, b) => b.points.compareTo(a.points));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      child: FrostedSurface(
        padding: const EdgeInsets.all(16),
        child: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Clasificación General',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              StandingsTable(
                standings: allStandings,
                qualifiedCount: groupStage.groups.first.standings
                    .where((s) => s.qualifiedForKnockout)
                    .length,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleResetGroups() async {
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _themed(
        AlertDialog(
          scrollable: true,
          title: const Text('¿Reiniciar Fase de Grupos?'),
          content: const Text(
            'Esta acción eliminará todos los grupos y partidos de esta categoría. '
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
      if (!mounted) return;

      // Mostrar loading de pantalla completa
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _themed(
          const Dialog(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Reiniciando fase de grupos...',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      try {
        await ref
            .read(groupStageGeneratorProvider.notifier)
            .deleteGroupStage(
              tournamentId: widget.tournamentId,
              categoryId: widget.categoryId,
            );

        if (mounted) {
          // Invalidar el provider del torneo para que se refresque al volver
          ref.invalidate(tournamentDetailProvider(widget.tournamentId));

          // Cerrar loading primero usando el navegador raíz (donde vive el diálogo)
          Navigator.of(context, rootNavigator: true).pop();

          // Esperar un frame para asegurar que el diálogo se cerró
          await Future.delayed(const Duration(milliseconds: 100));

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              tournamentSnackBar(
                context,
                'Fase de grupos reiniciada exitosamente',
              ),
            );
            // Volver a la pantalla anterior indicando que hubo cambios
            Navigator.of(context).pop(true);
          }
        }
      } catch (e) {
        if (mounted) {
          // Cerrar loading usando navegador raíz
          Navigator.of(context, rootNavigator: true).pop();

          ScaffoldMessenger.of(context).showSnackBar(
            tournamentSnackBar(
              context,
              'Error: ${e.toString()}',
              isError: true,
            ),
          );
        }
      }
    }
  }
}
