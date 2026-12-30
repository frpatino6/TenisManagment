import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import 'card_rows.dart';
import 'frosted_panel.dart';

class QuickAction {
  const QuickAction({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class FrostedIconWell extends StatelessWidget {
  const FrostedIconWell({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: size / 2, color: FrostedInk.of(context).ink),
    );
  }
}

/// Uses the first column option whose tiles fit the longest label word,
/// so labels never break mid-word.
class ActionTileGrid extends StatelessWidget {
  const ActionTileGrid({
    super.key,
    required this.columnOptions,
    required this.actions,
  });

  static const double spacing = 8;

  final List<int> columnOptions;
  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: spacing),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final style = Theme.of(context).textTheme.labelMedium?.copyWith(
            color: FrostedInk.of(context).ink,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          );
          final painter = TextPainter(
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          );
          var widestWord = 0.0;
          for (final action in actions) {
            for (final word in action.title.split(' ')) {
              painter
                ..text = TextSpan(text: word, style: style)
                ..layout();
              if (painter.width > widestWord) widestWord = painter.width;
            }
          }
          painter.dispose();
          final columns = columnOptions.firstWhere(
            (count) =>
                (constraints.maxWidth - spacing * (count - 1)) / count >=
                widestWord,
            orElse: () => 1,
          );

          return CardRows(
            columns: columns,
            spacing: spacing,
            children: [for (final action in actions) _buildTile(action, style)],
          );
        },
      ),
    );
  }

  Widget _buildTile(QuickAction action, TextStyle? style) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                FrostedIconWell(
                  icon: action.icon,
                  color: action.color,
                  size: 44,
                ),
                const Gap(8),
                Text(action.title, style: style, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
