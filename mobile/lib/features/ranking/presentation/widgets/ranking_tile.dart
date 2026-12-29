import 'package:flutter/material.dart';
import '../../../../core/widgets/frosted_surface.dart';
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
    final scheme = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(12));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: player.isCurrentUser
              ? Border.all(color: scheme.primary, width: 2)
              : null,
        ),
        child: FrostedSurface(
          borderRadius: radius,
          onTap: player.isCurrentUser ? null : onTap,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: SizedBox(
              width: 105,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 35,
                    child: Text(
                      '${player.position}°',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: positionStrategy.getPositionColor(
                          player.position,
                          scheme,
                        ),
                        fontSize: 15,
                      ),
                    ),
                  ),
                  _TrendIcon(trend: player.trend, strategy: trendStrategy),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 18,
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
                ],
              ),
            ),
            title: Text(
              player.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: player.isCurrentUser
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: scheme.onSurface,
                fontSize: 15,
              ),
            ),
            trailing: Text(
              player.score.toInt().toString(),
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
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
