import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/tournaments_provider.dart';
import '../widgets/tournament_card.dart';

/// Pantalla que muestra la lista de torneos disponibles.
class TournamentsListScreen extends ConsumerWidget {
  const TournamentsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournamentsAsync = ref.watch(tournamentsProvider);

    return FrostedScaffold(
      title: const Text('Torneos'),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.read(tournamentsProvider.notifier).refresh();
          },
        ),
      ],
      body: tournamentsAsync.when(
        data: (tournaments) {
          if (tournaments.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(tournamentsProvider.notifier).refresh();
            },
            child: CustomScrollView(
              slivers: [
                GlassSliverList(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: tournaments.length,
                  itemBuilder: (context, index) {
                    final tournament = tournaments[index];
                    final userId = ref.watch(currentUserProvider)?.id ?? '';

                    return TournamentCard(
                      tournament: tournament,
                      isEnrolled: tournament.isUserEnrolled(userId),
                      onTap: () {
                        context.push('/tournaments/${tournament.id}');
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _buildErrorState(error.toString()),
      ),
      floatingActionButton:
          ref.watch(currentUserProvider)?.role == 'tenant_admin'
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/tournaments/create'),
              label: const Text('Nuevo Torneo'),
              icon: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return _buildMessage(
      icon: Icons.emoji_events_outlined,
      title: 'No hay torneos disponibles',
      detail: 'Los torneos aparecerán aquí cuando estén disponibles',
    );
  }

  Widget _buildErrorState(String error) {
    return _buildMessage(
      icon: Icons.error_outline,
      title: 'Error al cargar torneos',
      detail: error,
      isError: true,
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String detail,
    bool isError = false,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FrostedSurface(
          padding: const EdgeInsets.all(24),
          child: Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final color = isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurface;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 64, color: color),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
