import 'package:flutter/material.dart';
import '../../domain/models/user_ranking.dart';

abstract class RankingPositionStrategy {
  const RankingPositionStrategy();
  Color getPositionColor(int position, ColorScheme scheme);
}

class StandardRankingPositionStrategy extends RankingPositionStrategy {
  const StandardRankingPositionStrategy();
  @override
  Color getPositionColor(int position, ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    if (position == 1) return Color(isDark ? 0xFFFFD700 : 0xFF5C4300);
    if (position == 2) return Color(isDark ? 0xFFC0C0C0 : 0xFF3D4852);
    if (position == 3) return Color(isDark ? 0xFFE8A062 : 0xFF6E3608);
    return scheme.onSurface;
  }
}

abstract class RankingTrendStrategy {
  const RankingTrendStrategy();
  IconData getIcon(RankingTrend trend);
  Color getColor(RankingTrend trend, ColorScheme scheme);
}

class StandardRankingTrendStrategy extends RankingTrendStrategy {
  const StandardRankingTrendStrategy();
  @override
  IconData getIcon(RankingTrend trend) {
    switch (trend) {
      case RankingTrend.up:
        return Icons.arrow_upward;
      case RankingTrend.down:
        return Icons.arrow_downward;
      case RankingTrend.stable:
        return Icons.horizontal_rule;
    }
  }

  @override
  Color getColor(RankingTrend trend, ColorScheme scheme) {
    switch (trend) {
      case RankingTrend.up:
        return Color(
          scheme.brightness == Brightness.dark ? 0xFF81E6A0 : 0xFF07501C,
        );
      case RankingTrend.down:
        return scheme.error;
      case RankingTrend.stable:
        return scheme.onSurface;
    }
  }
}
