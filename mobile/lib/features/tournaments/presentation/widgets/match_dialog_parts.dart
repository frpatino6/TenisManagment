import 'package:flutter/material.dart';

/// Both sides of a match, stacked so long names never share a line.
class MatchVersusHeader extends StatelessWidget {
  final String player1Name;
  final String player2Name;

  const MatchVersusHeader({
    super.key,
    required this.player1Name,
    required this.player2Name,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(player1Name, textAlign: TextAlign.center, style: nameStyle),
          Text(
            'VS',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.primary,
            ),
          ),
          Text(player2Name, textAlign: TextAlign.center, style: nameStyle),
        ],
      ),
    );
  }
}

/// Sample scores shown under the score field.
class ScoreExamples extends StatelessWidget {
  final List<(String, String)> examples;

  const ScoreExamples({super.key, required this.examples});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ejemplos de formato:',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        for (final (score, description) in examples)
          Text('• $score $description', style: theme.textTheme.bodySmall),
      ],
    );
  }
}
