import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../providers/tournaments_provider.dart';
import '../widgets/category_card.dart';
import '../widgets/tournament_badge.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/models/tournament_model.dart';

/// Pantalla que muestra el detalle de un torneo específico.
class TournamentDetailScreen extends ConsumerWidget {
  final String tournamentId;

  const TournamentDetailScreen({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournamentAsync = ref.watch(tournamentDetailProvider(tournamentId));

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Detalle del Torneo'),
      ),
      actions: [
        if (ref.watch(currentUserProvider)?.isTenantAdmin ?? false)
          tournamentAsync.when(
            data: (tournament) => IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                await context.push(
                  '/tournaments/${tournament.id}/edit',
                  extra: tournament,
                );
                // Refrescar al volver
                if (context.mounted) {
                  ref
                      .read(tournamentDetailProvider(tournamentId).notifier)
                      .refresh();
                }
              },
              tooltip: 'Editar Torneo',
            ),
            loading: () => const SizedBox(),
            error: (_, _) => const SizedBox(),
          ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.read(tournamentDetailProvider(tournamentId).notifier).refresh();
          },
        ),
      ],
      body: Builder(
        builder: (context) => tournamentAsync.when(
          data: (tournament) => _buildContent(context, ref, tournament),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              _buildErrorState(context, ref, error.toString()),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    TournamentModel tournament,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        await ref
            .read(tournamentDetailProvider(tournamentId).notifier)
            .refresh();
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, ref, tournament),
            const SizedBox(height: 24),
            _buildInfoSection(context, tournament),
            const SizedBox(height: 24),
            _buildCategoriesSection(context, ref, tournament),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    TournamentModel tournament,
  ) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return FrostedSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.emoji_events,
                size: 40,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  tournament.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildStatusChip(context, tournament.status),
              if (!(user?.isTenantAdmin ?? false) &&
                  tournament.isUserEnrolled(user?.id ?? ''))
                _buildEnrolledChip(context),
            ],
          ),
          if (tournament.description != null) ...[
            const SizedBox(height: 16),
            Text(
              tournament.description!,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEnrolledChip(BuildContext context) {
    return TournamentBadge(
      label: 'Inscrito',
      color: Theme.of(context).colorScheme.primary,
      icon: Icons.check_circle,
    );
  }

  Widget _buildStatusChip(BuildContext context, TournamentStatus status) {
    final (color, label, icon) = _getStatusInfo(
      Theme.of(context).colorScheme,
      status,
    );

    return TournamentBadge(label: label, color: color, icon: icon);
  }

  (Color, String, IconData) _getStatusInfo(
    ColorScheme colors,
    TournamentStatus status,
  ) {
    switch (status) {
      case TournamentStatus.draft:
        return (colors.primary, 'Inscripciones Abiertas', Icons.how_to_reg);
      case TournamentStatus.inProgress:
        return (colors.primary, 'En Curso', Icons.sports_tennis);
      case TournamentStatus.completed:
        return (colors.onSurface, 'Finalizado', Icons.check_circle);
      case TournamentStatus.cancelled:
        return (colors.error, 'Cancelado', Icons.cancel);
    }
  }

  Widget _buildInfoSection(BuildContext context, TournamentModel tournament) {
    final dateFormatter = DateFormat('EEEE, d MMMM yyyy', 'es');

    return FrostedSurface(
      padding: const EdgeInsets.all(16),
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Información',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              context,
              Icons.calendar_today,
              'Inicio',
              dateFormatter.format(tournament.startDate),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              context,
              Icons.event,
              'Fin',
              dateFormatter.format(tournament.endDate),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              context,
              Icons.category,
              'Categorías',
              '${tournament.categories.length}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final style = Theme.of(context).textTheme.bodyMedium;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text('$label:', style: style),
              Text(value, style: style?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesSection(
    BuildContext context,
    WidgetRef ref,
    TournamentModel tournament,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Categorías',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...tournament.categories.map((category) {
          return CategoryCard(
            category: category,
            tournamentId: tournamentId,
            tournamentStatus: tournament.status,
            onEnroll: () => _handleEnroll(context, ref, category.id!),
            onViewBracket: () {
              context.push('/tournaments/$tournamentId/bracket/${category.id}');
            },
            onGenerateBracket: category.id != null
                ? () {
                    _handleGenerateBracket(context, ref, category.id!);
                  }
                : null,
            onConfigureGroups: category.id != null
                ? () {
                    context.push(
                      '/tournaments/$tournamentId/categories/${category.id}/groups/config',
                      extra: {
                        'totalParticipants': category.participants.length,
                      },
                    );
                  }
                : null,
            onViewGroups: category.id != null
                ? () {
                    context.push(
                      '/tournaments/$tournamentId/categories/${category.id}/groups',
                      extra: {
                        'isOrganizer':
                            ref.read(currentUserProvider)?.isTenantAdmin ??
                            false,
                      },
                    );
                  }
                : null,
          );
        }),
      ],
    );
  }

  Future<void> _handleEnroll(
    BuildContext context,
    WidgetRef ref,
    String categoryId,
  ) async {
    try {
      final scaffoldMessenger = ScaffoldMessenger.of(context);

      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Procesando inscripción...')),
      );

      await ref
          .read(tournamentDetailProvider(tournamentId).notifier)
          .enrollInCategory(categoryId);

      if (context.mounted) {
        scaffoldMessenger.clearSnackBars();
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('¡Inscripción exitosa!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String error) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FrostedSurface(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Error al cargar el torneo',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(height: 8),
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    ref
                        .read(tournamentDetailProvider(tournamentId).notifier)
                        .refresh();
                  },
                  child: const Text('Reintentar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleGenerateBracket(
    BuildContext context,
    WidgetRef ref,
    String categoryId,
  ) async {
    try {
      final scaffoldMessenger = ScaffoldMessenger.of(context);

      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Generando bracket...')),
      );

      await ref
          .read(tournamentDetailProvider(tournamentId).notifier)
          .generateBracket(categoryId);

      if (context.mounted) {
        scaffoldMessenger.clearSnackBars();
        context.push('/tournaments/$tournamentId/bracket/$categoryId');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar bracket: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
