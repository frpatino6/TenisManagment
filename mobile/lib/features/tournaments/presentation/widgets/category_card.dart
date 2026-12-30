import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../domain/models/tournament_model.dart';
import 'tournament_badge.dart';

/// Card que muestra información de una categoría de torneo.
class CategoryCard extends ConsumerWidget {
  final TournamentCategoryModel category;
  final String tournamentId;
  final TournamentStatus tournamentStatus;
  final VoidCallback onEnroll;
  final VoidCallback onViewBracket;
  final VoidCallback? onGenerateBracket;
  final VoidCallback? onConfigureGroups;
  final VoidCallback? onViewGroups;

  const CategoryCard({
    super.key,
    required this.category,
    required this.tournamentId,
    required this.tournamentStatus,
    required this.onEnroll,
    required this.onViewBracket,
    this.onGenerateBracket,
    this.onConfigureGroups,
    this.onViewGroups,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    final isEnrolled =
        currentUser != null && category.isUserEnrolled(currentUser.id);

    return FrostedSurface(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Builder(
        builder: (context) {
          final textTheme = Theme.of(context).textTheme;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildGenderIcon(context),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.name,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(_getGenderLabel(), style: textTheme.bodySmall),
                            Text(
                              category.format == TournamentFormat.hybrid
                                  ? 'Híbrido'
                                  : 'Eliminación Simple',
                              style: textTheme.bodySmall,
                            ),
                            _buildParticipantsBadge(context),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (category.championId != null) ...[
                _buildChampionInfo(context),
                const SizedBox(height: 12),
              ],
              if (category.format == TournamentFormat.hybrid &&
                  category.groupStageConfig != null) ...[
                _buildConfigSummary(context),
                const SizedBox(height: 12),
              ],
              _buildActionButtons(context, ref, currentUser, isEnrolled),
            ],
          );
        },
      ),
    );
  }

  Widget _buildChampionInfo(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Torneo Finalizado',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  category.championName ?? '¡Felicidades al Campeón!',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (category.championName != null)
                  Text(
                    '¡Campeón!',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    WidgetRef ref,
    dynamic currentUser,
    bool isEnrolled,
  ) {
    final isAdmin = currentUser?.isTenantAdmin ?? false;
    final isHybrid = category.format == TournamentFormat.hybrid;
    final buttonStyle = ButtonStyle(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );

    // Para torneos híbridos, mostrar botones de grupos
    if (isHybrid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (isEnrolled && !isAdmin) _buildEnrolledChip(context),
          if (tournamentStatus == TournamentStatus.draft &&
              !isEnrolled &&
              !isAdmin)
            ElevatedButton.icon(
              onPressed: onEnroll,
              icon: const Icon(Icons.how_to_reg, size: 18),
              label: const Text('Inscribirme'),
              style: buttonStyle,
            ),
          if (isAdmin) ...[
            // Configurar grupos (si no se ha generado la fase de grupos)
            // Usamos una lógica más robusta: Mostrar Configurar si hay callback
            // y NO mostrar Ver Grupos si NO hay callback de Ver Grupos
            if (onConfigureGroups != null &&
                (!category.hasGroupStage || onViewGroups == null))
              FilledButton.icon(
                onPressed: onConfigureGroups,
                icon: const Icon(Icons.settings, size: 18),
                label: const Text('Configurar Grupos'),
                style: buttonStyle,
              ),
            if (category.hasGroupStage && onViewGroups != null)
              OutlinedButton.icon(
                onPressed: onViewGroups,
                icon: const Icon(Icons.groups, size: 18),
                label: const Text('Ver Grupos'),
                style: buttonStyle,
              ),
            if (category.hasBracket)
              OutlinedButton.icon(
                onPressed: onViewBracket,
                icon: const Icon(Icons.account_tree, size: 18),
                label: const Text('Ver Bracket'),
                style: buttonStyle,
              ),
          ],
        ],
      );
    }

    // Para torneos no híbridos, mostrar botones originales
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (isEnrolled && !isAdmin) _buildEnrolledChip(context),
        if (tournamentStatus == TournamentStatus.draft &&
            !isEnrolled &&
            !isAdmin)
          ElevatedButton.icon(
            onPressed: onEnroll,
            icon: const Icon(Icons.how_to_reg, size: 18),
            label: const Text('Inscribirme'),
            style: buttonStyle,
          ),
        if ((tournamentStatus == TournamentStatus.draft ||
                tournamentStatus == TournamentStatus.inProgress) &&
            isAdmin &&
            !category.hasBracket &&
            onGenerateBracket != null)
          FilledButton.icon(
            onPressed: onGenerateBracket,
            icon: const Icon(Icons.play_circle_outline, size: 18),
            label: const Text('Generar Bracket'),
            style: buttonStyle,
          ),
        if (category.hasBracket || tournamentStatus != TournamentStatus.draft)
          OutlinedButton.icon(
            onPressed: onViewBracket,
            icon: const Icon(Icons.account_tree, size: 18),
            label: const Text('Ver Bracket'),
            style: buttonStyle,
          ),
      ],
    );
  }

  Widget _buildGenderIcon(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(_getGenderIconData(), size: 24, color: colorScheme.primary),
    );
  }

  IconData _getGenderIconData() {
    switch (category.gender) {
      case CategoryGender.male:
        return Icons.male;
      case CategoryGender.female:
        return Icons.female;
      case CategoryGender.mixed:
        return Icons.people;
    }
  }

  String _getGenderLabel() {
    switch (category.gender) {
      case CategoryGender.male:
        return 'Masculino';
      case CategoryGender.female:
        return 'Femenino';
      case CategoryGender.mixed:
        return 'Mixto';
    }
  }

  Widget _buildParticipantsBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: FrostedInk.of(context).well,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people, size: 16),
          const SizedBox(width: 4),
          Text(
            '${category.participants.length}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigSummary(BuildContext context) {
    final theme = Theme.of(context);
    final config = category.groupStageConfig!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FrostedInk.of(context).well,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildConfigItem(
                context,
                Icons.grid_view,
                'Grupos',
                '${config.numberOfGroups}',
              ),
              _buildConfigItem(
                context,
                Icons.trending_up,
                'Clasifican',
                '${config.playersAdvancingPerGroup}',
              ),
              _buildConfigItem(
                context,
                Icons.shuffle,
                'Sorteo',
                config.seedingMethod == SeedingMethod.random
                    ? 'Azar'
                    : 'Ranking',
              ),
            ],
          ),
          const Divider(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              Text(
                'Puntos: ',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'PG: ${config.pointsForWin} | PE: ${config.pointsForDraw} | PP: ${config.pointsForLoss}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfigItem(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(height: 4),
        Text(label, style: textTheme.bodySmall),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildEnrolledChip(BuildContext context) {
    return Center(
      child: TournamentBadge(
        label: 'Inscrito',
        color: Theme.of(context).colorScheme.primary,
        icon: Icons.check_circle,
      ),
    );
  }
}
