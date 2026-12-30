import 'package:flutter/material.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/user_ranking.dart';
import '../utils/ranking_ui_strategies.dart';

class RankingTile extends StatelessWidget {
  final UserRanking player;
  final RankingPositionStrategy positionStrategy;
  final RankingTrendStrategy trendStrategy;
  final VoidCallback? onTap;

  const RankingTile({
    super.key,
    required this.player,
    this.positionStrategy = const StandardRankingPositionStrategy(),
    this.trendStrategy = const StandardRankingTrendStrategy(),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: player.isCurrentUser
            ? Border.all(color: scheme.primary, width: 2)
            : null,
      ),
      child: GlassListRow(
        leading: Align(
          alignment: AlignmentDirectional.topStart,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: scheme.primaryContainer,
            backgroundImage: player.avatarUrl != null
                ? NetworkImage(player.avatarUrl!)
                : null,
            onBackgroundImageError: player.avatarUrl != null
                ? (exception, stackTrace) => {}
                : null,
            child: player.avatarUrl == null
                ? Text(
                    player.name[0],
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onPrimaryContainer,
                    ),
                  )
                : null,
          ),
        ),
        headline: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${player.position}°',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: positionStrategy.getPositionColor(
                  player.position,
                  scheme,
                ),
              ),
            ),
            const SizedBox(width: 4),
            _TrendIcon(trend: player.trend, strategy: trendStrategy),
          ],
        ),
        title: player.name,
        value: player.score.toInt().toString(),
        onTap: player.isCurrentUser ? null : onTap,
        onTapHint: 'registrar partido',
      ),
    );
  }
}

class _TrendIcon extends StatelessWidget {
  final RankingTrend trend;
  final RankingTrendStrategy strategy;

  const _TrendIcon({required this.trend, required this.strategy});

  @override
  Widget build(BuildContext context) {
    return Icon(
      strategy.getIcon(trend),
      color: strategy.getColor(trend, Theme.of(context).colorScheme),
      size: 16,
    );
  }
}
